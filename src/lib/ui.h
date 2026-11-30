/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_ui_h
#define foomi_ui_h

#import <AppKit/AppKit.h>

/* top-left origin container, which makes manual stacking far less painful */
@interface FoomiFlippedView : NSView
@end

/* rounded, subtle card used to group controls */
@interface FoomiCardView : FoomiFlippedView
@end

/* compact on/off switch that matches the rest of the custom controls */
@interface FoomiSwitch : NSControl
@property (nonatomic, assign, getter=isOn) BOOL on;
@end

FoomiSwitch *FoomiSwitchWithValue(BOOL on, id target, SEL action);

NSVisualEffectView *FoomiBackgroundView(NSRect frame);

NSTextField *FoomiLabel(NSString *text, CGFloat size, NSFontWeight weight, NSColor *color);
NSTextField *FoomiSectionLabel(NSString *text);
NSTextField *FoomiValueLabel(void);

NSButton *FoomiButton(NSString *title, id target, SEL action);
NSSlider *FoomiSliderWithValue(double value, double min, double max,
                               id target, SEL action);
NSBox *FoomiSeparator(void);
void FoomiStyleSlider(NSSlider *slider);

#endif /* foomi_ui_h */
