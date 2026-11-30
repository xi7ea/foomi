/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_apply_h
#define foomi_apply_h

#import <AppKit/AppKit.h>

/* mark the theming plugin as loaded; theme changes are ignored until then */
void FoomiSetThemingActive(BOOL active);

/* re-derive colors and push the theme onto every foobar2000 window */
void FoomiApplyTheme(void);

/* swizzle the views that need to cooperate with the theme */
void FoomiInstallHooks(void);

/* keep fb2k's dynamic views looking right while it rebuilds them */
void FoomiStartPeriodicRefresh(void);

void FoomiApplyFontToView(NSView *view);
void FoomiLoadCustomFont(void);

#endif /* foomi_apply_h */
