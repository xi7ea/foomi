/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "plugins/theming/apply.h"

#import <CoreText/CoreText.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

#import "core/log.h"
#import "plugins/theming/theme.h"

static NSMutableDictionary *blurViews = nil;

static FoomiTheme *Theme(void) {
    return [FoomiTheme shared];
}

/* ------------------------------------------------------------------------- */
/* playlist / list views                                                     */
/* ------------------------------------------------------------------------- */

static NSView *FindPlaylistView(NSView *view) {
    if (!view) return nil;

    if ([NSStringFromClass([view class]) isEqualToString:@"FB2KPlaylistView"]) {
        return view;
    }

    for (NSView *subview in view.subviews) {
        NSView *found = FindPlaylistView(subview);
        if (found) return found;
    }
    return nil;
}

static void StyleListsAndScrollViewsInView(NSView *view) {
    if (!view) return;

    NSString *className = NSStringFromClass([view class]);
    if ([className isEqualToString:@"fooOutlineView"] ||
        [className isEqualToString:@"FB2KTableViewEx"] ||
        [view isKindOfClass:[NSTableView class]] ||
        [view isKindOfClass:[NSOutlineView class]] ||
        [view isKindOfClass:NSClassFromString(@"fooOutlineView")] ||
        [view isKindOfClass:NSClassFromString(@"FB2KTableViewEx")]) {

        NSColor *background = Theme().resolvedPlaylistBackgroundColor;

        if ([view respondsToSelector:@selector(setBackgroundColor:)]) {
            [view performSelector:@selector(setBackgroundColor:) withObject:background];
        }
        if ([view respondsToSelector:@selector(setNeedsDisplay:)]) {
            [view performSelector:@selector(setNeedsDisplay:) withObject:@YES];
        }

        NSView *parent = view.superview;
        while (parent) {
            if ([parent isKindOfClass:[NSScrollView class]]) {
                [(NSScrollView *)parent setDrawsBackground:NO];
                break;
            }
            parent = parent.superview;
        }
    }

    for (NSView *subview in view.subviews) {
        StyleListsAndScrollViewsInView(subview);
    }
}

static void ApplyPlaylistColors(void) {
    for (NSWindow *window in [NSApplication sharedApplication].windows) {
        StyleListsAndScrollViewsInView(window.contentView);

        NSView *playlistView = FindPlaylistView(window.contentView);
        if (!playlistView) continue;

        playlistView.wantsLayer = YES;
        playlistView.layer.backgroundColor = Theme().resolvedPlaylistBackgroundColor.CGColor;

        if ([playlistView respondsToSelector:@selector(tableView)]) {
            id tableView = [playlistView performSelector:@selector(tableView)];
            if (tableView) {
                if ([tableView respondsToSelector:@selector(setBackgroundColor:)]) {
                    [tableView performSelector:@selector(setBackgroundColor:)
                               withObject:Theme().resolvedPlaylistBackgroundColor];
                }
                if ([tableView respondsToSelector:@selector(setGridColor:)]) {
                    [tableView performSelector:@selector(setGridColor:)
                               withObject:[NSColor colorWithCalibratedRed:0.2
                                                                    green:0.2
                                                                     blue:0.2
                                                                    alpha:1.0]];
                }
                if ([tableView respondsToSelector:@selector(setNeedsDisplay:)]) {
                    [tableView performSelector:@selector(setNeedsDisplay:) withObject:@YES];
                }
            }
        }

        [playlistView setNeedsDisplay:YES];
    }
}

/* ------------------------------------------------------------------------- */
/* background image                                                          */
/* ------------------------------------------------------------------------- */

static NSImage *LoadBackgroundImage(void) {
    FoomiTheme *theme = Theme();
    if (!theme.useBackgroundImage || !theme.backgroundImagePath) return nil;
    if (![[NSFileManager defaultManager] fileExistsAtPath:theme.backgroundImagePath]) return nil;

    NSImage *image = [[NSImage alloc] initWithContentsOfFile:theme.backgroundImagePath];
    if (!image) return nil;

    NSSize maxSize = NSMakeSize(1024, 1024);
    if (image.size.width <= maxSize.width && image.size.height <= maxSize.height) {
        return image;
    }

    NSImage *resized = [[NSImage alloc] initWithSize:maxSize];
    [resized lockFocus];
    [image drawInRect:NSMakeRect(0, 0, maxSize.width, maxSize.height)
             fromRect:NSZeroRect
            operation:NSCompositingOperationCopy
             fraction:1.0];
    [resized unlockFocus];
    return resized;
}

static void ApplyBackgroundImageToView(NSView *view) {
    if (!view || !Theme().useBackgroundImage) return;

    NSImage *image = LoadBackgroundImage();
    if (!image) return;

    view.wantsLayer = YES;

    CALayer *imageLayer = [CALayer layer];
    imageLayer.frame = view.bounds;
    imageLayer.contents = image;
    imageLayer.contentsGravity = kCAGravityResizeAspectFill;
    imageLayer.opacity = Theme().backgroundImageOpacity;
    imageLayer.autoresizingMask = kCALayerWidthSizable | kCALayerHeightSizable;

    NSMutableArray *toRemove = [NSMutableArray array];
    for (CALayer *sublayer in view.layer.sublayers) {
        if (sublayer.name && [sublayer.name isEqualToString:@"foobarBackgroundImage"]) {
            [toRemove addObject:sublayer];
        }
    }
    for (CALayer *layer in toRemove) {
        [layer removeFromSuperlayer];
    }

    imageLayer.name = @"foobarBackgroundImage";
    [view.layer insertSublayer:imageLayer atIndex:0];
    [view setNeedsDisplay:YES];
}

static void ApplyBackgroundImagesToAllViews(void) {
    if (!Theme().useBackgroundImage) return;

    for (NSWindow *window in [NSApplication sharedApplication].windows) {
        NSString *className = NSStringFromClass([window class]);
        if ([className hasPrefix:@"NS"] || [className hasPrefix:@"_NS"]) continue;

        if (window.contentView) {
            ApplyBackgroundImageToView(window.contentView);
        }

        NSView *playlistView = FindPlaylistView(window.contentView);
        if (playlistView) {
            ApplyBackgroundImageToView(playlistView);
        }
    }
}

/* ------------------------------------------------------------------------- */
/* redraw helpers                                                            */
/* ------------------------------------------------------------------------- */

static void RedrawSubviews(NSView *view) {
    if (!view) return;

    [view setNeedsDisplay:YES];
    [view displayIfNeeded];

    for (NSView *subview in view.subviews) {
        RedrawSubviews(subview);
    }
}

static void ForceRedrawAll(void) {
    for (NSWindow *window in [NSApplication sharedApplication].windows) {
        [window.contentView setNeedsDisplay:YES];
        [window.contentView displayIfNeeded];
        RedrawSubviews(window.contentView);
        [window displayIfNeeded];
    }
}

/* ------------------------------------------------------------------------- */
/* blur                                                                      */
/* ------------------------------------------------------------------------- */

/* worst function to ever exist */
static void HuntKillBlurs(NSWindow *window) {
    if (!window || !window.contentView) return;

    NSMutableArray *toRemove = [NSMutableArray array];
    for (NSView *subview in window.contentView.subviews) {
        if ([subview isKindOfClass:NSClassFromString(@"NSVisualEffectView")]) {
            [toRemove addObject:subview];
        }
    }
    for (NSView *view in toRemove) {
        [view removeFromSuperview];
    }

    if (blurViews) {
        [blurViews removeObjectForKey:@(window.hash)];
    }

    [window.contentView setNeedsDisplay:YES];
    [window.contentView displayIfNeeded];
}

static CALayer *FindBackdropLayer(CALayer *layer) {
    if (!layer) return nil;
    if ([layer isKindOfClass:NSClassFromString(@"CABackdropLayer")]) return layer;

    for (CALayer *sublayer in layer.sublayers) {
        CALayer *found = FindBackdropLayer(sublayer);
        if (found) return found;
    }
    return nil;
}

static void ApplyBlurRadiusToVisualEffectView(NSVisualEffectView *blurView) {
    if (!blurView) return;

    blurView.wantsLayer = YES;
    CALayer *backdrop = FindBackdropLayer(blurView.layer);
    if (!backdrop) return;

    @try {
        [backdrop setValue:@(Theme().blurRadius)
               forKeyPath:@"filters.gaussianBlur.inputRadius"];
    } @catch (NSException *exception) {
    }
}

static void RecreateBlurView(NSWindow *window) {
    if (!window || !window.contentView) return;

    HuntKillBlurs(window);

    ThemeStyle style = Theme().style;
    if (style != ThemeStyleBlurred && style != ThemeStyleGlass) return;

    if (@available(macOS 10.14, *)) {
        if (!blurViews) blurViews = [NSMutableDictionary dictionary];

        NSVisualEffectView *blurView =
            [[NSVisualEffectView alloc] initWithFrame:window.contentView.bounds];
        blurView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        blurView.material = (style == ThemeStyleGlass)
            ? NSVisualEffectMaterialUnderWindowBackground
            : NSVisualEffectMaterialSidebar;
        blurView.blendingMode = NSVisualEffectBlendingModeBehindWindow;
        blurView.state = NSVisualEffectStateActive;
        blurView.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];

        ApplyBlurRadiusToVisualEffectView(blurView);

        [window.contentView addSubview:blurView positioned:NSWindowBelow relativeTo:nil];
        blurViews[@(window.hash)] = blurView;

        [window.contentView setNeedsDisplay:YES];
        [window.contentView displayIfNeeded];
    }
}

/* ------------------------------------------------------------------------- */
/* windows                                                                   */
/* ------------------------------------------------------------------------- */

static void ApplyWindowStyle(NSWindow *window) {
    if (!window) return;

    NSString *className = NSStringFromClass([window class]);
    if ([className hasPrefix:@"NS"] || [className hasPrefix:@"_NS"]) return;

    FoomiTheme *theme = Theme();

    switch (theme.style) {
        case ThemeStyleOpaque:
            window.titlebarAppearsTransparent = NO;
            window.opaque = YES;
            window.hasShadow = YES;
            window.backgroundColor = theme.backgroundColor;
            break;

        case ThemeStyleTranslucent:
        case ThemeStyleBlurred:
            window.titlebarAppearsTransparent = YES;
            window.opaque = NO;
            window.hasShadow = YES;
            window.backgroundColor =
                [theme.backgroundColor colorWithAlphaComponent:theme.opacity];
            break;

        case ThemeStyleGlass:
            window.titlebarAppearsTransparent = YES;
            window.opaque = NO;
            window.hasShadow = YES;
            window.backgroundColor = [NSColor clearColor];
            break;
    }

    RecreateBlurView(window);

    [window.contentView setNeedsDisplay:YES];
    [window.contentView displayIfNeeded];
    [window displayIfNeeded];
}

void FoomiApplyTheme(void) {
    FoomiTheme *theme = Theme();
    [theme updateDerivedColors];

    for (NSWindow *window in [NSApplication sharedApplication].windows) {
        ApplyWindowStyle(window);
        if (window.contentView) {
            [window.contentView setNeedsDisplay:YES];
        }
    }

    ForceRedrawAll();
    ApplyPlaylistColors();

    if (theme.useBackgroundImage) {
        ApplyBackgroundImagesToAllViews();
    }
}

/* ------------------------------------------------------------------------- */
/* drawRect hook                                                             */
/* ------------------------------------------------------------------------- */

static const void *OriginalDrawRectKey = &OriginalDrawRectKey;

static void FoobarDrawRect(id self, SEL _cmd, NSRect dirtyRect) {
    NSString *className = NSStringFromClass([self class]);

    if ([className isEqualToString:@"FB2KButtonEx"] ||
        [className isEqualToString:@"FB2KSliderEx"] ||
        [className isEqualToString:@"FB2KTableViewEx"] ||
        [self isKindOfClass:[NSTableView class]] ||
        [self isKindOfClass:[NSOutlineView class]]) {

        NSValue *impValue = objc_getAssociatedObject([self class], OriginalDrawRectKey);
        if (impValue) {
            IMP originalIMP = (IMP)[impValue pointerValue];
            if (originalIMP) {
                ((void (*)(id, SEL, NSRect))originalIMP)(self, _cmd, dirtyRect);
            }
        }
        return;
    }

    NSValue *impValue = objc_getAssociatedObject([self class], OriginalDrawRectKey);
    if (impValue) {
        IMP originalIMP = (IMP)[impValue pointerValue];
        if (originalIMP) {
            ((void (*)(id, SEL, NSRect))originalIMP)(self, _cmd, dirtyRect);
        }
    }

    @try {
        if ([className hasPrefix:@"FB"] || [className hasPrefix:@"foo"] ||
            [className isEqualToString:@"fooAlbumListView"] ||
            [className isEqualToString:@"fooAlbumArtView"] ||
            [className isEqualToString:@"fooConsoleView"] ||
            [className isEqualToString:@"fooMessageView"] ||
            [className isEqualToString:@"fooVisCommonView"]) {

            [NSGraphicsContext saveGraphicsState];

            FoomiTheme *theme = Theme();
            NSColor *drawColor = theme.backgroundColor;
            if (theme.style == ThemeStyleTranslucent || theme.style == ThemeStyleBlurred) {
                drawColor = [theme.backgroundColor colorWithAlphaComponent:theme.opacity];
            } else if (theme.style == ThemeStyleGlass) {
                drawColor = [NSColor colorWithCalibratedWhite:0.1 alpha:0.1];
            }

            [drawColor setFill];
            NSRectFill(dirtyRect);
            [NSGraphicsContext restoreGraphicsState];
        }
    } @catch (NSException *exception) {
    }
}

static void HookDrawRect(Class cls) {
    if (!cls) return;

    Method drawMethod = class_getInstanceMethod(cls, @selector(drawRect:));
    if (!drawMethod) return;

    IMP originalIMP = method_getImplementation(drawMethod);
    NSValue *impValue = [NSValue valueWithPointer:originalIMP];
    objc_setAssociatedObject(cls, OriginalDrawRectKey, impValue,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    method_setImplementation(drawMethod, (IMP)FoobarDrawRect);
}

/* ------------------------------------------------------------------------- */
/* fonts                                                                     */
/* ------------------------------------------------------------------------- */

void FoomiLoadCustomFont(void) {
    FoomiTheme *theme = Theme();
    if (!theme.customFontPath) return;
    if (![[NSFileManager defaultManager] fileExistsAtPath:theme.customFontPath]) return;

    NSURL *fontURL = [NSURL fileURLWithPath:theme.customFontPath];
    if (!fontURL) return;

    CFErrorRef error = NULL;
    if (!CTFontManagerRegisterFontsForURL((__bridge CFURLRef)fontURL,
                                          kCTFontManagerScopeProcess,
                                          &error)) {
        foomi_log(@"failed to register font: %@", error);
        return;
    }

    NSArray *descriptors = (__bridge_transfer NSArray *)
        CTFontManagerCreateFontDescriptorsFromURL((__bridge CFURLRef)fontURL);
    if (descriptors.count == 0) return;

    CTFontDescriptorRef descriptor = (__bridge CTFontDescriptorRef)descriptors[0];
    CFStringRef cfFontName = CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute);
    if (cfFontName) {
        NSString *fontName = (__bridge_transfer NSString *)cfFontName;
        theme.fontName = fontName;
        foomi_log(@"loaded custom font: %@", fontName);
    }
}

void FoomiApplyFontToView(NSView *view) {
    if (!view) return;

    @try {
        NSString *className = NSStringFromClass([view class]);
        if ([className isEqualToString:@"FB2KPlaybackControlsBar"] ||
            [className isEqualToString:@"FB2KButtonEx"] ||
            [className isEqualToString:@"FB2KSliderEx"]) {
            return;
        }

        FoomiTheme *theme = Theme();
        NSFont *font = nil;

        if (theme.customFontPath &&
            [[NSFileManager defaultManager] fileExistsAtPath:theme.customFontPath]) {
            font = [NSFont fontWithName:theme.fontName size:theme.fontSize];
            if (!font) {
                FoomiLoadCustomFont();
                font = [NSFont fontWithName:theme.fontName size:theme.fontSize];
            }
        }

        if (!font) {
            font = [NSFont fontWithName:theme.fontName size:theme.fontSize];
        }
        if (!font) {
            font = [NSFont systemFontOfSize:theme.fontSize];
        }

        if ([view respondsToSelector:@selector(setFont:)]) {
            [view performSelector:@selector(setFont:) withObject:font];
        }

        if ([view respondsToSelector:@selector(setTextColor:)]) {
            [view performSelector:@selector(setTextColor:)
                       withObject:theme.resolvedTextColor];
        }

        for (NSView *subview in view.subviews) {
            FoomiApplyFontToView(subview);
        }
    } @catch (NSException *exception) {
    }
}

/* ------------------------------------------------------------------------- */
/* hooks / periodic refresh                                                  */
/* ------------------------------------------------------------------------- */

void FoomiInstallHooks(void) {
    NSArray<NSString *> *targets = @[
        @"FB2KPlaylistView", @"FB2KTableViewEx", @"fooAlbumListView",
        @"fooAlbumArtView", @"fooConsoleView", @"fooMessageView",
        @"fooVisCommonView", @"FB2KPreferencesAdvancedView",
        @"FB2KPreferencesOutputView", @"FB2KPreferencesUPnPView",
        @"FB2KDSPManagerView", @"FB2KReplayGainConfigView",
        @"FB2KPlaybackControlsBar"
    ];

    for (NSString *name in targets) {
        Class cls = NSClassFromString(name);
        if (cls) HookDrawRect(cls);
    }
}

void FoomiStartPeriodicRefresh(void) {
    [NSTimer scheduledTimerWithTimeInterval:1.0
                                    repeats:YES
                                      block:^(NSTimer *timer) {
        FoomiTheme *theme = Theme();

        for (NSWindow *window in [NSApplication sharedApplication].windows) {
            NSString *className = NSStringFromClass([window class]);
            if ([className hasPrefix:@"NS"] || [className hasPrefix:@"_NS"]) continue;
            if (!window.contentView) continue;

            FoomiApplyFontToView(window.contentView);

            if (theme.style == ThemeStyleBlurred) {
                RecreateBlurView(window);
            }

            [window.contentView setNeedsDisplay:YES];
        }

        ApplyPlaylistColors();

        if (theme.useBackgroundImage) {
            ApplyBackgroundImagesToAllViews();
        }
    }];
}
