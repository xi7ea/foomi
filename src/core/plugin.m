/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "core/plugin.h"
#import "core/log.h"

#import <stdlib.h>

static NSMutableArray<NSDictionary<NSString *, NSString *> *> *gPluginInfo = nil;
static NSMutableArray<NSValue *> *gPluginRefs = nil;

void FoomiRegisterPlugin(const FoomiPlugin *plugin) {
    if (!plugin || !plugin->identifier) return;

    if (!gPluginInfo) {
        gPluginInfo = [NSMutableArray array];
        gPluginRefs = [NSMutableArray array];
    }

    NSString *identifier = @(plugin->identifier);
    for (NSDictionary *info in gPluginInfo) {
        if ([info[@"identifier"] isEqualToString:identifier]) {
            foomi_log(@"plugin already registered: %@", identifier);
            return;
        }
    }

    /* plugin descriptors are static, but copy anyway so callers can't surprise us */
    FoomiPlugin *copy = calloc(1, sizeof(FoomiPlugin));
    if (!copy) return;
    *copy = *plugin;

    [gPluginRefs addObject:[NSValue valueWithPointer:copy]];
    [gPluginInfo addObject:@{
        @"identifier": identifier,
        @"name": @(plugin->name ?: plugin->identifier),
        @"version": @(plugin->version ?: "0.0.0"),
    }];

    foomi_log(@"registered plugin: %s (%s)",
              plugin->name ?: plugin->identifier,
              plugin->version ?: "0.0.0");

    if (copy->load) copy->load();
}

void FoomiActivatePlugins(void) {
    for (NSValue *value in gPluginRefs) {
        FoomiPlugin *plugin = (FoomiPlugin *)value.pointerValue;
        if (!plugin) continue;
        if (plugin->activate) {
            foomi_log(@"activating plugin: %s", plugin->name ?: plugin->identifier);
            plugin->activate();
        }
    }
}

void FoomiReloadPlugins(void) {
    for (NSValue *value in gPluginRefs) {
        FoomiPlugin *plugin = (FoomiPlugin *)value.pointerValue;
        if (!plugin || !plugin->reload) continue;
        foomi_log(@"reloading plugin: %s", plugin->name ?: plugin->identifier);
        plugin->reload();
    }
}

NSArray<NSDictionary<NSString *, NSString *> *> *FoomiRegisteredPlugins(void) {
    return gPluginInfo ? [gPluginInfo copy] : @[];
}
