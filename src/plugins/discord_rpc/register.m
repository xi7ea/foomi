/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "core/api/now_playing.h"
#import "core/log.h"
#import "core/plugin.h"
#import "plugins/discord_rpc/discord_rpc_client.h"

#import <AppKit/AppKit.h>

static NSString *const kDiscordClientID = @"1576715006299472003";

static NSTimer *gTimer = nil;

static void DiscordLoad(void) {
    /* nothing to do at load time */
}

static void DiscordActivate(void) {
    FoomiDiscordRPCStart(kDiscordClientID);

    if (gTimer) [gTimer invalidate];
    gTimer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                             repeats:YES
                                               block:^(NSTimer *t) {
        FoomiNowPlaying np;
        if (FoomiGetNowPlaying(&np)) {
            FoomiDiscordRPCUpdate(&np);
            FoomiFreeNowPlaying(&np);
        }
    }];
}

static void DiscordReload(void) {
    FoomiDiscordRPCStop();
    DiscordActivate();
}

static const FoomiPlugin kDiscordPlugin = {
    .identifier = "com.foomi.discord_rpc",
    .name       = "Discord RPC",
    .version    = "0.1.0",
    .load       = DiscordLoad,
    .activate   = DiscordActivate,
    .reload     = DiscordReload,
};

void FoomiDiscordRegister(void) {
    FoomiRegisterPlugin(&kDiscordPlugin);
}