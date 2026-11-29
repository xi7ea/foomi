/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "core/app.h"

#import <AppKit/AppKit.h>

#import "core/log.h"

void FoomiReloadApplication(void) {
    NSString *bundlePath = [NSBundle mainBundle].bundlePath;
    if (!bundlePath.length) return;

    foomi_log(@"reloading foobar2000");

    NSTask *task = [[NSTask alloc] init];
    task.launchPath = @"/usr/bin/open";
    task.arguments = @[ @"-n", bundlePath ];

    @try {
        [task launch];
    } @catch (NSException *exception) {
        foomi_log(@"reload failed: %@", exception);
        return;
    }

    /* give the new instance a moment to come up before this one goes away */
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [NSApp terminate:nil];
    });
}
