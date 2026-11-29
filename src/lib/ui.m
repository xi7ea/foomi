/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "lib/ui.h"

@implementation FoomiFlippedView

- (BOOL)isFlipped {
    return YES;
}

@end

@implementation FoomiCardView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        self.wantsLayer = YES;
        self.layer.cornerRadius = 14.0;
        self.layer.backgroundColor = [NSColor colorWithWhite:1.0 alpha:0.045].CGColor;
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = [NSColor colorWithWhite:1.0 alpha:0.08].CGColor;
    }
    return self;
}

@end

NSVisualEffectView *FoomiBackgroundView(NSRect frame) {
    NSVisualEffectView *view = [[NSVisualEffectView alloc] initWithFrame:frame];
    view.material = NSVisualEffectMaterialUnderWindowBackground;
    view.blendingMode = NSVisualEffectBlendingModeBehindWindow;
    view.state = NSVisualEffectStateActive;
    view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    return view;
}

NSTextField *FoomiLabel(NSString *text, CGFloat size, NSFontWeight weight, NSColor *color) {
    NSTextField *label = [NSTextField labelWithString:text ?: @""];
    label.font = [NSFont systemFontOfSize:size weight:weight];
    label.textColor = color ?: [NSColor labelColor];
    label.lineBreakMode = NSLineBreakByTruncatingMiddle;
    return label;
}

NSTextField *FoomiSectionLabel(NSString *text) {
    NSDictionary *attributes = @{
        NSFontAttributeName: [NSFont systemFontOfSize:10.5 weight:NSFontWeightSemibold],
        NSForegroundColorAttributeName: [NSColor secondaryLabelColor],
        NSKernAttributeName: @1.2,
    };

    NSTextField *label = [NSTextField labelWithString:@""];
    label.attributedStringValue =
        [[NSAttributedString alloc] initWithString:(text ?: @"").uppercaseString
                                        attributes:attributes];
    return label;
}

NSTextField *FoomiValueLabel(void) {
    NSTextField *label = [NSTextField labelWithString:@""];
    label.font = [NSFont monospacedDigitSystemFontOfSize:11 weight:NSFontWeightMedium];
    label.textColor = [NSColor secondaryLabelColor];
    label.alignment = NSTextAlignmentRight;
    return label;
}

NSButton *FoomiButton(NSString *title, id target, SEL action) {
    NSButton *button = [NSButton buttonWithTitle:title target:target action:action];
    button.bezelStyle = NSBezelStyleRounded;
    button.controlSize = NSControlSizeRegular;
    return button;
}

NSBox *FoomiSeparator(void) {
    NSBox *box = [[NSBox alloc] initWithFrame:NSZeroRect];
    box.boxType = NSBoxSeparator;
    return box;
}

void FoomiStyleSlider(NSSlider *slider) {
    slider.controlSize = NSControlSizeSmall;
    slider.trackFillColor = [NSColor controlAccentColor];
}
