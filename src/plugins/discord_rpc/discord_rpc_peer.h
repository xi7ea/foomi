/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#ifndef foomi_discord_rpc_peer_h
#define foomi_discord_rpc_peer_h

/*
 * Returns YES if the process on the other end of `sockfd` is a genuine
 * Discord client (same user, binary at a known Discord bundle path).
 *
 * `sockfd` must be a connected AF_UNIX SOCK_STREAM socket.
 *
 * Platform-specific. Only implemented on macOS today; Linux and Windows
 * fall back to permissive YES with a build warning.
 */
int FoomiPeerIsDiscord(int sockfd);

#endif /* foomi_discord_rpc_peer_h */