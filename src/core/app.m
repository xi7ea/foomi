/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "core/app.h"

#import <AppKit/AppKit.h>

#import "core/log.h"

void FoomiReloadApplication(void) {
    NSString *execPath = [NSBundle mainBundle].executablePath;
    if (!execPath.length) {
        execPath = [[NSProcessInfo processInfo] arguments].firstObject;
    }

    foomi_log(@"reload: exec = %@", execPath ?: @"(nil)");
    if (!execPath.length) {
        foomi_log(@"reload aborted: no exec path");
        return;
    }

    foomi_log(@"reloading foobar2000");
    const char *cPath = [execPath fileSystemRepresentation];
    char *const argv[] = { (char *)cPath, NULL };
    execv(cPath, argv);

    /* only reached if execv fails */
    foomi_log(@"execv failed: %s", strerror(errno));
}
