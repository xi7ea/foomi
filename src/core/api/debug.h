/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_debug_h
#define foomi_debug_h

#import <Foundation/Foundation.h>

/* Dump the full view tree of every non-NS window to the log, with class
 * names, frames, and any text content found on NSTextField/NSButton/etc.
 * Handy while wiring new hacks into fb2k's private view hierarchy. */
void FoomiDebugDumpViewTree(void);

/* Dump only the window titles and the text of the now-playing-ish classes.
 * Less noisy than the full dump. */
void FoomiDebugDumpNowPlaying(void);

#endif /* foomi_debug_h */