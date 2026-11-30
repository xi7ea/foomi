/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "plugins/plugins.h"

#import "plugins/theming/register.h"
#import "plugins/ui_elements/register.h"
#import "plugins/discord_rpc/register.h"

void FoomiLoadPlugins(void) {
    FoomiThemingRegister();
    FoomiUIElementsRegister();
    FoomiDiscordRegister();
}
