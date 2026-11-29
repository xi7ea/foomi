/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_app_h
#define foomi_app_h

/*
 * Relaunches foobar2000 as a fresh process and quits this one.
 * The new instance inherits the environment foomi was loaded with, so the
 * injected dylib (or the installed copy) is loaded again.
 */
void FoomiReloadApplication(void);

#endif /* foomi_app_h */
