/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "core/api/now_playing.h"
#import "core/log.h"

#import <AppKit/AppKit.h>
#import <string.h>

/* parse "M:SS" or "H:MM:SS" into seconds. Returns -1 on parse failure. */
static double ParseTimeString(NSString *s) {
    if (!s.length) return -1;
    NSArray *parts = [s componentsSeparatedByString:@":"];
    if (parts.count < 2 || parts.count > 3) return -1;
    double total = 0;
    for (NSString *p in parts) {
        NSScanner *sc = [NSScanner scannerWithString:p];
        int v = 0;
        if (![sc scanInt:&v] || !sc.isAtEnd) return -1;
        total = total * 60 + v;
    }
    return total;
}

/* collect all NSTextField descendants of view */
static void CollectTextFields(NSView *view, NSMutableArray<NSTextField *> *out) {
    if (!view) return;
    if ([view isKindOfClass:[NSTextField class]]) {
        [out addObject:(NSTextField *)view];
    }
    for (NSView *sub in view.subviews) {
        CollectTextFields(sub, out);
    }
}

/* find the now-playing bar: an NSView whose direct children include a
   FB2KSliderEx and at least two NSTextFields at the same x with different y.
   Returns the view, or nil. */
static NSView *FindNowPlayingBar(NSView *root) {
    if (!root) return nil;

    NSArray *subs = root.subviews;
    BOOL hasSlider = NO;
    NSMutableArray<NSTextField *> *stacked = [NSMutableArray array];

    for (NSView *v in subs) {
        if ([v isKindOfClass:NSClassFromString(@"FB2KSliderEx")]) hasSlider = YES;
        if ([v isKindOfClass:[NSTextField class]]) {
            [stacked addObject:(NSTextField *)v];
        }
    }

    if (hasSlider && stacked.count >= 2) {
        /* need at least two text fields at the same x, different y */
        for (NSUInteger i = 0; i < stacked.count; i++) {
            for (NSUInteger j = i + 1; j < stacked.count; j++) {
                NSTextField *a = stacked[i];
                NSTextField *b = stacked[j];
                if (fabs(a.frame.origin.x - b.frame.origin.x) < 1.0 &&
                    fabs(a.frame.origin.y - b.frame.origin.y) > 4.0) {
                    return root;
                }
            }
        }
    }

    for (NSView *v in subs) {
        NSView *found = FindNowPlayingBar(v);
        if (found) return found;
    }
    return nil;
}

BOOL FoomiGetNowPlaying(FoomiNowPlaying *out) {
    if (!out) return NO;
    memset(out, 0, sizeof(*out));

    /* find the main window */
    NSWindow *mainWindow = nil;
    for (NSWindow *w in [NSApplication sharedApplication].windows) {
        if ([NSStringFromClass([w class]) isEqualToString:@"fooMainWindow"]) {
            mainWindow = w;
            break;
        }
    }
    if (!mainWindow || !mainWindow.contentView) return NO;

    NSView *bar = FindNowPlayingBar(mainWindow.contentView);
    if (!bar) return NO;

    /* collect direct-child text fields */
    NSMutableArray<NSTextField *> *fields = [NSMutableArray array];
    for (NSView *v in bar.subviews) {
        if ([v isKindOfClass:[NSTextField class]]) {
            [fields addObject:(NSTextField *)v];
        }
    }

    /* drop empty / "Not playing" idle label */
    NSMutableArray<NSTextField *> *valid = [NSMutableArray array];
    for (NSTextField *f in fields) {
        NSString *s = f.stringValue ?: @"";
        if (!s.length || [s isEqualToString:@"Not playing"]) continue;
        [valid addObject:f];
    }

    /* artist/title: two fields at the same x, different y */
    NSTextField *artistField = nil, *titleField = nil;
    for (NSUInteger i = 0; i < valid.count && !titleField; i++) {
        for (NSUInteger j = i + 1; j < valid.count; j++) {
            NSTextField *a = valid[i], *b = valid[j];
            if (fabs(a.frame.origin.x - b.frame.origin.x) < 1.0 &&
                fabs(a.frame.origin.y - b.frame.origin.y) > 4.0) {
                if (a.frame.origin.y > b.frame.origin.y) { artistField = a; titleField = b; }
                else { artistField = b; titleField = a; }
                break;
            }
        }
    }
    if (!titleField) return NO;

    NSString *artist = artistField.stringValue ?: @"";
    NSString *title  = titleField.stringValue ?: @"";
    if (!title.length) return NO;

    out->title  = strdup(title.UTF8String);
    out->artist = artist.length ? strdup(artist.UTF8String) : NULL;
    out->album  = NULL;

    /* bottom row: elapsed (leftmost) and duration (rightmost) at the smallest y */
    CGFloat minY = CGFLOAT_MAX;
    for (NSTextField *f in valid) minY = MIN(minY, f.frame.origin.y);

    NSTextField *elapsedField = nil, *durationField = nil;
    for (NSTextField *f in valid) {
        if (fabs(f.frame.origin.y - minY) > 2.0) continue;
        if (!elapsedField || f.frame.origin.x < elapsedField.frame.origin.x) elapsedField = f;
        if (!durationField || f.frame.origin.x > durationField.frame.origin.x) durationField = f;
    }

    if (elapsedField) {
        double e = ParseTimeString(elapsedField.stringValue);
        if (e >= 0) out->position = e;
    }
    if (durationField) {
        double d = ParseTimeString(durationField.stringValue);
        if (d >= 0) out->duration = d;
    }

    out->playing = YES;
    return YES;
}

void FoomiFreeNowPlaying(FoomiNowPlaying *np) {
    if (!np) return;
    free(np->title);  np->title  = NULL;
    free(np->artist); np->artist = NULL;
    free(np->album);  np->album  = NULL;
}