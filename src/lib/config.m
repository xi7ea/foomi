/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "lib/config.h"

NSString *FoomiConfigDirectory(void) {
    NSString *folder = [NSHomeDirectory() stringByAppendingPathComponent:@".config/foomi"];
    NSFileManager *fm = [NSFileManager defaultManager];

    if (![fm fileExistsAtPath:folder]) {
        [fm createDirectoryAtPath:folder
       withIntermediateDirectories:YES
                        attributes:nil
                             error:nil];
    }

    return folder;
}

NSString *FoomiConfigFilePath(NSString *name) {
    return [FoomiConfigDirectory() stringByAppendingPathComponent:
        [NSString stringWithFormat:@"%@.conf", name]];
}

NSDictionary<NSString *, NSString *> *FoomiConfigRead(NSString *name) {
    NSString *path = FoomiConfigFilePath(name);
    NSString *content = [NSString stringWithContentsOfFile:path
                                                  encoding:NSUTF8StringEncoding
                                                     error:nil];
    if (!content) return @{};

    NSMutableDictionary<NSString *, NSString *> *values = [NSMutableDictionary dictionary];

    for (NSString *line in [content componentsSeparatedByString:@"\n"]) {
        if (line.length == 0 || [line hasPrefix:@"#"]) continue;

        NSRange separator = [line rangeOfString:@"="];
        if (separator.location == NSNotFound) continue;

        NSString *key = [line substringToIndex:separator.location];
        NSString *value = [line substringFromIndex:separator.location + 1];
        if (key.length) values[key] = value;
    }

    return values;
}

BOOL FoomiConfigWrite(NSString *name, NSDictionary<NSString *, NSString *> *values) {
    NSMutableString *content = [NSMutableString string];

    NSArray<NSString *> *keys = [[values allKeys]
        sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
    for (NSString *key in keys) {
        NSString *value = values[key];
        if (!value) continue;
        [content appendFormat:@"%@=%@\n", key, value];
    }

    return [content writeToFile:FoomiConfigFilePath(name)
                     atomically:YES
                       encoding:NSUTF8StringEncoding
                          error:nil];
}
