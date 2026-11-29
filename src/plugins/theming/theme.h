/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_theme_h
#define foomi_theme_h

#import <AppKit/AppKit.h>

typedef NS_ENUM(NSInteger, ThemeStyle) {
    ThemeStyleOpaque = 0,
    ThemeStyleTranslucent = 1,
    ThemeStyleBlurred = 2,
    ThemeStyleGlass = 3,
};

/*
 * The theming mod's state. Everything here is persisted to
 * ~/.config/foomi/theme.conf.
 */
@interface FoomiTheme : NSObject

@property (nonatomic) ThemeStyle style;
@property (nonatomic) CGFloat opacity;
@property (nonatomic) CGFloat blurRadius;

@property (nonatomic, strong) NSColor *primaryColor;
@property (nonatomic) BOOL useCustomPrimary;

@property (nonatomic, strong) NSColor *playlistColor;
@property (nonatomic) BOOL useCustomPlaylist;

@property (nonatomic, strong) NSColor *fontColor;
@property (nonatomic) BOOL useCustomFontColor;

@property (nonatomic, copy) NSString *backgroundImagePath;
@property (nonatomic) CGFloat backgroundImageOpacity;
@property (nonatomic) BOOL useBackgroundImage;

@property (nonatomic) CGFloat sectionTransparency;
@property (nonatomic) BOOL useSectionTransparency;

@property (nonatomic) CGFloat fontSize;
@property (nonatomic, copy) NSString *fontName;
@property (nonatomic, copy) NSString *customFontPath;

/* values derived from the settings above, recomputed by updateDerivedColors */
@property (nonatomic, readonly) NSColor *backgroundColor;
@property (nonatomic, readonly) NSColor *resolvedPlaylistBackgroundColor;
@property (nonatomic, readonly) NSColor *resolvedSelectionColor;
@property (nonatomic, readonly) NSColor *resolvedTextColor;

+ (instancetype)shared;

- (void)load;
- (void)save;
- (void)updateDerivedColors;

- (NSColor *)resolvedPrimaryColor;

@end

#endif /* foomi_theme_h */
