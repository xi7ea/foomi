/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "plugins/theming/register.h"

#import "core/menu.h"
#import "core/plugin.h"
#import "plugins/theming/apply.h"
#import "plugins/theming/settings.h"
#import "plugins/theming/theme.h"

static void ThemingLoad(void) {
    [[FoomiTheme shared] load];
    FoomiMenuAddItem(@"Open Menu", @",",
                     NSEventModifierFlagCommand | NSEventModifierFlagOption,
                     [FoomiSettingsController shared], @selector(open:));
}

static void ThemingActivate(void) {
    FoomiInstallHooks();
    FoomiStartPeriodicRefresh();
    FoomiApplyTheme();
}

static void ThemingReload(void) {
    FoomiApplyTheme();
}

static const FoomiPlugin kThemingPlugin = {
    .identifier = "com.foomi.theming",
    .name = "Theming",
    .version = "0.2.0",
    .load = ThemingLoad,
    .activate = ThemingActivate,
    .reload = ThemingReload,
};

void FoomiThemingRegister(void) {
    FoomiRegisterPlugin(&kThemingPlugin);
}
