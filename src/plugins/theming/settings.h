/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_settings_h
#define foomi_settings_h

#import <AppKit/AppKit.h>

@interface FoomiSettingsController : NSObject
+ (instancetype)shared;
- (void)open:(id)sender;
- (void)openPlugins:(id)sender;
- (void)refreshAppearance:(id)sender;
@end

void FoomiShowSettings(void);

#endif /* foomi_settings_h */
