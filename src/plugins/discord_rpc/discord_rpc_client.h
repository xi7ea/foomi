/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_discord_rpc_client_h
#define foomi_discord_rpc_client_h

#import <Foundation/Foundation.h>
#import "core/api/now_playing.h"

/*
 * Discord Rich Presence client.
 *
 * start:  connect to Discord, handshake. Call once at plugin activate.
 * stop:   close the socket, tear down state.
 * update: push the given now-playing state to Discord. No-op if not
 *         connected, or if the state matches what was last sent.
 */
void FoomiDiscordRPCStart(NSString *clientID);
void FoomiDiscordRPCStop(void);
void FoomiDiscordRPCUpdate(const FoomiNowPlaying *np);

#endif /* foomi_discord_rpc_client_h */