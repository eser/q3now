// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Private Metal probe. Use the link's drawable, never its predicted time
// as evidence of a presentation. The thread owns the link and run loop.
#import <QuartzCore/CAMetalDisplayLink.h>

API_AVAILABLE(macos(14.0))
@interface WiredProbeLink : NSObject <CAMetalDisplayLinkDelegate> {
    CAMetalLayer *surface;
    NSCondition *gate;
    id<CAMetalDrawable> ready;
    BOOL waiting, stopped, finished;
    unsigned updates, taken;
}
- (instancetype)initWithSurface:(CAMetalLayer *)layer;
- (id<CAMetalDrawable>)take;
- (void)shutdown;
@end

@implementation WiredProbeLink
- (instancetype)initWithSurface:(CAMetalLayer *)layer {
    if ((self = [super init])) {
        surface = [layer retain];
        gate = [NSCondition new];
        [NSThread detachNewThreadSelector:@selector(run:) toTarget:self withObject:nil];
    }
    return self;
}
- (void)run:(id)unused {
    (void)unused;
    @autoreleasepool {
        NSThread.currentThread.qualityOfService = NSQualityOfServiceUserInteractive;
        CAMetalDisplayLink *link = [[CAMetalDisplayLink alloc] initWithMetalLayer:surface];
        link.delegate = self;
        link.preferredFrameLatency = 1;
        link.preferredFrameRateRange = CAFrameRateRangeMake(60, 120, 120);
        [link addToRunLoop:NSRunLoop.currentRunLoop forMode:NSDefaultRunLoopMode];
        for (;;) {
            [gate lock];
            BOOL done = stopped;
            [gate unlock];
            if (done) break;
            @autoreleasepool {
                [NSRunLoop.currentRunLoop runMode:NSDefaultRunLoopMode
                    beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.02]];
            }
        }
        [link invalidate];
        [link release];
        [gate lock];
        finished = YES;
        [gate broadcast];
        [gate unlock];
    }
}
- (void)metalDisplayLink:(CAMetalDisplayLink *)link needsUpdate:(CAMetalDisplayLinkUpdate *)update {
    (void)link;
    [gate lock];
    ++updates;
    if (waiting && !ready && !stopped) {
        ready = [update.drawable retain];
        [gate signal];
    }
    [gate unlock];
}
- (id<CAMetalDrawable>)take {
    [gate lock];
    NSDate *limit = [NSDate dateWithTimeIntervalSinceNow:1];
    waiting = YES;
    while (!ready && !stopped && [gate waitUntilDate:limit]) {}
    waiting = NO;
    id<CAMetalDrawable> value = ready;
    ready = nil;
    if (value) ++taken;
    [gate unlock];
    return value;
}
- (void)shutdown {
    [gate lock];
    stopped = YES;
    [gate broadcast];
    while (!finished) [gate wait];
    fprintf(stderr,"TASK280 displayLink updates=%u taken=%u\n",updates,taken);
    [gate unlock];
}
- (void)dealloc {
    [ready release];
    [surface release];
    [gate release];
    [super dealloc];
}
@end
