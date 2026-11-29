/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_log_h
#define foomi_log_h

#import <Foundation/Foundation.h>

#define foomi_log(fmt, ...) NSLog(@"\x1B[1;33mfoomi\x1B[0m: " fmt, ##__VA_ARGS__)

#endif /* foomi_log_h */
