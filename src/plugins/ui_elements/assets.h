/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_ui_assets_h
#define foomi_ui_assets_h

#import <Foundation/Foundation.h>

/* icon file structure */
typedef struct {
    NSString *filename;
    NSString *displayName;
} IconFile;

/* list of non-nib (standard image) files */
// note: it *may* be possible to modify the nib files? I haven't
// looked too much into it and all nib decomp tools seem to be ancient.
static IconFile iconFiles[] = {
    {@"btn-play256.png", @"Play Button"},
    {@"btn-pause256.png", @"Pause Button"},
    {@"btn-next256.png", @"Next Button"},
    {@"btn-prev256.png", @"Previous Button"},
    {@"btn-stop256.png", @"Stop Button"},
    {@"btn-rand256.png", @"Random Button"},
    {@"album-art-stub.png", @"Album Art Stub"}
};

/* Number of icons in the array */
static const int iconCount = sizeof(iconFiles) / sizeof(iconFiles[0]);

#endif /* foomi_ui_assets_h */
