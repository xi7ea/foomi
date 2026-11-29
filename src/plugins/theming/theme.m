/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "plugins/theming/theme.h"

#import "core/log.h"
#import "lib/config.h"
#import "plugins/theming/apply.h"

#define DEFAULT_BACKGROUND [NSColor colorWithCalibratedRed:0.12 green:0.12 blue:0.12 alpha:1.0]
#define DEFAULT_TEXT [NSColor colorWithCalibratedRed:0.95 green:0.95 blue:0.95 alpha:1.0]

static NSString *ColorToString(NSColor *color) {
    if (!color) return nil;

    NSColor *rgb = [color colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
    if (!rgb) return nil;

    CGFloat r, g, b, a;
    [rgb getRed:&r green:&g blue:&b alpha:&a];
    return [NSString stringWithFormat:@"%.3f,%.3f,%.3f,%.3f", r, g, b, a];
}

static NSColor *ColorFromString(NSString *string) {
    NSArray<NSString *> *components = [string componentsSeparatedByString:@","];
    if (components.count != 4) return nil;

    return [NSColor colorWithRed:[components[0] doubleValue]
                           green:[components[1] doubleValue]
                            blue:[components[2] doubleValue]
                           alpha:[components[3] doubleValue]];
}

@implementation FoomiTheme

+ (instancetype)shared {
    static FoomiTheme *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[FoomiTheme alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _style = ThemeStyleOpaque;
        _opacity = 0.84;
        _blurRadius = 20.0;

        _primaryColor = DEFAULT_BACKGROUND;
        _useCustomPrimary = NO;

        _playlistColor = nil;
        _useCustomPlaylist = NO;

        _fontColor = nil;
        _useCustomFontColor = NO;

        _backgroundImagePath = nil;
        _backgroundImageOpacity = 0.5;
        _useBackgroundImage = NO;

        _sectionTransparency = 0.85;
        _useSectionTransparency = NO;

        _fontSize = 13.0;
        _fontName = @"Helvetica Neue";
        _customFontPath = nil;

        [self updateDerivedColors];
    }
    return self;
}

- (NSColor *)resolvedPrimaryColor {
    return self.primaryColor ?: DEFAULT_BACKGROUND;
}

- (void)updateDerivedColors {
    NSColor *primary = [self resolvedPrimaryColor];

    if (self.style == ThemeStyleGlass) {
        /* a strong dark tint keeps text readable over whatever is behind */
        _backgroundColor = [NSColor colorWithCalibratedWhite:0.06 alpha:0.82];
        _resolvedPlaylistBackgroundColor = [NSColor colorWithCalibratedWhite:0.06 alpha:0.88];
    } else if (self.style == ThemeStyleOpaque) {
        /* opaque means opaque: section transparency is a translucent-only nicety */
        _backgroundColor = primary;
        _resolvedPlaylistBackgroundColor = (self.useCustomPlaylist && self.playlistColor)
            ? [self.playlistColor colorWithAlphaComponent:1.0]
            : primary;
    } else {
        _backgroundColor = primary;

        NSColor *playlist = (self.useCustomPlaylist && self.playlistColor)
            ? self.playlistColor
            : [primary colorWithAlphaComponent:0.85];

        if (self.useSectionTransparency) {
            playlist = [playlist colorWithAlphaComponent:self.sectionTransparency];
        }

        _resolvedPlaylistBackgroundColor = playlist;
    }

    CGFloat hue = 0.0, saturation = 0.0, brightness = 0.0, alpha = 1.0;
    [primary getHue:&hue saturation:&saturation brightness:&brightness alpha:&alpha];

    _resolvedSelectionColor = [NSColor colorWithCalibratedHue:hue
                                                  saturation:saturation
                                                  brightness:brightness * 0.6
                                                       alpha:0.8];

    _resolvedTextColor = (self.useCustomFontColor && self.fontColor)
        ? self.fontColor
        : DEFAULT_TEXT;
}

- (void)load {
    NSDictionary<NSString *, NSString *> *conf = FoomiConfigRead(@"theme");
    if (conf.count == 0) {
        [self updateDerivedColors];
        return;
    }

    if (conf[@"style"]) self.style = (ThemeStyle)[conf[@"style"] integerValue];
    if (conf[@"opacity"]) self.opacity = [conf[@"opacity"] doubleValue];
    if (conf[@"blurRadius"]) self.blurRadius = [conf[@"blurRadius"] doubleValue];
    if (conf[@"sectionTransparency"]) self.sectionTransparency = [conf[@"sectionTransparency"] doubleValue];
    if (conf[@"useSectionTransparency"]) self.useSectionTransparency = [conf[@"useSectionTransparency"] boolValue];

    if (conf[@"fontSize"]) self.fontSize = [conf[@"fontSize"] doubleValue];
    if (conf[@"fontName"].length) self.fontName = conf[@"fontName"];

    self.customFontPath = conf[@"customFontPath"].length ? conf[@"customFontPath"] : nil;

    NSColor *color = ColorFromString(conf[@"primaryColor"]);
    if (color) {
        self.primaryColor = color;
        self.useCustomPrimary = YES;
    } else {
        self.useCustomPrimary = [conf[@"useCustomPrimary"] boolValue];
        self.primaryColor = DEFAULT_BACKGROUND;
    }

    color = ColorFromString(conf[@"playlistColor"]);
    if (color) {
        self.playlistColor = color;
        self.useCustomPlaylist = YES;
    } else {
        self.useCustomPlaylist = [conf[@"useCustomPlaylist"] boolValue];
        self.playlistColor = nil;
    }

    color = ColorFromString(conf[@"fontColor"]);
    if (color) {
        self.fontColor = color;
        self.useCustomFontColor = YES;
    } else {
        self.useCustomFontColor = [conf[@"useCustomFontColor"] boolValue];
        self.fontColor = nil;
    }

    self.backgroundImagePath = conf[@"backgroundImagePath"].length
        ? conf[@"backgroundImagePath"]
        : nil;
    if (conf[@"useBackgroundImage"]) {
        self.useBackgroundImage = [conf[@"useBackgroundImage"] boolValue] &&
                                  self.backgroundImagePath != nil;
    } else {
        /* older configs only stored the path */
        self.useBackgroundImage = self.backgroundImagePath != nil;
    }
    if (conf[@"backgroundImageOpacity"]) {
        self.backgroundImageOpacity = [conf[@"backgroundImageOpacity"] doubleValue];
    }

    if (self.customFontPath) {
        FoomiLoadCustomFont();
    }

    [self updateDerivedColors];
}

- (void)save {
    NSMutableDictionary<NSString *, NSString *> *conf = [NSMutableDictionary dictionary];

    conf[@"style"] = [NSString stringWithFormat:@"%ld", (long)self.style];
    conf[@"opacity"] = [NSString stringWithFormat:@"%.3f", self.opacity];
    conf[@"blurRadius"] = [NSString stringWithFormat:@"%.1f", self.blurRadius];
    conf[@"fontSize"] = [NSString stringWithFormat:@"%.1f", self.fontSize];
    conf[@"fontName"] = self.fontName ?: @"Helvetica Neue";
    conf[@"useCustomPrimary"] = self.useCustomPrimary ? @"1" : @"0";

    NSString *color = ColorToString(self.primaryColor);
    if (self.useCustomPrimary && color) conf[@"primaryColor"] = color;

    conf[@"useCustomPlaylist"] = self.useCustomPlaylist ? @"1" : @"0";
    color = ColorToString(self.playlistColor);
    if (self.useCustomPlaylist && color) conf[@"playlistColor"] = color;

    conf[@"useCustomFontColor"] = self.useCustomFontColor ? @"1" : @"0";
    color = ColorToString(self.fontColor);
    if (self.useCustomFontColor && color) conf[@"fontColor"] = color;

    conf[@"useBackgroundImage"] = self.useBackgroundImage ? @"1" : @"0";
    if (self.useBackgroundImage && self.backgroundImagePath) {
        conf[@"backgroundImagePath"] = self.backgroundImagePath;
        conf[@"backgroundImageOpacity"] = [NSString stringWithFormat:@"%.3f", self.backgroundImageOpacity];
    }

    conf[@"useSectionTransparency"] = self.useSectionTransparency ? @"1" : @"0";
    conf[@"sectionTransparency"] = [NSString stringWithFormat:@"%.3f", self.sectionTransparency];

    if (self.customFontPath) conf[@"customFontPath"] = self.customFontPath;

    FoomiConfigWrite(@"theme", conf);
}

@end
