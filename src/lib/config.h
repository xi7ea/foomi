/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_config_h
#define foomi_config_h

#import <Foundation/Foundation.h>

/* ~/.config/foomi */
NSString *FoomiConfigDirectory(void);

/* ~/.config/foomi/<name>.conf */
NSString *FoomiConfigFilePath(NSString *name);

/* simple key=value config reader; returns an empty dictionary on failure */
NSDictionary<NSString *, NSString *> *FoomiConfigRead(NSString *name);

/* writes keys sorted alphabetically so the file stays diff-friendly */
BOOL FoomiConfigWrite(NSString *name, NSDictionary<NSString *, NSString *> *values);

#endif /* foomi_config_h */
