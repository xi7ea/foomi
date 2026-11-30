/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "core/menu.h"

#import <AppKit/AppKit.h>

#import "core/app.h"
#import "core/log.h"
#import "core/logo.h"
#import "core/plugin.h"
#import "core/version.h"
#import "plugins/theming/settings.h"

typedef NS_ENUM(NSInteger, FoomiMenuEntryKind) {
    FoomiMenuEntryKindItem = 0,
    FoomiMenuEntryKindSeparator,
    FoomiMenuEntryKindSection,
};

@interface FoomiMenuEntry : NSObject
@property (nonatomic) FoomiMenuEntryKind kind;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *keyEquivalent;
@property (nonatomic) NSEventModifierFlags modifiers;
@property (nonatomic, strong) id target;
@property (nonatomic) SEL action;
@end

@implementation FoomiMenuEntry
@end

static NSMutableArray<FoomiMenuEntry *> *gEntries = nil;

void FoomiMenuAddItem(NSString *title,
                      NSString *keyEquivalent,
                      NSEventModifierFlags modifiers,
                      id target,
                      SEL action) {
    if (!title.length) return;
    if (!gEntries) gEntries = [NSMutableArray array];

    FoomiMenuEntry *entry = [FoomiMenuEntry new];
    entry.kind = FoomiMenuEntryKindItem;
    entry.title = title;
    entry.keyEquivalent = keyEquivalent ?: @"";
    entry.modifiers = modifiers;
    entry.target = target;
    entry.action = action;
    [gEntries addObject:entry];
}

void FoomiMenuAddSeparator(void) {
    if (!gEntries) gEntries = [NSMutableArray array];

    FoomiMenuEntry *entry = [FoomiMenuEntry new];
    entry.kind = FoomiMenuEntryKindSeparator;
    [gEntries addObject:entry];
}

void FoomiMenuAddSection(NSString *title) {
    if (!title.length) return;
    if (!gEntries) gEntries = [NSMutableArray array];

    FoomiMenuEntry *entry = [FoomiMenuEntry new];
    entry.kind = FoomiMenuEntryKindSection;
    entry.title = title;
    [gEntries addObject:entry];
}

static NSAttributedString *SectionTitle(NSString *title) {
    NSDictionary *attributes = @{
        NSFontAttributeName: [NSFont systemFontOfSize:10.5 weight:NSFontWeightSemibold],
        NSForegroundColorAttributeName: [NSColor tertiaryLabelColor],
        NSKernAttributeName: @1.0,
    };
    return [[NSAttributedString alloc] initWithString:title
                                           attributes:attributes];
}

@interface FoomiAboutWindowController : NSObject <NSWindowDelegate>
@property (nonatomic, strong) NSPanel *panel;
+ (void)show;
@end

@implementation FoomiAboutWindowController

+ (instancetype)shared {
    static FoomiAboutWindowController *shared = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ shared = [[FoomiAboutWindowController alloc] init]; });
    return shared;
}

+ (void)show {
    [[self shared] present];
}

- (void)present {
    if (self.panel) {
        [self.panel makeKeyAndOrderFront:nil];
        return;
    }

    NSRect frame = NSMakeRect(0, 0, 320, 260);
    NSPanel *panel = [[NSPanel alloc]
        initWithContentRect:frame
                  styleMask:(NSWindowStyleMaskTitled | NSWindowStyleMaskClosable)
                    backing:NSBackingStoreBuffered
                      defer:NO];
    panel.title = @"About foomi";
    panel.delegate = self;
    panel.releasedWhenClosed = NO;
    panel.movableByWindowBackground = YES;
    self.panel = panel;

    NSView *content = panel.contentView;

    NSStackView *stack = [[NSStackView alloc] initWithFrame:NSZeroRect];
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeCenterX;
    stack.spacing = 8;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [content addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.centerXAnchor constraintEqualToAnchor:content.centerXAnchor],
        [stack.topAnchor constraintEqualToAnchor:content.topAnchor constant:20],
        [stack.leadingAnchor constraintGreaterThanOrEqualToAnchor:content.leadingAnchor constant:20],
        [stack.trailingAnchor constraintLessThanOrEqualToAnchor:content.trailingAnchor constant:-20],
    ]];

    /* logo */
    NSImage *logo = FoomiLogoImage();
    if (logo) {
        NSImageView *imageView = [[NSImageView alloc] initWithFrame:NSZeroRect];
        imageView.image = logo;
        imageView.imageScaling = NSImageScaleProportionallyUpOrDown;
        imageView.translatesAutoresizingMaskIntoConstraints = NO;
        [imageView.widthAnchor constraintEqualToConstant:78].active = YES;
        [imageView.heightAnchor constraintEqualToConstant:84].active = YES;
        [stack addArrangedSubview:imageView];
    }

    /* title */
    NSTextField *title = [NSTextField labelWithString:@FOOMI_DISPLAY_NAME];
    title.font = [NSFont boldSystemFontOfSize:18];
    title.alignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:title];

    /* tagline */
    NSTextField *tagline = [NSTextField labelWithString:
        @"A mod for fb2k aiming for customization and control ♡"];
    tagline.font = [NSFont systemFontOfSize:[NSFont smallSystemFontSize]];
    tagline.textColor = [NSColor secondaryLabelColor];
    tagline.alignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:tagline];

    /* link */
    NSString *urlString = @"https://github.com/xi7ea/foomi";
    NSButton *link = [NSButton buttonWithTitle:urlString target:self action:@selector(openRepo:)];
    link.bordered = NO;
    link.font = [NSFont systemFontOfSize:[NSFont smallSystemFontSize]];
    link.contentTintColor = [NSColor linkColor];
    [stack addArrangedSubview:link];

    /* version */
    NSString *versionText = [NSString stringWithFormat:@"v%s", FOOMI_VERSION];
    NSTextField *version = [NSTextField labelWithString:versionText];
    version.font = [NSFont systemFontOfSize:[NSFont smallSystemFontSize]];
    version.textColor = [NSColor secondaryLabelColor];
    version.alignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:version];

    /* close button */
    NSButton *close = [NSButton buttonWithTitle:@"Close" target:self action:@selector(close:)];
    close.keyEquivalent = @"\r";
    close.bezelStyle = NSBezelStyleRounded;
    close.translatesAutoresizingMaskIntoConstraints = NO;
    [content addSubview:close];
    [NSLayoutConstraint activateConstraints:@[
        [close.centerXAnchor constraintEqualToAnchor:content.centerXAnchor],
        [close.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-16],
    ]];

    [panel center];
    [panel makeKeyAndOrderFront:nil];
}

- (void)openRepo:(id)sender {
    [[NSWorkspace sharedWorkspace] openURL:
        [NSURL URLWithString:@"https://github.com/xi7ea/foomi"]];
}

- (void)close:(id)sender {
    [self.panel close];
    self.panel = nil;
}

- (void)windowWillClose:(NSNotification *)notification {
    self.panel = nil;
}

@end

@interface FoomiMenuTarget : NSObject
- (void)showAbout:(id)sender;
- (void)reloadMods:(id)sender;
- (void)reloadApp:(id)sender;
@end

@implementation FoomiMenuTarget

- (void)showAbout:(id)sender {
    [FoomiAboutWindowController show];
}


- (void)reloadMods:(id)sender {
    FoomiReloadPlugins();
}

- (void)reloadApp:(id)sender {
    FoomiReloadApplication();
}

@end

static NSMenuItem *BuildPluginsMenuItem(void) {
    NSMenuItem *pluginsItem = [[NSMenuItem alloc] initWithTitle:@"Plugins"
                                                        action:nil
                                                 keyEquivalent:@""];
    NSMenu *pluginsMenu = [[NSMenu alloc] initWithTitle:@"Plugins"];
    pluginsMenu.autoenablesItems = NO;

    NSArray<NSDictionary<NSString *, NSString *> *> *plugins = FoomiRegisteredPlugins();
    if (plugins.count == 0) {
        NSMenuItem *empty = [[NSMenuItem alloc] initWithTitle:@"No plugins loaded"
                                                      action:nil
                                               keyEquivalent:@""];
        empty.enabled = NO;
        [pluginsMenu addItem:empty];
    } else {
        for (NSDictionary<NSString *, NSString *> *plugin in plugins) {
            BOOL enabled = [plugin[@"enabled"] boolValue];
            NSString *title = [NSString stringWithFormat:@"%@  %@%@",
                               plugin[@"name"], plugin[@"version"],
                               enabled ? @"" : @"  (disabled)"];
            NSMenuItem *entry = [[NSMenuItem alloc] initWithTitle:title
                                                          action:nil
                                                   keyEquivalent:@""];
            entry.enabled = NO;
            [pluginsMenu addItem:entry];
        }
    }

    [pluginsMenu addItem:[NSMenuItem separatorItem]];

    NSMenuItem *manage = [[NSMenuItem alloc] initWithTitle:@"Manage Plugins…"
                                                   action:@selector(openPlugins:)
                                            keyEquivalent:@""];
    manage.target = [FoomiSettingsController shared];
    [pluginsMenu addItem:manage];

    pluginsItem.submenu = pluginsMenu;
    pluginsItem.representedObject = @"foomi";
    return pluginsItem;
}

static NSMenuItem *FindModsMenuItem(NSMenu *mainMenu) {
    for (NSMenuItem *item in mainMenu.itemArray) {
        if ([item.title isEqualToString:@"Mods"]) return item;
    }
    return nil;
}

void FoomiBuildModsMenu(void) {
    @try {
        NSMenu *mainMenu = NSApp.mainMenu;
        if (!mainMenu) {
            foomi_log(@"mods menu not built: no main menu");
            return;
        }

        NSMenuItem *modsItem = FindModsMenuItem(mainMenu);
        NSMenu *modsMenu = modsItem.submenu;
        if (!modsMenu) {
            modsMenu = [[NSMenu alloc] initWithTitle:@"Mods"];
            modsMenu.autoenablesItems = NO;
            if (modsItem) {
                modsItem.submenu = modsMenu;
            }
        }

        /* drop anything foomi added on a previous build */
        for (NSMenuItem *item in [modsMenu.itemArray copy]) {
            if ([item.representedObject isEqualToString:@"foomi"]) {
                [modsMenu removeItem:item];
            }
        }

        [modsMenu addItem:BuildPluginsMenuItem()];

        NSMenuItem *topSeparator = [NSMenuItem separatorItem];
        topSeparator.representedObject = @"foomi";
        [modsMenu addItem:topSeparator];

        /* the dashboard belongs to foomi itself, not to an optional plugin */
        NSMenuItem *openMenu = [[NSMenuItem alloc] initWithTitle:@"Open Menu"
                                                         action:@selector(open:)
                                                  keyEquivalent:@","];
        openMenu.keyEquivalentModifierMask =
            NSEventModifierFlagCommand | NSEventModifierFlagOption;
        openMenu.target = [FoomiSettingsController shared];
        openMenu.representedObject = @"foomi";
        [modsMenu addItem:openMenu];

        for (FoomiMenuEntry *entry in gEntries) {
            NSMenuItem *item = nil;

            switch (entry.kind) {
                case FoomiMenuEntryKindSeparator:
                    item = [NSMenuItem separatorItem];
                    break;

                case FoomiMenuEntryKindSection: {
                    item = [[NSMenuItem alloc] initWithTitle:entry.title
                                                     action:nil
                                              keyEquivalent:@""];
                    item.attributedTitle = SectionTitle(entry.title);
                    item.enabled = NO;
                    break;
                }

                case FoomiMenuEntryKindItem:
                default: {
                    item = [[NSMenuItem alloc] initWithTitle:entry.title
                                                     action:entry.action
                                              keyEquivalent:entry.keyEquivalent ?: @""];
                    item.keyEquivalentModifierMask = entry.modifiers;
                    item.target = entry.target;
                    break;
                }
            }

            item.representedObject = @"foomi";
            [modsMenu addItem:item];
        }

        NSMenuItem *separator = [NSMenuItem separatorItem];
        separator.representedObject = @"foomi";
        [modsMenu addItem:separator];

        static FoomiMenuTarget *menuTarget = nil;
        if (!menuTarget) menuTarget = [FoomiMenuTarget new];

        NSMenuItem *reload = [[NSMenuItem alloc] initWithTitle:@"Reload Mods"
                                                        action:@selector(reloadMods:)
                                                 keyEquivalent:@""];
        reload.target = menuTarget;
        reload.representedObject = @"foomi";
        [modsMenu addItem:reload];

        NSMenuItem *reloadApp = [[NSMenuItem alloc] initWithTitle:@"Reload App"
                                                          action:@selector(reloadApp:)
                                                   keyEquivalent:@""];
        reloadApp.target = menuTarget;
        reloadApp.representedObject = @"foomi";
        [modsMenu addItem:reloadApp];

        NSMenuItem *about = [[NSMenuItem alloc] initWithTitle:@"About foomi"
                                                      action:@selector(showAbout:)
                                               keyEquivalent:@""];
        about.target = menuTarget;
        about.representedObject = @"foomi";
        [modsMenu addItem:about];

        if (!modsItem) {
            NSMenuItem *newItem = [[NSMenuItem alloc] initWithTitle:@"Mods"
                                                            action:nil
                                                     keyEquivalent:@""];
            newItem.submenu = modsMenu;
            [mainMenu addItem:newItem];
        }

        foomi_log(@"built mods menu (%lu plugin entries)", (unsigned long)gEntries.count);
    } @catch (NSException *exception) {
        foomi_log(@"menu error: %@", exception);
    }
}
