/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "core/api/debug.h"
#import "core/log.h"
#import "core/api/now_playing.h"

#import <AppKit/AppKit.h>

static void DumpView(NSView *view, int depth) {
    if (!view) return;

    NSMutableString *indent = [NSMutableString string];
    for (int i = 0; i < depth; i++) [indent appendString:@"  "];

    NSString *cls = NSStringFromClass([view class]);
    NSRect f = view.frame;

    NSMutableString *line = [NSMutableString stringWithFormat:
        @"%@%@  frame=(%.0f,%.0f %.0fx%.0f)",
        indent, cls, f.origin.x, f.origin.y, f.size.width, f.size.height];

    /* text-bearing views */
    if ([view isKindOfClass:[NSTextField class]]) {
        NSTextField *tf = (NSTextField *)view;
        NSString *s = tf.stringValue;
        if (s.length) [line appendFormat:@"  text=“%@”", s];
    } else if ([view isKindOfClass:[NSButton class]]) {
        NSButton *b = (NSButton *)view;
        if (b.title.length) [line appendFormat:@"  title=“%@”", b.title];
    } else if ([view isKindOfClass:[NSImageView class]]) {
        NSImageView *iv = (NSImageView *)view;
        if (iv.image) [line appendFormat:@"  image=%@", iv.image.name ?: @"(unnamed)"];
    }

    /* identifier, if any */
    if (view.identifier.length) {
        [line appendFormat:@"  id=“%@”", view.identifier];
    }

    foomi_log(@"%@", line);

    for (NSView *sub in view.subviews) {
        DumpView(sub, depth + 1);
    }
}

void FoomiDebugDumpViewTree(void) {
    foomi_log(@"=== foomi view tree dump begin ===");
    for (NSWindow *w in [NSApplication sharedApplication].windows) {
        NSString *cls = NSStringFromClass([w class]);
        if ([cls hasPrefix:@"NS"] || [cls hasPrefix:@"_NS"]) continue;

        foomi_log(@"window %@ “%@” frame=(%.0f,%.0f %.0fx%.0f)",
                  cls, w.title ?: @"",
                  w.frame.origin.x, w.frame.origin.y,
                  w.frame.size.width, w.frame.size.height);

        if (w.contentView) {
            DumpView(w.contentView, 1);
        }
    }
    foomi_log(@"=== foomi view tree dump end ===");
}

void FoomiDebugDumpNowPlaying(void) {
    /* test harness */
    FoomiNowPlaying np;
    if (FoomiGetNowPlaying(&np)) {
        foomi_log(@"now playing: %s — %s (%0.f/%0.f, playing=%d)",
                  np.artist ?: "?", np.title ?: "?",
                  np.position, np.duration, np.playing);
        FoomiFreeNowPlaying(&np);
    } else {
        foomi_log(@"now playing: nothing");
    }

    foomi_log(@"=== foomi now-playing candidates ===");

    /* window titles */
    for (NSWindow *w in [NSApplication sharedApplication].windows) {
        NSString *cls = NSStringFromClass([w class]);
        if ([cls hasPrefix:@"NS"] || [cls hasPrefix:@"_NS"]) continue;
        if (w.title.length) {
            foomi_log(@"window %@ title=“%@”", cls, w.title);
        }
    }

    /* known classes of interest */
    NSArray *classes = @[
        @"FB2KPlaybackControlsBar",
        @"fooAlbumListView",
        @"fooAlbumArtView",
        @"FB2KPlaylistView",
    ];

    for (NSWindow *w in [NSApplication sharedApplication].windows) {
        for (NSString *name in classes) {
            Class c = NSClassFromString(name);
            if (!c) continue;

            NSMutableArray *stack = [NSMutableArray array];
            if (w.contentView) [stack addObject:w.contentView];
            while (stack.count) {
                NSView *v = stack.lastObject;
                [stack removeLastObject];
                if ([v isKindOfClass:c]) {
                    foomi_log(@"found %@ frame=%@", name, NSStringFromRect(v.frame));
                    /* dump its subtree */
                    for (NSView *sub in v.subviews) DumpView(sub, 0);
                }
                [stack addObjectsFromArray:v.subviews];
            }
        }
    }

    foomi_log(@"=== end now-playing candidates ===");
}