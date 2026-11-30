/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_now_playing_h
#define foomi_now_playing_h

#import <Foundation/Foundation.h>

/*
 * Snapshot of what foobar2000 is currently playing.
 *
 * Strings are owned by the caller (allocated with strdup) and must be
 * free()d by the caller. Any field may be NULL if unknown.
 */
typedef struct {
    char *title;
    char *artist;
    char *album;
    double duration;   /* seconds, 0 if unknown */
    double position;   /* seconds, 0 if unknown */
    BOOL   playing;    /* YES if actively playing, NO if paused/stopped */
} FoomiNowPlaying;

/*
 * Fill `out` with the current now-playing state.
 *
 * Returns YES if a track is loaded (playing or paused), NO if nothing is
 * loaded or the data could not be read. When NO is returned, `out` is
 * zeroed and the caller must not free anything.
 */
BOOL FoomiGetNowPlaying(FoomiNowPlaying *out);

/*
 * Free the strings in a struct previously filled by FoomiGetNowPlaying.
 * Safe to call on a zeroed struct.
 */
void FoomiFreeNowPlaying(FoomiNowPlaying *np);

#endif /* foomi_now_playing_h */