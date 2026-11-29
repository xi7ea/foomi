/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "plugins/ui_elements/ui_elements.h"

#import "core/log.h"
#import "lib/ui.h"
#import "plugins/ui_elements/assets.h"

static NSString *UIResourcesPath(void) {
    NSString *resources = [[NSBundle mainBundle] resourcePath];
    return resources ?: @"/Applications/foobar2000.app/Contents/Resources";
}

static NSString *UIBackupPath(void) {
    static NSString *path = nil;
    if (path) return path;

    path = [NSHomeDirectory() stringByAppendingPathComponent:@".config/foomi/backup"];
    [[NSFileManager defaultManager] createDirectoryAtPath:path
                              withIntermediateDirectories:YES
                                               attributes:nil
                                                    error:nil];
    return path;
}

static void BackupOriginalIcons(void) {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *resources = UIResourcesPath();
    NSString *backup = UIBackupPath();

    for (int i = 0; i < iconCount; i++) {
        NSString *icon = iconFiles[i].filename;
        NSString *source = [resources stringByAppendingPathComponent:icon];
        NSString *destination = [backup stringByAppendingPathComponent:icon];

        if ([fm fileExistsAtPath:source] && ![fm fileExistsAtPath:destination]) {
            [fm copyItemAtPath:source toPath:destination error:nil];
        }
    }
}

static void RestoreOriginalIcons(void) {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *resources = UIResourcesPath();
    NSString *backup = UIBackupPath();

    for (int i = 0; i < iconCount; i++) {
        NSString *icon = iconFiles[i].filename;
        NSString *source = [backup stringByAppendingPathComponent:icon];
        NSString *destination = [resources stringByAppendingPathComponent:icon];

        if ([fm fileExistsAtPath:source]) {
            [fm removeItemAtPath:destination error:nil];
            [fm copyItemAtPath:source toPath:destination error:nil];
        }
    }
}

@interface FoomiUIElementsController () <NSWindowDelegate>
- (void)buildWindow;
- (void)buildRows;
- (void)replaceIconAtIndex:(int)index withURL:(NSURL *)fileURL;
- (void)restoreIconAtIndex:(int)index;
- (void)refreshAllIcons;
- (void)redrawSubviews:(NSView *)view;
- (void)findAndRefreshImages:(NSView *)view;
- (void)findAndRefreshButtons:(NSView *)view withClass:(Class)buttonClass;
@end

@implementation FoomiUIElementsController {
    NSWindow *_window;
    NSScrollView *_scrollView;
    FoomiFlippedView *_listView;
    NSMutableArray<NSImageView *> *_iconViews;
}

+ (instancetype)shared {
    static FoomiUIElementsController *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[FoomiUIElementsController alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _iconViews = [NSMutableArray array];
    }
    return self;
}

- (void)open:(id)sender {
    if (!_window) {
        [self buildWindow];
    }

    if (!_window.isVisible) {
        [_window center];
    }

    [_window makeKeyAndOrderFront:nil];
}

- (void)buildWindow {
    NSRect frame = NSMakeRect(0, 0, 640, 600);

    _window = [[NSWindow alloc] initWithContentRect:frame
                                          styleMask:(NSWindowStyleMaskTitled |
                                                     NSWindowStyleMaskClosable |
                                                     NSWindowStyleMaskMiniaturizable |
                                                     NSWindowStyleMaskFullSizeContentView)
                                            backing:NSBackingStoreBuffered
                                              defer:NO];
    _window.title = @"UI Elements";
    _window.titleVisibility = NSWindowTitleHidden;
    _window.titlebarAppearsTransparent = YES;
    _window.movableByWindowBackground = YES;
    _window.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    _window.backgroundColor = [NSColor clearColor];
    _window.opaque = NO;
    _window.hasShadow = YES;
    _window.contentMinSize = NSMakeSize(640, 460);
    _window.contentMaxSize = NSMakeSize(640, CGFLOAT_MAX);
    _window.releasedWhenClosed = NO;
    _window.delegate = self;

    NSVisualEffectView *background = FoomiBackgroundView(frame);
    _window.contentView = background;

    CGFloat headerHeight = 104.0;
    CGFloat footerHeight = 64.0;

    FoomiFlippedView *header = [[FoomiFlippedView alloc]
        initWithFrame:NSMakeRect(0, frame.size.height - headerHeight,
                                 frame.size.width, headerHeight)];
    header.autoresizingMask = NSViewWidthSizable | NSViewMinYMargin;

    NSTextField *title = FoomiLabel(@"UI Elements", 24, NSFontWeightBold, [NSColor labelColor]);
    title.frame = NSMakeRect(28, 38, 340, 30);
    [header addSubview:title];

    NSTextField *subtitle = FoomiLabel(@"Replace foobar2000's interface icons",
                                       12, NSFontWeightRegular,
                                       [NSColor secondaryLabelColor]);
    subtitle.frame = NSMakeRect(29, 72, 480, 18);
    [header addSubview:subtitle];

    NSBox *headerSeparator = FoomiSeparator();
    headerSeparator.frame = NSMakeRect(0, headerHeight - 1, frame.size.width, 1);
    headerSeparator.autoresizingMask = NSViewWidthSizable;
    [header addSubview:headerSeparator];

    [background addSubview:header];

    FoomiFlippedView *footer = [[FoomiFlippedView alloc]
        initWithFrame:NSMakeRect(0, 0, frame.size.width, footerHeight)];
    footer.autoresizingMask = NSViewWidthSizable | NSViewMaxYMargin;

    NSBox *footerSeparator = FoomiSeparator();
    footerSeparator.frame = NSMakeRect(0, 0, frame.size.width, 1);
    footerSeparator.autoresizingMask = NSViewWidthSizable;
    [footer addSubview:footerSeparator];

    NSButton *restoreAll = FoomiButton(@"Restore All Originals", self,
                                       @selector(restoreAllClicked:));
    restoreAll.frame = NSMakeRect(28, 17, 180, 30);
    [footer addSubview:restoreAll];

    NSTextField *note = FoomiLabel(@"Changes apply after restarting foobar2000",
                                   11, NSFontWeightRegular,
                                   [NSColor tertiaryLabelColor]);
    note.alignment = NSTextAlignmentRight;
    note.frame = NSMakeRect(frame.size.width - 28 - 320, 24, 320, 16);
    note.autoresizingMask = NSViewMinXMargin;
    [footer addSubview:note];

    [background addSubview:footer];

    _scrollView = [[NSScrollView alloc]
        initWithFrame:NSMakeRect(0, footerHeight, frame.size.width,
                                 frame.size.height - headerHeight - footerHeight)];
    _scrollView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    _scrollView.drawsBackground = NO;
    _scrollView.borderType = NSNoBorder;
    _scrollView.hasVerticalScroller = YES;
    _scrollView.autohidesScrollers = YES;
    _scrollView.scrollerStyle = NSScrollerStyleOverlay;
    [background addSubview:_scrollView];

    _listView = [[FoomiFlippedView alloc]
        initWithFrame:NSMakeRect(0, 0, frame.size.width, 100)];
    _listView.autoresizingMask = NSViewWidthSizable;
    [self buildRows];

    _scrollView.documentView = _listView;
}

- (void)buildRows {
    [_iconViews removeAllObjects];

    CGFloat padding = 28.0;
    CGFloat rowHeight = 64.0;
    CGFloat spacing = 10.0;
    CGFloat width = _listView.frame.size.width - padding * 2;
    CGFloat y = 8.0;

    for (int i = 0; i < iconCount; i++) {
        FoomiCardView *row = [[FoomiCardView alloc]
            initWithFrame:NSMakeRect(padding, y, width, rowHeight)];

        NSImageView *preview = [[NSImageView alloc]
            initWithFrame:NSMakeRect(16, 12, 40, 40)];
        preview.imageScaling = NSImageScaleProportionallyUpOrDown;
        preview.imageAlignment = NSImageAlignCenter;

        NSString *iconPath = [UIResourcesPath() stringByAppendingPathComponent:iconFiles[i].filename];
        NSImage *iconImage = [[NSImage alloc] initWithContentsOfFile:iconPath];
        preview.image = iconImage ?: [NSImage imageNamed:NSImageNameCaution];
        [row addSubview:preview];
        [_iconViews addObject:preview];

        NSTextField *name = FoomiLabel(iconFiles[i].displayName, 13,
                                       NSFontWeightSemibold, [NSColor labelColor]);
        name.frame = NSMakeRect(68, 12, width - 68 - 190, 18);
        [row addSubview:name];

        NSTextField *filename = FoomiLabel(iconFiles[i].filename, 11,
                                           NSFontWeightRegular,
                                           [NSColor secondaryLabelColor]);
        filename.frame = NSMakeRect(68, 32, width - 68 - 190, 16);
        [row addSubview:filename];

        NSButton *change = FoomiButton(@"Change…", self, @selector(changeButtonClicked:));
        change.tag = i;
        change.frame = NSMakeRect(width - 20 - 92, 17, 92, 30);
        [row addSubview:change];

        NSButton *restore = FoomiButton(@"↺", self, @selector(restoreButtonClicked:));
        restore.tag = i;
        restore.frame = NSMakeRect(width - 20 - 92 - 8 - 34, 17, 34, 30);
        [row addSubview:restore];

        [_listView addSubview:row];
        y += rowHeight + spacing;
    }

    _listView.frame = NSMakeRect(0, 0, _listView.frame.size.width, y + 4);
}

#pragma mark - actions

- (void)changeButtonClicked:(NSButton *)sender {
    int index = (int)sender.tag;
    if (index < 0 || index >= iconCount) return;

    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.title = [NSString stringWithFormat:@"Select icon for %@", iconFiles[index].displayName];
    panel.allowedFileTypes = @[ @"png", @"PNG", @"jpg", @"jpeg", @"JPG", @"JPEG" ];
    panel.allowsMultipleSelection = NO;
    panel.canChooseDirectories = NO;
    panel.canChooseFiles = YES;
    panel.prompt = @"Choose Icon";

    [panel beginSheetModalForWindow:_window completionHandler:^(NSModalResponse result) {
        if (result == NSModalResponseOK && panel.URL) {
            [self replaceIconAtIndex:index withURL:panel.URL];
        }
    }];
}

- (void)restoreButtonClicked:(NSButton *)sender {
    int index = (int)sender.tag;
    if (index < 0 || index >= iconCount) return;
    [self restoreIconAtIndex:index];
}

- (void)restoreAllClicked:(id)sender {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"Restore All Icons";
    alert.informativeText = @"This will restore every icon to its original version. Continue?";
    alert.alertStyle = NSAlertStyleWarning;
    [alert addButtonWithTitle:@"Restore All"];
    [alert addButtonWithTitle:@"Cancel"];

    [alert beginSheetModalForWindow:_window completionHandler:^(NSModalResponse response) {
        if (response != NSAlertFirstButtonReturn) return;
        RestoreOriginalIcons();
        [self refreshAllIcons];
    }];
}

- (void)replaceIconAtIndex:(int)index withURL:(NSURL *)fileURL {
    if (index < 0 || index >= iconCount) return;

    NSString *filename = iconFiles[index].filename;
    NSString *resources = UIResourcesPath();
    NSString *destination = [resources stringByAppendingPathComponent:filename];
    NSString *backup = [UIBackupPath() stringByAppendingPathComponent:filename];

    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:backup] && [fm fileExistsAtPath:destination]) {
        [fm copyItemAtPath:destination toPath:backup error:nil];
    }

    NSError *error = nil;
    [fm removeItemAtPath:destination error:nil];
    [fm copyItemAtURL:fileURL toURL:[NSURL fileURLWithPath:destination] error:&error];

    if (error) {
        NSAlert *alert = [[NSAlert alloc] init];
        alert.messageText = @"Error replacing icon";
        alert.informativeText = error.localizedDescription;
        [alert beginSheetModalForWindow:_window completionHandler:nil];
        return;
    }

    [[NSWorkspace sharedWorkspace] noteFileSystemChanged:destination];
    [self refreshAllIcons];
}

- (void)restoreIconAtIndex:(int)index {
    if (index < 0 || index >= iconCount) return;

    NSString *filename = iconFiles[index].filename;
    NSString *backup = [UIBackupPath() stringByAppendingPathComponent:filename];
    NSString *destination = [UIResourcesPath() stringByAppendingPathComponent:filename];

    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:backup]) return;

    [fm removeItemAtPath:destination error:nil];
    [fm copyItemAtPath:backup toPath:destination error:nil];
    [[NSWorkspace sharedWorkspace] noteFileSystemChanged:destination];
    [self refreshAllIcons];
}

#pragma mark - refreshing

- (void)refreshAllIcons {
    for (int i = 0; i < iconCount && i < (int)_iconViews.count; i++) {
        NSImageView *imageView = _iconViews[i];
        NSString *iconPath = [UIResourcesPath() stringByAppendingPathComponent:iconFiles[i].filename];
        imageView.image = [[NSImage alloc] initWithContentsOfFile:iconPath];
        [imageView setNeedsDisplay:YES];
    }

    [_listView setNeedsDisplay:YES];

    /* seriously */
    for (NSWindow *window in [NSApplication sharedApplication].windows) {
        [window.contentView setNeedsDisplay:YES];
        [window.contentView displayIfNeeded];
        [self redrawSubviews:window.contentView];
        [window displayIfNeeded];
        [self findAndRefreshImages:window.contentView];

        Class buttonClass = NSClassFromString(@"FB2KButtonEx");
        if (buttonClass) {
            [self findAndRefreshButtons:window.contentView withClass:buttonClass];
        }
    }

    [[NSNotificationCenter defaultCenter] postNotificationName:NSViewFrameDidChangeNotification
                                                        object:nil];

    /* (seriously)^2 */
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        for (NSWindow *window in [NSApplication sharedApplication].windows) {
            [window.contentView setNeedsDisplay:YES];
            [window.contentView displayIfNeeded];
            [self redrawSubviews:window.contentView];
            [window displayIfNeeded];
        }
    });
}

- (void)redrawSubviews:(NSView *)view {
    if (!view) return;

    [view setNeedsDisplay:YES];
    [view displayIfNeeded];

    for (NSView *subview in view.subviews) {
        [self redrawSubviews:subview];
    }
}

- (void)findAndRefreshImages:(NSView *)view {
    if (!view) return;

    if ([view respondsToSelector:@selector(image)]) {
        id imageView = view;
        if ([imageView respondsToSelector:@selector(setImage:)]) {
            NSImage *currentImage = [imageView performSelector:@selector(image)];
            if (currentImage) {
                [imageView performSelector:@selector(setImage:) withObject:nil];
                [imageView performSelector:@selector(setImage:) withObject:currentImage];
                [view setNeedsDisplay:YES];
            }
        }
    }

    for (NSView *subview in view.subviews) {
        [self findAndRefreshImages:subview];
    }
}

- (void)findAndRefreshButtons:(NSView *)view withClass:(Class)buttonClass {
    if (!view) return;

    if ([view isKindOfClass:buttonClass]) {
        if ([view respondsToSelector:@selector(setImage:)]) {
            NSImage *image = [view performSelector:@selector(image)];
            if (image) {
                [view performSelector:@selector(setImage:) withObject:nil];
                [view performSelector:@selector(setImage:) withObject:image];
                [view setNeedsDisplay:YES];
            }
        }

        for (NSView *subview in view.subviews) {
            if ([subview isKindOfClass:[NSImageView class]]) {
                NSImageView *imageView = (NSImageView *)subview;
                NSImage *image = imageView.image;
                if (image) {
                    imageView.image = nil;
                    imageView.image = image;
                    [imageView setNeedsDisplay:YES];
                }
            }
        }
    }

    for (NSView *subview in view.subviews) {
        [self findAndRefreshButtons:subview withClass:buttonClass];
    }
}

- (void)windowWillClose:(NSNotification *)notification {
    /* keep the window around so reopening is instant */
}

@end

void FoomiUIElementsPrepare(void) {
    BackupOriginalIcons();
}
