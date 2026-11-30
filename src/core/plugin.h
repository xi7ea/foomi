/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_plugin_h
#define foomi_plugin_h

#import <Foundation/Foundation.h>

/*
 * A built-in mod/plugin.
 *
 * load     - called while foomi boots. Register menu items here.
 * activate - called once foobar2000's UI is ready. Install hooks and apply
 *            whatever the plugin does here. May be NULL.
 * reload   - re-apply whatever this plugin does. May be NULL.
 */
typedef struct {
    const char *identifier;
    const char *name;
    const char *version;
    void (*load)(void);
    void (*activate)(void);
    void (*reload)(void);
} FoomiPlugin;

void FoomiRegisterPlugin(const FoomiPlugin *plugin);
void FoomiActivatePlugins(void);
void FoomiReloadPlugins(void);

/* metadata for the currently registered plugins. Each dictionary contains
 * identifier, name, version and enabled (as "1" or "0"). */
NSArray<NSDictionary<NSString *, NSString *> *> *FoomiRegisteredPlugins(void);

/* persisted in ~/.config/foomi/plugins.conf; disabled plugins never load. */
BOOL FoomiPluginIsEnabled(NSString *identifier);
BOOL FoomiSetPluginEnabled(NSString *identifier, BOOL enabled);

#endif /* foomi_plugin_h */
