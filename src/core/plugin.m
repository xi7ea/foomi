/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "core/plugin.h"
#import "core/log.h"
#import "lib/config.h"

#import <stdlib.h>

static NSMutableArray<NSMutableDictionary<NSString *, NSString *> *> *gPluginInfo = nil;
static NSMutableArray<NSValue *> *gPluginRefs = nil;
static NSMutableSet<NSString *> *gDisabledPlugins = nil;

static void FoomiLoadDisabledPlugins(void) {
    if (gDisabledPlugins) return;

    gDisabledPlugins = [NSMutableSet set];
    NSDictionary<NSString *, NSString *> *conf = FoomiConfigRead(@"plugins");
    for (NSString *identifier in conf) {
        if (![conf[identifier] boolValue]) {
            [gDisabledPlugins addObject:identifier];
        }
    }
}

static void FoomiSaveDisabledPlugins(void) {
    NSMutableDictionary<NSString *, NSString *> *conf = [NSMutableDictionary dictionary];
    for (NSDictionary<NSString *, NSString *> *info in gPluginInfo) {
        NSString *identifier = info[@"identifier"];
        conf[identifier] = [gDisabledPlugins containsObject:identifier] ? @"0" : @"1";
    }
    FoomiConfigWrite(@"plugins", conf);
}

BOOL FoomiPluginIsEnabled(NSString *identifier) {
    if (!identifier.length) return NO;
    FoomiLoadDisabledPlugins();
    return ![gDisabledPlugins containsObject:identifier];
}

BOOL FoomiSetPluginEnabled(NSString *identifier, BOOL enabled) {
    if (!identifier.length) return NO;
    FoomiLoadDisabledPlugins();

    if (enabled) {
        [gDisabledPlugins removeObject:identifier];
    } else {
        [gDisabledPlugins addObject:identifier];
    }

    for (NSMutableDictionary<NSString *, NSString *> *info in gPluginInfo) {
        if ([info[@"identifier"] isEqualToString:identifier]) {
            info[@"enabled"] = enabled ? @"1" : @"0";
        }
    }

    FoomiSaveDisabledPlugins();
    foomi_log(@"plugin %@: %@", enabled ? @"enabled" : @"disabled", identifier);
    return YES;
}

void FoomiRegisterPlugin(const FoomiPlugin *plugin) {
    if (!plugin || !plugin->identifier) return;

    if (!gPluginInfo) {
        gPluginInfo = [NSMutableArray array];
        gPluginRefs = [NSMutableArray array];
    }
    FoomiLoadDisabledPlugins();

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

    BOOL enabled = FoomiPluginIsEnabled(identifier);

    [gPluginRefs addObject:[NSValue valueWithPointer:copy]];
    [gPluginInfo addObject:[@{
        @"identifier": identifier,
        @"name": @(plugin->name ?: plugin->identifier),
        @"version": @(plugin->version ?: "0.0.0"),
        @"enabled": enabled ? @"1" : @"0",
    } mutableCopy]];

    foomi_log(@"registered plugin: %s (%s)%s",
              plugin->name ?: plugin->identifier,
              plugin->version ?: "0.0.0",
              enabled ? "" : " [disabled]");

    if (enabled && copy->load) copy->load();
}

void FoomiActivatePlugins(void) {
    for (NSValue *value in gPluginRefs) {
        FoomiPlugin *plugin = (FoomiPlugin *)value.pointerValue;
        if (!plugin) continue;
        if (!FoomiPluginIsEnabled(@(plugin->identifier))) continue;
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
        if (!FoomiPluginIsEnabled(@(plugin->identifier))) continue;
        foomi_log(@"reloading plugin: %s", plugin->name ?: plugin->identifier);
        plugin->reload();
    }
}

NSArray<NSDictionary<NSString *, NSString *> *> *FoomiRegisteredPlugins(void) {
    if (!gPluginInfo) return @[];

    NSMutableArray<NSDictionary<NSString *, NSString *> *> *plugins = [NSMutableArray array];
    for (NSDictionary *info in gPluginInfo) {
        [plugins addObject:[info copy]];
    }
    return plugins;
}
