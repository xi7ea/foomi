/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_menu_h
#define foomi_menu_h

#import <AppKit/AppKit.h>

/*
 * Plugins contribute entries to the "Mods" menu while they load.
 * The menu itself is assembled later, once foobar2000's menu bar exists.
 */
void FoomiMenuAddItem(NSString *title,
                      NSString *keyEquivalent,
                      NSEventModifierFlags modifiers,
                      id target,
                      SEL action);
void FoomiMenuAddSeparator(void);
void FoomiMenuAddSection(NSString *title);

void FoomiBuildModsMenu(void);

#endif /* foomi_menu_h */
