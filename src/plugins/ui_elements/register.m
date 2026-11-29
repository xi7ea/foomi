/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "plugins/ui_elements/register.h"

#import "core/menu.h"
#import "core/plugin.h"
#import "plugins/ui_elements/ui_elements.h"

static void UIElementsLoad(void) {
    FoomiUIElementsPrepare();
    FoomiMenuAddItem(@"UI Elements", @"", 0,
                     [FoomiUIElementsController shared], @selector(open:));
}

static const FoomiPlugin kUIElementsPlugin = {
    .identifier = "com.foomi.ui-elements",
    .name = "UI Elements",
    .version = "0.2.0",
    .load = UIElementsLoad,
    .activate = NULL,
    .reload = NULL,
};

void FoomiUIElementsRegister(void) {
    FoomiRegisterPlugin(&kUIElementsPlugin);
}
