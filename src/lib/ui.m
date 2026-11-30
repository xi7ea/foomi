/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "lib/ui.h"
#import "plugins/theming/theme.h"

#pragma mark - private flat controls

@interface FoomiFlatButton : NSButton
@property (nonatomic, assign) CGFloat cornerRadius;
@end

@implementation FoomiFlatButton {
    BOOL _hovered;
    BOOL _pressed;
}

- (BOOL)isFlipped { return YES; }

- (void)updateTrackingAreas {
    [super updateTrackingAreas];
    for (NSTrackingArea *area in self.trackingAreas) {
        [self removeTrackingArea:area];
    }
    NSTrackingAreaOptions opts = NSTrackingMouseEnteredAndExited |
                                 NSTrackingActiveInKeyWindow |
                                 NSTrackingInVisibleRect;
    NSTrackingArea *area = [[NSTrackingArea alloc] initWithRect:NSZeroRect
                                                        options:opts
                                                          owner:self
                                                       userInfo:nil];
    [self addTrackingArea:area];
}

- (void)mouseEntered:(NSEvent *)event {
    _hovered = YES;
    [self setNeedsDisplay:YES];
}

- (void)mouseExited:(NSEvent *)event {
    _hovered = NO;
    [self setNeedsDisplay:YES];
}

- (void)mouseDown:(NSEvent *)event {
    _pressed = YES;
    [self setNeedsDisplay:YES];
    [super mouseDown:event];
    _pressed = NO;
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect {
    NSColor *fill;
    if (_pressed) {
        fill = [NSColor colorWithWhite:1.0 alpha:0.22];
    } else if (_hovered) {
        fill = [NSColor colorWithWhite:1.0 alpha:0.14];
    } else {
        fill = [NSColor colorWithWhite:1.0 alpha:0.08];
    }

    NSBezierPath *path = [NSBezierPath bezierPathWithRoundedRect:self.bounds
                                                         xRadius:self.cornerRadius
                                                         yRadius:self.cornerRadius];
    [fill setFill];
    [path fill];

    NSDictionary *attrs = @{
        NSFontAttributeName: [NSFont systemFontOfSize:13 weight:NSFontWeightMedium],
        NSForegroundColorAttributeName: [NSColor labelColor],
    };
    NSSize textSize = [self.title sizeWithAttributes:attrs];
    NSPoint origin = NSMakePoint((self.bounds.size.width - textSize.width) / 2.0,
                                 (self.bounds.size.height - textSize.height) / 2.0);
    [self.title drawAtPoint:origin withAttributes:attrs];
}

@end

@interface FoomiFlatSlider : NSSlider
@property (nonatomic, assign) CGFloat trackHeight;
@property (nonatomic, assign) CGFloat fillInset;
@property (nonatomic, assign) CGFloat knobSize;
@end

@implementation FoomiFlatSlider

- (BOOL)isFlipped { return YES; }

- (void)setValueFromPoint:(NSPoint)p {
    CGFloat knob = self.knobSize;
    CGFloat trackW = self.bounds.size.width;
    CGFloat usable = MAX(trackW - knob, 1.0);
    CGFloat x = p.x - knob / 2.0;
    if (x < 0) x = 0;
    if (x > usable) x = usable;
    double t = (double)(x / usable);
    self.doubleValue = self.minValue + t * (self.maxValue - self.minValue);
    [self sendAction:self.action to:self.target];
    [self setNeedsDisplay:YES];
}

- (void)mouseDown:(NSEvent *)event {
    NSPoint p = [self convertPoint:event.locationInWindow fromView:nil];
    [self setValueFromPoint:p];
    while (YES) {
        NSEvent *next = [self.window nextEventMatchingMask:
            NSEventMaskLeftMouseDragged | NSEventMaskLeftMouseUp];
        NSPoint q = [self convertPoint:next.locationInWindow fromView:nil];
        if (next.type == NSEventTypeLeftMouseUp) {
            [self setValueFromPoint:q];
            break;
        }
        [self setValueFromPoint:q];
    }
}

- (void)drawRect:(NSRect)dirtyRect {
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    CGFloat trackH = self.trackHeight;
    CGFloat fillIn = self.fillInset;
    CGFloat knob = self.knobSize;

    CGFloat trackY = (h - trackH) / 2.0;

    NSRect trackRect = NSMakeRect(0, trackY, w, trackH);
    [[NSColor colorWithWhite:1.0 alpha:0.10] setFill];
    NSRectFill(trackRect);

    double range = self.maxValue - self.minValue;
    double t = range > 0 ? (self.doubleValue - self.minValue) / range : 0;
    CGFloat usable = MAX(w - knob, 1.0);
    CGFloat knobX = t * usable;

    NSRect fillRect = NSMakeRect(0, trackY + fillIn, knobX + knob / 2.0,
                                 trackH - fillIn * 2.0);
    NSColor *primary = [FoomiTheme shared].resolvedPrimaryColor
        ?: [NSColor colorWithCalibratedRed:0.12 green:0.12 blue:0.12 alpha:1.0];
    [primary setFill];
    NSRectFill(fillRect);

    CGFloat knobY = (h - knob) / 2.0;
    NSRect knobRect = NSMakeRect(knobX, knobY, knob, knob);
    [[NSColor whiteColor] setFill];
    NSRectFill(knobRect);
}

@end

@interface FoomiSwitch () {
    BOOL _hovered;
}
@end

@implementation FoomiSwitch

- (BOOL)isFlipped { return YES; }

- (BOOL)acceptsFirstResponder { return NO; }

- (void)updateTrackingAreas {
    [super updateTrackingAreas];
    for (NSTrackingArea *area in self.trackingAreas) {
        [self removeTrackingArea:area];
    }
    NSTrackingAreaOptions opts = NSTrackingMouseEnteredAndExited |
                                 NSTrackingActiveInKeyWindow |
                                 NSTrackingInVisibleRect;
    [self addTrackingArea:[[NSTrackingArea alloc] initWithRect:NSZeroRect
                                                       options:opts
                                                         owner:self
                                                      userInfo:nil]];
}

- (void)mouseEntered:(NSEvent *)event {
    _hovered = YES;
    [self setNeedsDisplay:YES];
}

- (void)mouseExited:(NSEvent *)event {
    _hovered = NO;
    [self setNeedsDisplay:YES];
}

- (void)mouseDown:(NSEvent *)event {
    self.on = !self.isOn;
    [self setNeedsDisplay:YES];
    [NSApp sendAction:self.action to:self.target from:self];
}

- (BOOL)isAccessibilityElement { return YES; }
- (NSString *)accessibilityRole { return NSAccessibilityCheckBoxRole; }
- (NSString *)accessibilityLabel { return self.toolTip ?: @"Toggle"; }
- (id)accessibilityValue { return @(self.isOn ? 1 : 0); }

- (BOOL)accessibilityPerformPress {
    self.on = !self.isOn;
    [self setNeedsDisplay:YES];
    [NSApp sendAction:self.action to:self.target from:self];
    return YES;
}

- (void)drawRect:(NSRect)dirtyRect {
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    CGFloat pillH = MIN(h, 24.0);
    NSRect pill = NSMakeRect(0, (h - pillH) / 2.0, w, pillH);

    NSBezierPath *path = [NSBezierPath bezierPathWithRoundedRect:pill
                                                         xRadius:pillH / 2.0
                                                         yRadius:pillH / 2.0];

    NSColor *offFill = [NSColor colorWithWhite:1.0 alpha:_hovered ? 0.20 : 0.14];
    NSColor *onFill = [NSColor controlAccentColor];
    [(self.isOn ? onFill : offFill) setFill];
    [path fill];

    CGFloat knob = pillH - 4.0;
    CGFloat x = self.isOn ? NSMaxX(pill) - knob - 2.0 : NSMinX(pill) + 2.0;
    NSRect knobRect = NSMakeRect(x, pill.origin.y + 2.0, knob, knob);
    [[NSColor whiteColor] setFill];
    [[NSBezierPath bezierPathWithOvalInRect:knobRect] fill];
}

@end

#pragma mark - views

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

#pragma mark - labels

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
        [[NSAttributedString alloc] initWithString:(text ?: @"")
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

#pragma mark - constructors

NSButton *FoomiButton(NSString *title, id target, SEL action) {
    FoomiFlatButton *button = [[FoomiFlatButton alloc] initWithFrame:NSZeroRect];
    button.title = title ?: @"";
    button.target = target;
    button.action = action;
    button.bordered = NO;
    button.cornerRadius = 7.0;
    return button;
}

NSSlider *FoomiSliderWithValue(double value, double min, double max,
                               id target, SEL action) {
    FoomiFlatSlider *slider = [[FoomiFlatSlider alloc] initWithFrame:NSZeroRect];
    slider.minValue = min;
    slider.maxValue = max;
    slider.doubleValue = value;
    slider.target = target;
    slider.action = action;
    slider.continuous = YES;
    slider.trackHeight = 16.0;
    slider.fillInset = 2.0;
    slider.knobSize = 24.0;
    return slider;
}

FoomiSwitch *FoomiSwitchWithValue(BOOL on, id target, SEL action) {
    FoomiSwitch *toggle = [[FoomiSwitch alloc] initWithFrame:NSZeroRect];
    toggle.on = on;
    toggle.target = target;
    toggle.action = action;
    return toggle;
}

NSBox *FoomiSeparator(void) {
    NSBox *box = [[NSBox alloc] initWithFrame:NSZeroRect];
    box.boxType = NSBoxSeparator;
    return box;
}

void FoomiStyleSlider(NSSlider *slider) {
    if ([slider isKindOfClass:[FoomiFlatSlider class]]) {
        FoomiFlatSlider *flat = (FoomiFlatSlider *)slider;
        flat.trackHeight = 8.0;
        flat.fillInset = 2.0;
        flat.knobSize = 12.0;
    }
}