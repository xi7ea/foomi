/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "plugins/theming/settings.h"

#import "core/log.h"
#import "core/plugin.h"
#import "core/version.h"
#import "lib/config.h"
#import "lib/ui.h"
#import "plugins/theming/apply.h"
#import "plugins/theming/theme.h"

static NSArray<NSString *> *SystemFontNames(void) {
    NSArray<NSString *> *families = [NSFontManager sharedFontManager].availableFontFamilies;
    return [families sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
}

@interface FoomiSettingsController () <NSWindowDelegate>
- (void)buildWindow;
- (void)buildContentInView:(NSView *)content;
- (FoomiCardView *)addCardToView:(NSView *)content y:(CGFloat *)y height:(CGFloat)height;
- (CGFloat)addSliderRowToCard:(FoomiCardView *)card
                            y:(CGFloat)y
                        title:(NSString *)title
                   valueLabel:(NSTextField * __strong *)valueLabel
                       slider:(NSSlider * __strong *)slider
                          min:(double)min
                          max:(double)max
                        value:(double)value
                       action:(SEL)action;
- (CGFloat)addColorRowToCard:(FoomiCardView *)card
                           y:(CGFloat)y
                       title:(NSString *)title
                        well:(NSColorWell * __strong *)well
                  resetTitle:(NSString *)resetTitle
                 resetAction:(SEL)resetAction;
- (void)updateUI;
@end

@implementation FoomiSettingsController {
    NSWindow *_window;
    NSScrollView *_scrollView;

    NSSegmentedControl *_styleControl;
    NSSlider *_opacitySlider;
    NSSlider *_blurSlider;
    NSSlider *_sectionSlider;
    NSSlider *_bgOpacitySlider;
    NSSlider *_fontSizeSlider;

    NSTextField *_opacityValue;
    NSTextField *_blurValue;
    NSTextField *_sectionValue;
    NSTextField *_bgOpacityValue;
    NSTextField *_fontSizeValue;

    NSColorWell *_windowColorWell;
    NSColorWell *_sidebarColorWell;
    NSColorWell *_textColorWell;

    NSTextField *_fontFileLabel;
    NSTextField *_bgFileLabel;
    NSPopUpButton *_fontDropdown;
}

+ (instancetype)shared {
    static FoomiSettingsController *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[FoomiSettingsController alloc] init];
    });
    return instance;
}

#pragma mark - window

- (void)open:(id)sender {
    if (!_window) {
        [self buildWindow];
    }

    if (!_window.isVisible) {
        [_window center];
    }

    [_window makeKeyAndOrderFront:nil];
    [self updateUI];
}

- (void)refreshAppearance:(id)sender {
    FoomiApplyTheme();
    [self updateUI];
}

- (void)closeWindow:(id)sender {
    [_window close];
}

- (void)windowWillClose:(NSNotification *)notification {
    /* keep the window around so reopening is instant */
}

- (void)buildWindow {
    NSRect frame = NSMakeRect(0, 0, 760, 620);

    _window = [[NSWindow alloc] initWithContentRect:frame
                                          styleMask:(NSWindowStyleMaskTitled |
                                                     NSWindowStyleMaskClosable |
                                                     NSWindowStyleMaskMiniaturizable |
                                                     NSWindowStyleMaskResizable |
                                                     NSWindowStyleMaskFullSizeContentView)
                                            backing:NSBackingStoreBuffered
                                              defer:NO];
    _window.title = @"foomi";
    _window.titleVisibility = NSWindowTitleHidden;
    _window.titlebarAppearsTransparent = YES;
    _window.movableByWindowBackground = YES;
    _window.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    _window.backgroundColor = [NSColor clearColor];
    _window.opaque = NO;
    _window.hasShadow = YES;
    _window.contentMinSize = NSMakeSize(760, 500);
    _window.contentMaxSize = NSMakeSize(760, CGFLOAT_MAX);
    _window.releasedWhenClosed = NO;
    _window.delegate = self;

    NSVisualEffectView *background = FoomiBackgroundView(frame);
    _window.contentView = background;

    CGFloat headerHeight = 104.0;

    FoomiFlippedView *header = [[FoomiFlippedView alloc]
        initWithFrame:NSMakeRect(0, frame.size.height - headerHeight,
                                 frame.size.width, headerHeight)];
    header.autoresizingMask = NSViewWidthSizable | NSViewMinYMargin;

    NSTextField *title = FoomiLabel(@"foomi", 26, NSFontWeightBold, [NSColor labelColor]);
    title.frame = NSMakeRect(28, 40, 320, 34);
    [header addSubview:title];

    NSTextField *subtitle = FoomiLabel(@"Mods, appearance and behavior",
                                       12, NSFontWeightRegular,
                                       [NSColor secondaryLabelColor]);
    subtitle.frame = NSMakeRect(29, 74, 420, 18);
    [header addSubview:subtitle];

    NSTextField *version = FoomiLabel([NSString stringWithFormat:@"v%s", FOOMI_VERSION],
                                      11, NSFontWeightMedium,
                                      [NSColor tertiaryLabelColor]);
    version.alignment = NSTextAlignmentRight;
    version.frame = NSMakeRect(frame.size.width - 28 - 160, 52, 160, 18);
    version.autoresizingMask = NSViewMinXMargin;
    [header addSubview:version];

    NSBox *headerSeparator = FoomiSeparator();
    headerSeparator.frame = NSMakeRect(0, headerHeight - 1, frame.size.width, 1);
    headerSeparator.autoresizingMask = NSViewWidthSizable;
    [header addSubview:headerSeparator];

    [background addSubview:header];

    _scrollView = [[NSScrollView alloc]
        initWithFrame:NSMakeRect(0, 0, frame.size.width,
                                 frame.size.height - headerHeight)];
    _scrollView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    _scrollView.drawsBackground = NO;
    _scrollView.borderType = NSNoBorder;
    _scrollView.hasVerticalScroller = YES;
    _scrollView.autohidesScrollers = YES;
    _scrollView.scrollerStyle = NSScrollerStyleOverlay;
    [background addSubview:_scrollView];

    FoomiFlippedView *content = [[FoomiFlippedView alloc]
        initWithFrame:NSMakeRect(0, 0, frame.size.width, 100)];
    content.autoresizingMask = NSViewWidthSizable;
    [self buildContentInView:content];

    _scrollView.documentView = content;
}

- (FoomiCardView *)addCardToView:(NSView *)content y:(CGFloat *)y height:(CGFloat)height {
    CGFloat padding = 28.0;
    CGFloat width = content.frame.size.width - padding * 2;

    FoomiCardView *card = [[FoomiCardView alloc]
        initWithFrame:NSMakeRect(padding, *y, width, height)];
    [content addSubview:card];

    *y += height + 16;
    return card;
}

- (CGFloat)addSliderRowToCard:(FoomiCardView *)card
                            y:(CGFloat)y
                        title:(NSString *)title
                   valueLabel:(NSTextField * __strong *)valueLabel
                       slider:(NSSlider * __strong *)slider
                          min:(double)min
                          max:(double)max
                        value:(double)value
                       action:(SEL)action {
    CGFloat width = card.frame.size.width;

    NSTextField *label = FoomiLabel(title, 13, NSFontWeightRegular, [NSColor labelColor]);
    label.frame = NSMakeRect(20, y, 220, 18);
    [card addSubview:label];

    NSTextField *valueText = FoomiValueLabel();
    valueText.frame = NSMakeRect(width - 20 - 100, y, 100, 18);
    [card addSubview:valueText];

    NSSlider *sliderControl = [NSSlider sliderWithValue:value
                                               minValue:min
                                               maxValue:max
                                                 target:self
                                                 action:action];
    sliderControl.frame = NSMakeRect(20, y + 24, width - 40, 20);
    sliderControl.continuous = YES;
    FoomiStyleSlider(sliderControl);
    [card addSubview:sliderControl];

    if (valueLabel) *valueLabel = valueText;
    if (slider) *slider = sliderControl;

    return y + 50;
}

- (CGFloat)addColorRowToCard:(FoomiCardView *)card
                           y:(CGFloat)y
                       title:(NSString *)title
                        well:(NSColorWell * __strong *)well
                  resetTitle:(NSString *)resetTitle
                 resetAction:(SEL)resetAction {
    NSTextField *label = FoomiLabel(title, 13, NSFontWeightRegular, [NSColor labelColor]);
    label.frame = NSMakeRect(20, y + 4, 140, 18);
    [card addSubview:label];

    NSColorWell *colorWell = [[NSColorWell alloc] initWithFrame:NSMakeRect(170, y, 52, 26)];
    colorWell.target = self;
    colorWell.action = @selector(colorWellChanged:);
    [card addSubview:colorWell];

    NSButton *reset = FoomiButton(resetTitle, self, resetAction);
    reset.frame = NSMakeRect(234, y - 2, 110, 30);
    [card addSubview:reset];

    if (well) *well = colorWell;
    return y + 38;
}

- (void)buildContentInView:(NSView *)content {
    CGFloat y = 4.0;

    /* appearance */
    FoomiCardView *card = [self addCardToView:content y:&y height:250];

    NSTextField *appearanceTitle = FoomiSectionLabel(@"Appearance");
    appearanceTitle.frame = NSMakeRect(20, 14, 300, 14);
    [card addSubview:appearanceTitle];

    NSTextField *styleLabel = FoomiLabel(@"Window style", 13, NSFontWeightRegular, [NSColor labelColor]);
    styleLabel.frame = NSMakeRect(20, 42, 150, 18);
    [card addSubview:styleLabel];

    _styleControl = [NSSegmentedControl segmentedControlWithLabels:
        @[ @"Opaque", @"Translucent", @"Blurred", @"Glass" ]
                                                      trackingMode:NSSegmentSwitchTrackingSelectOne
                                                            target:self
                                                            action:@selector(styleChanged:)];
    _styleControl.frame = NSMakeRect(170, 34, card.frame.size.width - 190, 30);
    _styleControl.segmentStyle = NSSegmentStyleRounded;
    _styleControl.controlSize = NSControlSizeRegular;
    [card addSubview:_styleControl];

    CGFloat rowY = 78;
    rowY = [self addSliderRowToCard:card y:rowY title:@"Opacity"
                         valueLabel:&_opacityValue slider:&_opacitySlider
                                min:0.1 max:1.0 value:[FoomiTheme shared].opacity
                             action:@selector(opacityChanged:)];
    rowY = [self addSliderRowToCard:card y:rowY title:@"Blur radius"
                         valueLabel:&_blurValue slider:&_blurSlider
                                min:5.0 max:50.0 value:[FoomiTheme shared].blurRadius
                             action:@selector(blurChanged:)];
    rowY = [self addSliderRowToCard:card y:rowY title:@"Sidebar opacity"
                         valueLabel:&_sectionValue slider:&_sectionSlider
                                min:0.1 max:1.0 value:[FoomiTheme shared].sectionTransparency
                             action:@selector(sectionTransparencyChanged:)];

    /* colors */
    card = [self addCardToView:content y:&y height:160];

    NSTextField *colorsTitle = FoomiSectionLabel(@"Colors");
    colorsTitle.frame = NSMakeRect(20, 14, 300, 14);
    [card addSubview:colorsTitle];

    rowY = 42;
    rowY = [self addColorRowToCard:card y:rowY title:@"Window"
                              well:&_windowColorWell
                        resetTitle:@"Reset"
                       resetAction:@selector(resetWindowColor:)];
    rowY = [self addColorRowToCard:card y:rowY title:@"Sidebar"
                              well:&_sidebarColorWell
                        resetTitle:@"Reset"
                       resetAction:@selector(resetSidebarColor:)];
    [self addColorRowToCard:card y:rowY title:@"Text"
                       well:&_textColorWell
                 resetTitle:@"Reset"
                resetAction:@selector(resetTextColor:)];

    /* background */
    card = [self addCardToView:content y:&y height:176];

    NSTextField *backgroundTitle = FoomiSectionLabel(@"Background");
    backgroundTitle.frame = NSMakeRect(20, 14, 300, 14);
    [card addSubview:backgroundTitle];

    _bgFileLabel = FoomiLabel(@"No background image set", 12, NSFontWeightRegular,
                              [NSColor secondaryLabelColor]);
    _bgFileLabel.frame = NSMakeRect(20, 40, card.frame.size.width - 40, 18);
    _bgFileLabel.selectable = YES;
    [card addSubview:_bgFileLabel];

    NSButton *chooseImage = FoomiButton(@"Choose Image…", self, @selector(chooseBackgroundImage:));
    chooseImage.frame = NSMakeRect(20, 66, 140, 30);
    [card addSubview:chooseImage];

    NSButton *removeImage = FoomiButton(@"Remove", self, @selector(resetBackgroundImage:));
    removeImage.frame = NSMakeRect(172, 66, 100, 30);
    [card addSubview:removeImage];

    [self addSliderRowToCard:card y:106 title:@"Image opacity"
                  valueLabel:&_bgOpacityValue slider:&_bgOpacitySlider
                         min:0.05 max:1.0 value:[FoomiTheme shared].backgroundImageOpacity
                      action:@selector(backgroundOpacityChanged:)];

    /* typography */
    card = [self addCardToView:content y:&y height:210];

    NSTextField *typographyTitle = FoomiSectionLabel(@"Typography");
    typographyTitle.frame = NSMakeRect(20, 14, 300, 14);
    [card addSubview:typographyTitle];

    _fontFileLabel = FoomiLabel(@"No custom font loaded", 12, NSFontWeightRegular,
                                [NSColor secondaryLabelColor]);
    _fontFileLabel.frame = NSMakeRect(20, 40, card.frame.size.width - 40, 18);
    _fontFileLabel.selectable = YES;
    [card addSubview:_fontFileLabel];

    NSButton *loadFont = FoomiButton(@"Load Font File…", self, @selector(chooseFontFile:));
    loadFont.frame = NSMakeRect(20, 66, 140, 30);
    [card addSubview:loadFont];

    NSButton *resetFont = FoomiButton(@"Reset Font", self, @selector(resetFontFile:));
    resetFont.frame = NSMakeRect(172, 66, 110, 30);
    [card addSubview:resetFont];

    NSTextField *familyLabel = FoomiLabel(@"Family", 13, NSFontWeightRegular, [NSColor labelColor]);
    familyLabel.frame = NSMakeRect(20, 110, 80, 18);
    [card addSubview:familyLabel];

    _fontDropdown = [[NSPopUpButton alloc]
        initWithFrame:NSMakeRect(108, 104, 320, 30)
            pullsDown:NO];
    [_fontDropdown addItemsWithTitles:SystemFontNames()];
    _fontDropdown.target = self;
    _fontDropdown.action = @selector(fontFamilyChanged:);
    [card addSubview:_fontDropdown];

    [self addSliderRowToCard:card y:146 title:@"Size"
                  valueLabel:&_fontSizeValue slider:&_fontSizeSlider
                         min:9.0 max:24.0 value:[FoomiTheme shared].fontSize
                      action:@selector(fontSizeChanged:)];

    /* mods */
    NSArray<NSDictionary<NSString *, NSString *> *> *plugins = FoomiRegisteredPlugins();
    CGFloat modsHeight = 44 + MAX((CGFloat)plugins.count, 1) * 26 + 6;
    card = [self addCardToView:content y:&y height:modsHeight];

    NSTextField *modsTitle = FoomiSectionLabel(@"Mods");
    modsTitle.frame = NSMakeRect(20, 14, 300, 14);
    [card addSubview:modsTitle];

    CGFloat modY = 38;
    if (plugins.count == 0) {
        NSTextField *empty = FoomiLabel(@"No mods loaded", 12, NSFontWeightRegular,
                                        [NSColor secondaryLabelColor]);
        empty.frame = NSMakeRect(20, modY, card.frame.size.width - 40, 18);
        [card addSubview:empty];
    } else {
        for (NSDictionary<NSString *, NSString *> *plugin in plugins) {
            NSTextField *name = FoomiLabel(plugin[@"name"], 13,
                                           NSFontWeightSemibold, [NSColor labelColor]);
            name.frame = NSMakeRect(20, modY, 300, 18);
            [card addSubview:name];

            NSTextField *status = FoomiLabel(
                [NSString stringWithFormat:@"v%@ · Built-in", plugin[@"version"]],
                11, NSFontWeightRegular, [NSColor secondaryLabelColor]);
            status.alignment = NSTextAlignmentRight;
            status.frame = NSMakeRect(card.frame.size.width - 20 - 200, modY + 1, 200, 16);
            [card addSubview:status];

            modY += 26;
        }
    }

    /* config */
    card = [self addCardToView:content y:&y height:110];

    NSTextField *configTitle = FoomiSectionLabel(@"Config");
    configTitle.frame = NSMakeRect(20, 14, 300, 14);
    [card addSubview:configTitle];

    NSButton *importButton = FoomiButton(@"Import Config…", self, @selector(importConfig:));
    importButton.frame = NSMakeRect(20, 42, 140, 30);
    [card addSubview:importButton];

    NSButton *exportButton = FoomiButton(@"Export Config…", self, @selector(exportConfig:));
    exportButton.frame = NSMakeRect(172, 42, 140, 30);
    [card addSubview:exportButton];

    NSTextField *configNote = FoomiLabel(@"Stored at ~/.config/foomi/theme.conf",
                                         11, NSFontWeightRegular,
                                         [NSColor tertiaryLabelColor]);
    configNote.frame = NSMakeRect(20, 82, card.frame.size.width - 40, 16);
    [card addSubview:configNote];

    /* footer */
    NSTextField *footer = FoomiLabel(
        [NSString stringWithFormat:@"foomi %s · mods for foobar2000", FOOMI_VERSION],
        11, NSFontWeightRegular, [NSColor tertiaryLabelColor]);
    footer.alignment = NSTextAlignmentCenter;
    footer.frame = NSMakeRect(0, y + 4, content.frame.size.width, 18);
    [content addSubview:footer];

    content.frame = NSMakeRect(0, 0, content.frame.size.width, y + 36);
}

#pragma mark - state

- (void)updateUI {
    if (!_window) return;

    FoomiTheme *theme = [FoomiTheme shared];

    _styleControl.selectedSegment = theme.style;

    _opacitySlider.doubleValue = theme.opacity;
    _opacityValue.stringValue = [NSString stringWithFormat:@"%.2f", theme.opacity];

    _blurSlider.doubleValue = theme.blurRadius;
    _blurValue.stringValue = [NSString stringWithFormat:@"%.0f px", theme.blurRadius];

    _sectionSlider.doubleValue = theme.sectionTransparency;
    _sectionValue.stringValue = [NSString stringWithFormat:@"%.2f", theme.sectionTransparency];

    _bgOpacitySlider.doubleValue = theme.backgroundImageOpacity;
    _bgOpacityValue.stringValue = [NSString stringWithFormat:@"%.2f", theme.backgroundImageOpacity];

    _fontSizeSlider.doubleValue = theme.fontSize;
    _fontSizeValue.stringValue = [NSString stringWithFormat:@"%.0f pt", theme.fontSize];

    _windowColorWell.color = [theme resolvedPrimaryColor];
    _sidebarColorWell.color = theme.playlistColor
        ?: [[theme resolvedPrimaryColor] colorWithAlphaComponent:0.85];
    _textColorWell.color = theme.resolvedTextColor;

    if (theme.customFontPath) {
        _fontFileLabel.stringValue = theme.customFontPath.lastPathComponent;
        _fontFileLabel.textColor = [NSColor labelColor];
    } else {
        _fontFileLabel.stringValue = @"No custom font loaded";
        _fontFileLabel.textColor = [NSColor secondaryLabelColor];
    }

    if (theme.backgroundImagePath) {
        _bgFileLabel.stringValue = theme.backgroundImagePath.lastPathComponent;
        _bgFileLabel.textColor = [NSColor labelColor];
    } else {
        _bgFileLabel.stringValue = @"No background image set";
        _bgFileLabel.textColor = [NSColor secondaryLabelColor];
    }

    if (theme.fontName) {
        NSInteger index = [_fontDropdown indexOfItemWithTitle:theme.fontName];
        if (index != -1) [_fontDropdown selectItemAtIndex:index];
    }
}

#pragma mark - actions

- (void)styleChanged:(id)sender {
    FoomiTheme *theme = [FoomiTheme shared];
    theme.style = (ThemeStyle)_styleControl.selectedSegment;
    [theme save];
    FoomiApplyTheme();
    [self updateUI];
}

- (void)opacityChanged:(NSSlider *)sender {
    FoomiTheme *theme = [FoomiTheme shared];
    theme.opacity = sender.doubleValue;
    [theme save];
    FoomiApplyTheme();
    [self updateUI];
}

- (void)blurChanged:(NSSlider *)sender {
    FoomiTheme *theme = [FoomiTheme shared];
    theme.blurRadius = sender.doubleValue;
    [theme save];
    FoomiApplyTheme();
    [self updateUI];
}

- (void)sectionTransparencyChanged:(NSSlider *)sender {
    FoomiTheme *theme = [FoomiTheme shared];
    theme.sectionTransparency = sender.doubleValue;
    theme.useSectionTransparency = YES;
    [theme save];
    FoomiApplyTheme();
    [self updateUI];
}

- (void)backgroundOpacityChanged:(NSSlider *)sender {
    FoomiTheme *theme = [FoomiTheme shared];
    theme.backgroundImageOpacity = sender.doubleValue;
    [theme save];
    if (theme.useBackgroundImage) FoomiApplyTheme();
    [self updateUI];
}

- (void)fontSizeChanged:(NSSlider *)sender {
    FoomiTheme *theme = [FoomiTheme shared];
    theme.fontSize = sender.doubleValue;
    [theme save];
    FoomiApplyTheme();
    [self updateUI];
}

- (void)colorWellChanged:(NSColorWell *)sender {
    FoomiTheme *theme = [FoomiTheme shared];

    if (sender == _windowColorWell) {
        theme.primaryColor = sender.color;
        theme.useCustomPrimary = YES;
    } else if (sender == _sidebarColorWell) {
        theme.playlistColor = sender.color;
        theme.useCustomPlaylist = YES;
    } else if (sender == _textColorWell) {
        theme.fontColor = sender.color;
        theme.useCustomFontColor = YES;
    }

    [theme save];
    FoomiApplyTheme();
    [self updateUI];
}

- (void)resetWindowColor:(id)sender {
    FoomiTheme *theme = [FoomiTheme shared];
    theme.useCustomPrimary = NO;
    theme.primaryColor = nil;
    [theme save];
    FoomiApplyTheme();
    [self updateUI];
}

- (void)resetSidebarColor:(id)sender {
    FoomiTheme *theme = [FoomiTheme shared];
    theme.useCustomPlaylist = NO;
    theme.playlistColor = nil;
    [theme save];
    FoomiApplyTheme();
    [self updateUI];
}

- (void)resetTextColor:(id)sender {
    FoomiTheme *theme = [FoomiTheme shared];
    theme.useCustomFontColor = NO;
    theme.fontColor = nil;
    [theme save];
    FoomiApplyTheme();
    [self updateUI];
}

- (void)fontFamilyChanged:(id)sender {
    FoomiTheme *theme = [FoomiTheme shared];
    NSString *selected = _fontDropdown.selectedItem.title;
    if (!selected.length) return;

    theme.customFontPath = nil;
    theme.fontName = selected;
    [theme save];
    FoomiApplyTheme();
    [self updateUI];
}

- (void)chooseFontFile:(id)sender {
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.title = @"Choose Font File";
    panel.allowedFileTypes = @[ @"ttf", @"TTF", @"woff", @"woff2", @"otf", @"OTF" ];
    panel.allowsMultipleSelection = NO;
    panel.canChooseDirectories = NO;
    panel.canChooseFiles = YES;
    panel.prompt = @"Choose Font";

    [panel beginSheetModalForWindow:_window completionHandler:^(NSModalResponse result) {
        if (result != NSModalResponseOK || !panel.URL) return;

        FoomiTheme *theme = [FoomiTheme shared];
        theme.customFontPath = panel.URL.path;
        FoomiLoadCustomFont();
        [theme save];
        FoomiApplyTheme();
        [self updateUI];
        foomi_log(@"loaded font: %@", theme.customFontPath);
    }];
}

- (void)resetFontFile:(id)sender {
    FoomiTheme *theme = [FoomiTheme shared];
    theme.customFontPath = nil;
    theme.fontName = @"Helvetica Neue";
    [theme save];
    FoomiApplyTheme();
    [self updateUI];
    foomi_log(@"reset font to default");
}

- (void)chooseBackgroundImage:(id)sender {
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.title = @"Choose Background Image";
    panel.allowedFileTypes = @[ @"png", @"jpg", @"jpeg", @"tiff", @"bmp", @"gif", @"webp" ];
    panel.allowsMultipleSelection = NO;
    panel.canChooseDirectories = NO;
    panel.canChooseFiles = YES;
    panel.prompt = @"Choose Image";

    [panel beginSheetModalForWindow:_window completionHandler:^(NSModalResponse result) {
        if (result != NSModalResponseOK || !panel.URL) return;

        FoomiTheme *theme = [FoomiTheme shared];
        theme.backgroundImagePath = panel.URL.path;
        theme.useBackgroundImage = YES;
        [theme save];
        FoomiApplyTheme();
        [self updateUI];
        foomi_log(@"loaded background image: %@", theme.backgroundImagePath);
    }];
}

- (void)resetBackgroundImage:(id)sender {
    FoomiTheme *theme = [FoomiTheme shared];
    theme.backgroundImagePath = nil;
    theme.useBackgroundImage = NO;
    [theme save];
    FoomiApplyTheme();
    [self updateUI];
    foomi_log(@"reset background image");
}

#pragma mark - import / export

- (void)importConfig:(id)sender {
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.title = @"Import Theme Config";
    panel.allowedFileTypes = @[ @"conf", @"txt" ];
    panel.allowsMultipleSelection = NO;
    panel.canChooseDirectories = NO;
    panel.canChooseFiles = YES;
    panel.prompt = @"Import";

    [panel beginSheetModalForWindow:_window completionHandler:^(NSModalResponse result) {
        if (result != NSModalResponseOK || !panel.URL) return;

        NSString *destination = FoomiConfigFilePath(@"theme");
        NSFileManager *fm = [NSFileManager defaultManager];

        if ([fm fileExistsAtPath:destination]) {
            NSString *backup = [destination stringByAppendingString:@".backup"];
            [fm copyItemAtPath:destination toPath:backup error:nil];
            foomi_log(@"backed up existing config to: %@", backup);
        }

        [fm removeItemAtPath:destination error:nil];

        NSError *error = nil;
        [fm copyItemAtPath:panel.URL.path toPath:destination error:&error];
        if (error) {
            foomi_log(@"import failed: %@", error);
            NSAlert *alert = [[NSAlert alloc] init];
            alert.messageText = @"Import Failed";
            alert.informativeText = error.localizedDescription;
            [alert beginSheetModalForWindow:_window completionHandler:nil];
            return;
        }

        FoomiTheme *theme = [FoomiTheme shared];
        [theme load];
        FoomiApplyTheme();
        [self updateUI];

        foomi_log(@"config imported from: %@", panel.URL.path);

        NSAlert *alert = [[NSAlert alloc] init];
        alert.messageText = @"Import Successful";
        alert.informativeText = @"Applied imported config. Consider restarting foobar2000.";
        [alert beginSheetModalForWindow:_window completionHandler:nil];
    }];
}

- (void)exportConfig:(id)sender {
    NSSavePanel *panel = [NSSavePanel savePanel];
    panel.title = @"Export Theme Config";
    panel.nameFieldStringValue = @"theme.conf";
    panel.allowedFileTypes = @[ @"conf" ];

    [panel beginSheetModalForWindow:_window completionHandler:^(NSModalResponse result) {
        if (result != NSModalResponseOK || !panel.URL) return;

        FoomiTheme *theme = [FoomiTheme shared];
        [theme save];

        NSError *error = nil;
        NSFileManager *fm = [NSFileManager defaultManager];
        [fm removeItemAtPath:panel.URL.path error:nil];
        [fm copyItemAtPath:FoomiConfigFilePath(@"theme")
                    toPath:panel.URL.path
                     error:&error];

        if (error) {
            foomi_log(@"export failed: %@", error);
            NSAlert *alert = [[NSAlert alloc] init];
            alert.messageText = @"Export Failed";
            alert.informativeText = error.localizedDescription;
            [alert beginSheetModalForWindow:_window completionHandler:nil];
            return;
        }

        foomi_log(@"config exported to: %@", panel.URL.path);

        NSAlert *alert = [[NSAlert alloc] init];
        alert.messageText = @"Export Successful";
        alert.informativeText = [NSString stringWithFormat:@"Config saved to:\n%@", panel.URL.path];
        [alert beginSheetModalForWindow:_window completionHandler:nil];
    }];
}

@end

void FoomiShowSettings(void) {
    [[FoomiSettingsController shared] open:nil];
}
