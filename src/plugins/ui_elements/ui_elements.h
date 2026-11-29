/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_ui_elements_h
#define foomi_ui_elements_h

#import <AppKit/AppKit.h>

@interface FoomiUIElementsController : NSObject
+ (instancetype)shared;
- (void)open:(id)sender;
@end

/* back up the stock icons before anything can replace them */
void FoomiUIElementsPrepare(void);

#endif /* foomi_ui_elements_h */
