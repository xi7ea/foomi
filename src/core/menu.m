/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "core/menu.h"

#import <AppKit/AppKit.h>

#import "core/app.h"
#import "core/log.h"
#import "core/plugin.h"
#import "core/version.h"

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

@interface FoomiMenuTarget : NSObject
- (void)showAbout:(id)sender;
- (void)reloadMods:(id)sender;
- (void)reloadApp:(id)sender;
@end

@implementation FoomiMenuTarget

- (void)showAbout:(id)sender {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @FOOMI_DISPLAY_NAME;
    alert.informativeText = [NSString stringWithFormat:
        @"A mod for foobar2000 built around customization and control.\n\n"
         "Version %s",
        FOOMI_VERSION];
    [alert addButtonWithTitle:@"Close"];
    [alert runModal];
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
            NSString *title = [NSString stringWithFormat:@"%@  %@",
                               plugin[@"name"], plugin[@"version"]];
            NSMenuItem *entry = [[NSMenuItem alloc] initWithTitle:title
                                                          action:nil
                                                   keyEquivalent:@""];
            entry.enabled = NO;
            [pluginsMenu addItem:entry];
        }
    }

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

        NSMenuItem *version = [[NSMenuItem alloc]
            initWithTitle:[NSString stringWithFormat:@"foomi %s", FOOMI_VERSION]
                   action:nil
            keyEquivalent:@""];
        version.enabled = NO;
        version.representedObject = @"foomi";
        [modsMenu addItem:version];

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
