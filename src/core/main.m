/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import <AppKit/AppKit.h>

#import "core/log.h"
#import "core/menu.h"
#import "core/plugin.h"
#import "plugins/plugins.h"

static void FoomiBootWhenReady(NSInteger attempt) {
    /* fb2k can take a while to finish building its menu bar */
    if (NSApp.mainMenu || attempt >= 40) {
        @try {
            [NSApp setAppearance:[NSAppearance appearanceNamed:NSAppearanceNameDarkAqua]];
        } @catch (id exception) {
        }

        FoomiActivatePlugins();
        FoomiBuildModsMenu();

        foomi_log(@"mods injected, no errors");
        return;
    }

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        FoomiBootWhenReady(attempt + 1);
    });
}

__attribute__((constructor)) static void FoomiInitialize(void) {
    foomi_log(@"loaded!");

    FoomiLoadPlugins();

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        FoomiBootWhenReady(0);
    });
}
