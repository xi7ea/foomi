/*
 * foomi, a modification for foobar2000 aiming for customization and control
 * Copyright (c) 2026 xitea <xitea@duck.com>
 * SPDX-License-Identifier: GPL-3.0-only
 */

#import "plugins/discord_rpc/discord_rpc_peer.h"
#import "core/log.h"

#import <Foundation/Foundation.h>
#import <sys/types.h>
#import <sys/un.h>
#import <unistd.h>

#if defined(__APPLE__)
#import <libproc.h>
#import <sys/socket.h>

static int FoomiPeerPID(int sockfd) {
    pid_t pid = 0;
    socklen_t len = sizeof(pid);
    if (getsockopt(sockfd, SOL_LOCAL, LOCAL_PEERPID, &pid, &len) != 0) {
        return -1;
    }
    return (int)pid;
}

static NSString *FoomiPeerExecutable(int sockfd) {
    int pid = FoomiPeerPID(sockfd);
    if (pid <= 0) return nil;

    /* same-user check */
    uid_t peer_uid = 0;
    gid_t peer_gid = 0;
    if (getpeereid(sockfd, &peer_uid, &peer_gid) == 0) {
        if (peer_uid != getuid()) {
            foomi_log(@"discord peer: uid mismatch (%d != %d)", peer_uid, getuid());
            return nil;
        }
    }

    char buf[PROC_PIDPATHINFO_MAXSIZE];
    int n = proc_pidpath((pid_t)pid, buf, sizeof(buf));
    if (n <= 0) return nil;
    return [NSString stringWithUTF8String:buf];
}

int FoomiPeerIsDiscord(int sockfd) {
    NSString *path = FoomiPeerExecutable(sockfd);
    if (!path.length) return 0;

    BOOL ok = [path containsString:@"/Discord.app/"]
           || [path containsString:@"/Discord Canary.app/"]
           || [path containsString:@"/Discord PTB.app/"]
           || [path containsString:@"/Vesktop.app/"]
           || [path containsString:@"/discord"]
           || [path containsString:@"/vesktop"];

    if (!ok) {
        foomi_log(@"discord peer rejected: %@", path);
    }
    return ok ? 1 : 0;
}

#elif defined(__linux__)

int FoomiPeerIsDiscord(int sockfd) {
    (void)sockfd;
    #warning "FoomiPeerIsDiscord: Linux not implemented, accepting any peer"
    return 1;
}

#elif defined(_WIN32)

int FoomiPeerIsDiscord(int sockfd) {
    (void)sockfd;
    #warning "FoomiPeerIsDiscord: Windows not implemented, accepting any peer"
    return 1;
}

#else

int FoomiPeerIsDiscord(int sockfd) {
    (void)sockfd;
    return 1;
}

#endif