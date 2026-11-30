/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "plugins/discord_rpc/discord_rpc_client.h"
#import "plugins/discord_rpc/discord_rpc_peer.h"
#import "core/log.h"

#import <Foundation/Foundation.h>
#import <sys/socket.h>
#import <sys/un.h>
#import <unistd.h>
#import <errno.h>
#import <string.h>

/* Discord IPC opcodes */
#define OP_HANDSHAKE 0
#define OP_FRAME     1
#define OP_CLOSE     2
#define OP_PING      3
#define OP_PONG      4

typedef struct {
    int  fd;
    BOOL connected;
    NSString *lastActivityJSON;
} DiscordState;

static DiscordState gState = { -1, NO, nil };

static NSString *DiscordSocketPathForIndex(int idx) {
    const char *tmp = getenv("TMPDIR");
    NSString *dir = nil;
    if (tmp && strlen(tmp) > 0) {
        dir = [NSString stringWithUTF8String:tmp];
        if (![dir hasSuffix:@"/"]) dir = [dir stringByAppendingString:@"/"];
    } else {
        dir = @"/tmp/";
    }
    return [NSString stringWithFormat:@"%@discord-ipc-%d", dir, idx];
}

static int DiscordConnectToPath(NSString *path) {
    int fd = socket(AF_UNIX, SOCK_STREAM, 0);
    if (fd < 0) return -1;

    struct sockaddr_un addr;
    memset(&addr, 0, sizeof(addr));
    addr.sun_family = AF_UNIX;
    strlcpy(addr.sun_path, path.fileSystemRepresentation, sizeof(addr.sun_path));

    if (connect(fd, (struct sockaddr *)&addr, sizeof(addr)) != 0) {
        close(fd);
        return -1;
    }

    if (!FoomiPeerIsDiscord(fd)) {
        close(fd);
        return -1;
    }
    return fd;
}

static BOOL DiscordWriteAll(int fd, const void *buf, size_t len) {
    const uint8_t *p = buf;
    size_t remaining = len;
    while (remaining > 0) {
        ssize_t n = write(fd, p, remaining);
        if (n <= 0) return NO;
        p += n;
        remaining -= (size_t)n;
    }
    return YES;
}

static BOOL DiscordSendFrame(int fd, int opcode, NSString *json) {
    NSData *jsonData = [json dataUsingEncoding:NSUTF8StringEncoding];
    uint32_t length = (uint32_t)jsonData.length;

    uint8_t header[8];
    uint32_t op = (uint32_t)opcode;
    memcpy(header + 0, &op, 4);      /* little-endian on all supported platforms */
    memcpy(header + 4, &length, 4);

    if (!DiscordWriteAll(fd, header, sizeof(header))) return NO;
    if (!DiscordWriteAll(fd, jsonData.bytes, jsonData.length)) return NO;
    return YES;
}

static BOOL DiscordReadFrame(int fd, int *opcode, NSData **payload) {
    uint8_t header[8];
    ssize_t n = read(fd, header, sizeof(header));
    if (n <= 0) return NO;
    if (n < 8) {
        /* partial header—try once more */
        ssize_t n2 = read(fd, header + n, sizeof(header) - n);
        if (n2 <= 0) return NO;
        n += n2;
        if (n < 8) return NO;
    }

    uint32_t op, len;
    memcpy(&op, header + 0, 4);
    memcpy(&len, header + 4, 4);

    if (len > 65536) return NO;  /* sanity */
    NSMutableData *buf = [NSMutableData dataWithLength:len];
    size_t got = 0;
    while (got < len) {
        ssize_t r = read(fd, buf.mutableBytes + got, len - got);
        if (r <= 0) return NO;
        got += (size_t)r;
    }

    *opcode = (int)op;
    *payload = buf;
    return YES;
}

void FoomiDiscordRPCStart(NSString *clientID) {
    if (gState.connected) return;
    if (!clientID.length) {
        foomi_log(@"discord rpc: no client id");
        return;
    }

    int fd = -1;
    NSString *usedPath = nil;
    for (int i = 0; i < 10; i++) {
        NSString *path = DiscordSocketPathForIndex(i);
        fd = DiscordConnectToPath(path);
        if (fd >= 0) { usedPath = path; break; }
    }
    if (fd < 0) {
        foomi_log(@"discord rpc: no usable socket");
        return;
    }

    NSString *handshake = [NSString stringWithFormat:
        @"{\"v\":1,\"client_id\":\"%@\"}", clientID];
    if (!DiscordSendFrame(fd, OP_HANDSHAKE, handshake)) {
        foomi_log(@"discord rpc: handshake send failed");
        close(fd);
        return;
    }

    int op = -1;
    NSData *payload = nil;
    if (!DiscordReadFrame(fd, &op, &payload)) {
        foomi_log(@"discord rpc: handshake read failed");
        close(fd);
        return;
    }
    if (op == OP_CLOSE) {
        foomi_log(@"discord rpc: handshake rejected (close frame)");
        close(fd);
        return;
    }

    gState.fd = fd;
    gState.connected = YES;
    gState.lastActivityJSON = nil;
    foomi_log(@"discord rpc: connected on %@", usedPath);
}

void FoomiDiscordRPCStop(void) {
    if (gState.fd >= 0) {
        @try {
            DiscordSendFrame(gState.fd, OP_CLOSE, @"{}");
        } @catch (id e) {}
        close(gState.fd);
    }
    gState.fd = -1;
    gState.connected = NO;
    gState.lastActivityJSON = nil;
    foomi_log(@"discord rpc: stopped");
}

void FoomiDiscordRPCUpdate(const FoomiNowPlaying *np) {
    if (!gState.connected) return;

    NSMutableDictionary *activity = [NSMutableDictionary dictionary];
    activity[@"type"] = @2;  /* listening */
    
    NSMutableDictionary *assets = [NSMutableDictionary dictionary];

    NSString *title  = np->title  ? [NSString stringWithUTF8String:np->title]  : @"";
    NSString *artist = np->artist ? [NSString stringWithUTF8String:np->artist] : @"";

    if (title.length) {
        activity[@"details"] = title;
    }
    if (artist.length) {
        activity[@"state"] = artist;
    }
    if (np->playing && np->duration > 0 && np->position > 0) {
        /* Discord shows a countdown/up timer when both timestamps are set */
        double now = [[NSDate date] timeIntervalSince1970];
        double startSec = now - np->position;
        double endSec   = startSec + np->duration;
        activity[@"timestamps"] = @{
            @"start": @((long long)(startSec * 1000)),
            @"end":   @((long long)(endSec   * 1000)),
        };
    }

    assets[@"large_image"] = @"foomi_logo";  /* see Discord developer portal */
    assets[@"large_text"]  = @"foomi";
    activity[@"assets"] = assets;

    NSDictionary *frame = @{
        @"cmd": @"SET_ACTIVITY",
        @"args": @{
            @"pid": @(getpid()),
            @"activity": activity,
        },
        @"nonce": [[NSUUID UUID] UUIDString],
    };

    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:frame options:0 error:nil];
    if (!jsonData) return;
    NSString *json = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];

    if (gState.lastActivityJSON && [gState.lastActivityJSON isEqualToString:json]) {
        return;  /* nothing changed */
    }

    if (!DiscordSendFrame(gState.fd, OP_FRAME, json)) {
        foomi_log(@"discord rpc: send failed, disconnecting");
        FoomiDiscordRPCStop();
        return;
    }

    gState.lastActivityJSON = json;
}