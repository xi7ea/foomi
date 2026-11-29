#import "core/logo.h"
#import <AppKit/AppKit.h>

NSImage *FoomiLogoImage(void) {
    static NSImage *image = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSData *data = [NSData dataWithBytes:foomi_logo_png
                                      length:foomi_logo_png_len];
        if (data.length > 0) {
            image = [[NSImage alloc] initWithData:data];
        }
    });
    return image;
}