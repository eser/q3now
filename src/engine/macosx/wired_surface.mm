// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#import <Cocoa/Cocoa.h>

#import <GameController/GameController.h>
#import <Metal/Metal.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#include <SDL3/SDL_video.h>
#include <SDL3/SDL_events.h>
#include <SDL3/SDL_timer.h>
#include <atomic>
#include "../client/wired/cl_picture.h"

extern "C" SDL_Window *SDL_window;

extern "C" void *wired_frame_pool_begin() {
    return [[NSAutoreleasePool alloc] init];
}

extern "C" void wired_frame_pool_end(void *pool) {
    [(NSAutoreleasePool *)pool drain];
}

// The device callbacks share no AppKit state. A queued block may outlive
// its view, so invalidate its worker reference before the app can retire.
@interface WiredDeviceInput : NSObject {
@public
    void *worker;
    dispatch_queue_t events;
    GCKeyboard *keyboard;
    GCMouse *mouse;
    dispatch_queue_t priorKeys, priorMouse;
    BOOL active, trace, taps, pressureClicks, singleContact;
    double earlyPress;
    id clickMonitor, contact;
    NSView *touchView;
    NSTouchTypeMask priorTouches;
    NSPoint startPoint;
    double began, lastDown, downStamp, pressureStamp, pressureStart;
}
- (void)send:(int)action dx:(float)dx dy:(float)dy;
- (void)observeTouch:(NSEvent *)event;
- (void)disconnect;
- (void)refresh:(NSNotification *)note;
@end

@implementation WiredDeviceInput
- (instancetype)init {
    if ((self = [super init])) {
        events = dispatch_queue_create("wired.surface.input", DISPATCH_QUEUE_SERIAL);
    }
    return self;
}
- (void)send:(int)action dx:(float)dx dy:(float)dy {
    @synchronized (self) {
        double at = action ? CACurrentMediaTime() : 0;
        if (trace && action == WIRED_POINTER_PRESS)
            fprintf(stderr, "Surface GC %.9f\n", at);
        if (action == WIRED_POINTER_PRESS) {
            if (earlyPress && at >= earlyPress && at-earlyPress < .075) {
                earlyPress = 0;
                return;
            }
            lastDown = at;
        }
        if (worker) wired_canvas_input(worker, action, dx, dy, at, WIRED_INPUT_DEVICE);
    }
}
// Only a completed single-finger contact can generate a tap. Reject the
// whole gesture on drag, additional fingers, cancellation or a real click.
- (void)observeTouch:(NSEvent *)event {
    NSSet<NSTouch *> *touches = event.allTouches;
    NSTouch *touch = touches.anyObject;
    singleContact = touches.count == 1 && touch.type == NSTouchTypeIndirect && !touch.isResting &&
        touch.phase != NSTouchPhaseCancelled && touch.phase != NSTouchPhaseEnded;
    if (!taps) return;
    if (touches.count != 1 || touch.type != NSTouchTypeIndirect || touch.isResting ||
        touch.phase == NSTouchPhaseCancelled || !touchView.window.isKeyWindow) {
        [contact release];
        contact = nil;
        return;
    }
    if (touch.phase == NSTouchPhaseBegan) {
        [contact release];
        contact = [touch.identity copyWithZone:nullptr];
        startPoint = touch.normalizedPosition;
        began = event.timestamp;
        if (trace) fprintf(stderr, "Surface contact %.9f %.9f\n", CACurrentMediaTime(), began);
        return;
    }
    if (![contact isEqual:touch.identity]) return;
    NSPoint pos = touch.normalizedPosition;
    NSSize size = touch.deviceSize;
    double dx = (pos.x-startPoint.x)*size.width, dy = (pos.y-startPoint.y)*size.height;
    double duration = event.timestamp-began;
    bool moved = dx*dx + dy*dy > 25; // five device points, about 1.8 mm
    if (!moved && duration <= .18 && touch.phase != NSTouchPhaseEnded) return;
    [contact release];
    contact = nil;
    if (moved || duration < .012 || duration > .18 || touch.phase != NSTouchPhaseEnded) return;
    @synchronized (self) {
        if (!worker || lastDown >= began || (NSEvent.pressedMouseButtons & 1)) return;
        if (wired_canvas_input(worker, WIRED_POINTER_PRESS, 0, 0, began, WIRED_INPUT_TAP)) {
            if (trace) fprintf(stderr, "Surface tap %.9f %.9f\n", CACurrentMediaTime(), began);
        }
    }
}
- (void)disconnect {
    if (mouse) {
        mouse.mouseInput.mouseMovedHandler = nil;
        mouse.mouseInput.leftButton.pressedChangedHandler = nil;
        mouse.handlerQueue = priorMouse;
        dispatch_release(priorMouse);
        [mouse release];
        mouse = nil;
    }
    if (keyboard) {
        keyboard.keyboardInput.keyChangedHandler = nil;
        keyboard.handlerQueue = priorKeys;
        dispatch_release(priorKeys);
        [keyboard release];
        keyboard = nil;
    }
}
- (void)refresh:(NSNotification *)note {
    if (!active) return;
    [self disconnect];
    GCMouse *m = GCMouse.current ?: GCMouse.mice.firstObject;
    // Don't commandeer an input handler already in use by the host.
    if (m.mouseInput && !m.mouseInput.mouseMovedHandler && !m.mouseInput.leftButton.pressedChangedHandler) {
        mouse = [m retain];
        priorMouse = mouse.handlerQueue;
        dispatch_retain(priorMouse);
        mouse.handlerQueue = events;
        mouse.mouseInput.mouseMovedHandler = ^(GCMouseInput *, float x, float y) {
            [self send:WIRED_POINTER_MOVE dx:x dy:-y];
        };
        mouse.mouseInput.leftButton.pressedChangedHandler = ^(GCControllerButtonInput *, float, BOOL down) {
            if (down) [self send:WIRED_POINTER_PRESS dx:0 dy:0];
        };
    }
    GCKeyboard *k = GCKeyboard.coalescedKeyboard;
    if (k.keyboardInput && !k.keyboardInput.keyChangedHandler) {
        keyboard = [k retain];
        priorKeys = keyboard.handlerQueue;
        dispatch_retain(priorKeys);
        keyboard.handlerQueue = events;
        keyboard.keyboardInput.keyChangedHandler = ^(GCKeyboardInput *, GCDeviceButtonInput *, GCKeyCode key, BOOL down) {
            if (!down) return;
            if (key == GCKeyCodeSpacebar) [self send:WIRED_SPACE dx:0 dy:0];
            else if (key == GCKeyCodeReturnOrEnter) [self send:WIRED_RETURN dx:0 dy:0];
            else if (key == GCKeyCodeEscape) [self send:WIRED_ESCAPE dx:0 dy:0];
            else if (key == GCKeyCodeUpArrow || key == GCKeyCodeLeftArrow)
                [self send:WIRED_PREVIOUS dx:0 dy:0];
            else if (key == GCKeyCodeDownArrow || key == GCKeyCodeRightArrow || key == GCKeyCodeTab)
                [self send:WIRED_NEXT dx:0 dy:0];
            else if (key >= GCKeyCodeOne && key <= GCKeyCodeFive)
                [self send:WIRED_DIGIT_ONE + (int)(key-GCKeyCodeOne) dx:0 dy:0];
        };
    }
}
- (void)dealloc {
    dispatch_release(events);
    [super dealloc];
}
@end

// AppKit owns placement on the main thread. Only the serial presentation
// queue touches drawables. A pending draw owns its snapshot, even if the
// application closes before the window server returns a drawable.
@interface WiredSurfaceView : NSView
@end
@implementation WiredSurfaceView
- (NSView *)hitTest:(NSPoint)point { return nil; }
@end

@interface WiredSurface : NSObject {
@public
    WiredDeviceInput *input;
    WiredSurfaceView *overlay;
    CAMetalLayer *layer;
    id<MTLCommandQueue> queue;
    dispatch_queue_t jobs;
    std::atomic<unsigned> busy;
    id<MTLBuffer> staging[2];
    std::atomic<bool> inFlight[2];
    std::atomic<unsigned> presented, completed;
    bool visible, trace;
    wired_picture_t snapshot[2];
    unsigned char *scenePixels[2];
}
@end

@implementation WiredSurface
- (void)dealloc {
    free(scenePixels[0]); free(scenePixels[1]);
    [input release];
    for (id<MTLBuffer> buffer : staging) [buffer release];
    [layer release];
    [queue release];
    if (jobs) dispatch_release(jobs);
    [super dealloc];
}
@end

double wired_surface_clock(void) { return CACurrentMediaTime(); }

void *wired_surface_attach(int x, int y, int w, int h, int screenW, int screenH) {
    if (!SDL_window || w <= 0 || h <= 0 || screenW <= 0 || screenH <= 0) return nullptr;
    NSWindow *window = (NSWindow *)SDL_GetPointerProperty(SDL_GetWindowProperties(SDL_window),
        SDL_PROP_WINDOW_COCOA_WINDOW_POINTER, nullptr);
    NSView *view = window.contentView;
    if (!view.layer) return nullptr;
    WiredSurface *s = [[WiredSurface alloc] init];
    const char *trace = getenv("WIRED_REQUIRE_DISPLAY");
    s->trace = trace && !strcmp(trace, "1");
    s->busy.store(0);
    for (auto &slot : s->inFlight) slot.store(false);
    s->presented.store(0);
    s->completed.store(0);
    s->layer = [[CAMetalLayer alloc] init];
    id<MTLDevice> device = MTLCreateSystemDefaultDevice();
    s->layer.device = device;
    s->queue = [device newCommandQueue];
    [device release];
    if (!s->queue) {
        [s release];
        return nullptr;
    }
    s->input = [[WiredDeviceInput alloc] init];
    s->input->trace = s->trace;
    s->jobs = dispatch_queue_create("wired.surface", dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_USER_INTERACTIVE, 0));
    CGFloat sx = view.bounds.size.width / screenW, sy = view.bounds.size.height / screenH;
    s->overlay = [[WiredSurfaceView alloc] initWithFrame:NSMakeRect(x*sx, (view.isFlipped ? y : screenH-y-h)*sy, w*sx, h*sy)];
    s->overlay.layer = s->layer;
    s->overlay.wantsLayer = YES;
    s->layer.contentsScale = window.backingScaleFactor;
    s->layer.drawableSize = CGSizeMake(1280, 720);
    s->layer.displaySyncEnabled = NO;
    s->layer.opaque = NO;
    s->layer.framebufferOnly = NO;
    s->layer.zPosition = 1;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [view addSubview:s->overlay positioned:NSWindowAbove relativeTo:nil];
    [CATransaction commit];
    [CATransaction flush];
    // Prime the transparent layer while AppKit is servicing the main loop.
    s->visible = true;
    wired_surface_enqueue(s, nullptr, 0, 0, 0);
    return s;
}

// Only the display probe timestamps the local application's primary clicks.
// Record both source and observation times in the Core Animation timebase.
static bool SDLCALL wired_watch_click(void *, SDL_Event *e) {
    if (e->type == SDL_EVENT_MOUSE_BUTTON_DOWN && e->button.button == SDL_BUTTON_LEFT) {
        Uint64 now = SDL_GetTicksNS();
        double at = CACurrentMediaTime();
        fprintf(stderr, "Surface SDL enqueue %.9f %.9f\n", at,
            at - ((double)now - e->common.timestamp) / 1e9);
    }
    return true;
}

// Called only while draining the main-thread event queue. A mouse-down
// alone is insufficient evidence of a physical press on a trackpad.
wired_pointer_kind_t wired_surface_click_kind(void *surface, double stamp) {
    if (!surface || !stamp) return WIRED_POINTER_UNKNOWN;
    WiredDeviceInput *input = ((WiredSurface *)surface)->input;
    return input->pressureStamp && fabs(input->pressureStamp-stamp)<.004
        ? WIRED_POINTER_CLICK : WIRED_POINTER_UNKNOWN;
}

void wired_surface_input(void *surface, void *worker, int active, int taps, int pressure) {
    WiredDeviceInput *input = ((WiredSurface *)surface)->input;
    if (active && input->active && (input->taps != !!taps || input->pressureClicks != !!pressure))
        wired_surface_input(surface, nullptr, 0, 0, 0);
    if (input->active == !!active && worker) return;
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    @synchronized (input) {
        input->worker = active ? worker : nullptr;
    }
    if (input->active == !!active) return;
    input->active = !!active;
    if (active) {
        NSWindow *window = ((WiredSurface *)surface)->overlay.window;
        input->touchView = [window.contentView retain];
        input->priorTouches = input->touchView.allowedTouchTypes;
        input->taps = !!taps;
        input->pressureClicks = !!pressure;
        const bool track = input->taps || input->pressureClicks;
        if (track) input->touchView.allowedTouchTypes |= NSTouchTypeMaskIndirect;
        input->clickMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown | NSEventMaskPressure | (track ? NSEventMaskGesture : 0)
            handler:^NSEvent *(NSEvent *event) {
                if (event.window != window && !(event.type == NSEventTypeGesture &&
                        !event.window && window.isKeyWindow)) return event;
                if (event.type == NSEventTypeGesture) {
                    [input observeTouch:event];
                } else if (event.type == NSEventTypePressure) {
                    // Force Touch can report stage one before mouseDown.
                    // Pair the two beginnings once, regardless of delivery order.
                    if (event.phase == NSEventPhaseBegan && event.stage >= 1) {
                        input->pressureStart = event.timestamp;
                        if (input->trace)
                            fprintf(stderr, "Surface pressure %.9f %ld %.9f %d\n", event.timestamp, (long)event.stage,
                                CACurrentMediaTime(), input->singleContact);
                        if (input->downStamp && fabs(input->downStamp-event.timestamp) <= .012) {
                            input->pressureStamp = input->downStamp;
                            input->pressureStart = 0;
                        } else if (input->pressureClicks && input->singleContact && window.isKeyWindow &&
                                   !(event.modifierFlags & NSEventModifierFlagControl) &&
                                   !(NSEvent.pressedMouseButtons & ~1UL)) {
                            @synchronized (input) {
                                if (input->worker && input->lastDown < event.timestamp &&
                                    wired_canvas_input(input->worker, WIRED_POINTER_PRESS, 0, 0,
                                                       event.timestamp, WIRED_INPUT_PRESSURE)) {
                                    input->earlyPress = input->lastDown = CACurrentMediaTime();
                                    if (input->trace) fprintf(stderr, "Surface early %.9f\n", event.timestamp);
                                }
                            }
                        }
                    }
                } else {
                    input->downStamp = event.timestamp;
                    if (input->pressureStart && fabs(input->pressureStart-event.timestamp) <= .012)
                        input->pressureStamp = event.timestamp;
                    input->pressureStart = 0;
                    @synchronized (input) { input->lastDown = CACurrentMediaTime(); }
                    if (input->trace)
                        fprintf(stderr, "Surface Cocoa %.9f %.9f\n", CACurrentMediaTime(), event.timestamp);
                }
                return event;
            }];
        if (input->trace) SDL_AddEventWatch(wired_watch_click, nullptr);
        for (NSString *name in @[GCMouseDidConnectNotification, GCMouseDidDisconnectNotification,
                GCKeyboardDidConnectNotification, GCKeyboardDidDisconnectNotification]) {
            [center addObserver:input selector:@selector(refresh:) name:name object:nil];
        }
        [input refresh:nil];
    } else {
        if (input->trace) SDL_RemoveEventWatch(wired_watch_click, nullptr);
        if (input->clickMonitor) [NSEvent removeMonitor:input->clickMonitor];
        input->clickMonitor = nil;
        if (input->taps || input->pressureClicks) input->touchView.allowedTouchTypes = input->priorTouches;
        input->singleContact = NO;
        @synchronized (input) { input->earlyPress = 0; }
        input->pressureStart = input->pressureStamp = input->downStamp = 0;
        [input->touchView release];
        input->touchView = nil;
        [input->contact release];
        input->contact = nil;
        [center removeObserver:input];
        [input disconnect];
    }
}

// Only take events owned by this canvas. Leave window events, hotkeys,
// releases and clicks outside the canvas for the normal client pump.
struct WiredPump {
    void *worker;
    SDL_WindowID window;
    bool stopped, trace;
    WiredDeviceInput *probe;
};

static bool SDLCALL wired_filter_canvas(void *data, SDL_Event *e) {
    WiredPump *pump = (WiredPump *)data;
    if (pump->stopped) return true;
    int action = WIRED_POINTER_MOVE;
    float dx = 0, dy = 0;
    switch (e->type) {
        case SDL_EVENT_WINDOW_FOCUS_LOST:
            if (e->window.windowID == pump->window) pump->stopped = true;
            return true;
        case SDL_EVENT_MOUSE_MOTION:
            if (e->motion.windowID != pump->window) return true;
            dx = e->motion.xrel;
            dy = e->motion.yrel;
            break;
        case SDL_EVENT_MOUSE_BUTTON_DOWN:
            if (e->button.windowID != pump->window || e->button.button != SDL_BUTTON_LEFT) return true;
            action = WIRED_POINTER_PRESS;
            break;
        case SDL_EVENT_KEY_DOWN: {
            if (e->key.windowID != pump->window || (e->key.mod & (SDL_KMOD_GUI|SDL_KMOD_ALT|SDL_KMOD_CTRL))) return true;
            SDL_Scancode code = e->key.scancode;
            switch (code) {
                case SDL_SCANCODE_SPACE: action = WIRED_SPACE; break;
                case SDL_SCANCODE_RETURN: case SDL_SCANCODE_KP_ENTER: action = WIRED_RETURN; break;
                case SDL_SCANCODE_ESCAPE: action = WIRED_ESCAPE; break;
                case SDL_SCANCODE_UP: case SDL_SCANCODE_LEFT: action = WIRED_PREVIOUS; break;
                case SDL_SCANCODE_TAB: case SDL_SCANCODE_DOWN: case SDL_SCANCODE_RIGHT: action = WIRED_NEXT; break;
                case SDL_SCANCODE_GRAVE: case SDL_SCANCODE_F10: pump->stopped = true; return true;
                default:
                    if (code < SDL_SCANCODE_1 || code > SDL_SCANCODE_5) return true;
                    action = WIRED_DIGIT_ONE + code - SDL_SCANCODE_1;
            }
            if (e->key.repeat) return false;
            break;
        }
        default: return true;
    }
    double stamp = 0;
    if (action) {
        Uint64 now = SDL_GetTicksNS();
        stamp = CACurrentMediaTime();
        if (e->common.timestamp && now >= e->common.timestamp) {
            double age = (now - e->common.timestamp) / 1e9;
            stamp -= age;
            if (pump->trace) {
                fprintf(stderr, "Surface SDL age %.3f ms\n", age*1000);
                if (action == WIRED_POINTER_PRESS)
                    fprintf(stderr, "Surface SDL consume %.9f %.9f\n", stamp+age, stamp);
            }
        }
    }
    // Exercise both sources with a synthetic window only. The tap's SDL
    // echo must not enqueue a second action, even with a later timestamp.
    if (pump->probe && action == WIRED_POINTER_PRESS) {
        if (!pump->probe->pressureStamp) {
            pump->probe->pressureStamp = stamp;
            if (getenv("WIRED_PRESSURE_PROBE"))
                wired_canvas_input(pump->worker, action, 0, 0, stamp-.017, WIRED_INPUT_PRESSURE);
        } else {
            wired_canvas_input(pump->worker, action, 0, 0, stamp-.052, WIRED_INPUT_TAP);
        }
    }
    bool consumed = wired_canvas_input(pump->worker, action, dx, dy, stamp, WIRED_INPUT_SDL);
    if (!consumed && action == WIRED_POINTER_PRESS) pump->stopped = true;
    return !consumed;
}

static constexpr SDL_WindowID probeWindow = 0xfffffffeu;

void wired_surface_pump(void *surface, void *worker, int automated) {
    if (!SDL_window || !surface) return;
    @autoreleasepool {
        SDL_PumpEvents();
        if (!automated && SDL_GetKeyboardFocus() != SDL_window) return;
        WiredSurface *s = (WiredSurface *)surface;
        WiredPump pump = {worker, automated ? probeWindow : SDL_GetWindowID(SDL_window), false,
                          s->trace, automated && getenv("WIRED_TAP_PROBE") ? s->input : nullptr};
        SDL_FilterEvents(wired_filter_canvas, &pump);
    }
}

// Automated windows never grab devices. Feed a deterministic sequence on
// the same queue without posting system events or moving the real cursor.
void wired_surface_input_probe(void *surface, void *worker, int delay, int action, float dx, float dy) {
    WiredDeviceInput *input = ((WiredSurface *)surface)->input;
    @synchronized (input) {
        input->worker = worker;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, delay*NSEC_PER_MSEC), input->events, ^{
        if (getenv("WIRED_SDL_PROBE")) {
            SDL_Event e = {};
            if (dx || dy) {
                e.type = SDL_EVENT_MOUSE_MOTION;
                e.motion.windowID = probeWindow;
                e.motion.xrel = dx;
                e.motion.yrel = dy;
                SDL_PushEvent(&e);
            }
            e = {};
            if (action == WIRED_POINTER_PRESS) {
                e.type = SDL_EVENT_MOUSE_BUTTON_DOWN;
                e.button.windowID = probeWindow;
                e.button.button = SDL_BUTTON_LEFT;
                e.button.down = true;
            } else {
                e.type = SDL_EVENT_KEY_DOWN;
                e.key.windowID = probeWindow;
                e.key.down = true;
                e.key.scancode = action == WIRED_PREVIOUS ? SDL_SCANCODE_UP :
                    action == WIRED_NEXT ? SDL_SCANCODE_DOWN :
                    action == WIRED_ESCAPE ? SDL_SCANCODE_ESCAPE : SDL_SCANCODE_RETURN;
            }
            SDL_PushEvent(&e);
            return;
        }
        [input send:WIRED_POINTER_MOVE dx:dx dy:dy];
        [input send:action dx:0 dy:0];
    });
}

void wired_surface_detach(void *surface) {
    wired_surface_input(surface, nullptr, 0, 0, 0);
    WiredSurface *s = (WiredSurface *)surface;
    [s->overlay removeFromSuperview];
    [s->overlay release];
    s->overlay = nil;
    [s release];
}

unsigned wired_surface_devices(void *surface) {
    WiredDeviceInput *input = ((WiredSurface *)surface)->input;
    return (input->mouse ? 1u : 0u) | (input->keyboard ? 2u : 0u);
}

unsigned wired_surface_completed(void *surface) {
    return ((WiredSurface *)surface)->completed.load();
}

unsigned wired_surface_presented(void *surface) {
    WiredSurface *s = (WiredSurface *)surface;
    if (s->trace) fprintf(stderr, "Surface sample %.9f\n", CACurrentMediaTime());
    return s->presented.load();
}

static void wired_paint_picture(CGContextRef ctx, const wired_picture_t &pic, int x, int y) {
    if (pic.rgba) {
        CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
        CGDataProviderRef provider = CGDataProviderCreateWithData(nullptr, pic.rgba, WIRED_SCENE_W*WIRED_SCENE_H*4, nullptr);
        CGImageRef img = CGImageCreate(WIRED_SCENE_W, WIRED_SCENE_H, 8, 32, WIRED_SCENE_W*4,
            rgb, kCGImageAlphaNoneSkipLast, provider, nullptr, false, kCGRenderingIntentDefault);
        CGContextDrawImage(ctx, CGRectMake(0, 0, 1280, 720), img);
        CGImageRelease(img);
        CGDataProviderRelease(provider);
        CGColorSpaceRelease(rgb);
    } else CGContextFillRect(ctx, CGRectMake(0, 0, 1280, 720));
    CGContextSetShouldAntialias(ctx, false);
    for (int i = 0; i < pic.count; i++) {
        const wired_paint_t &p = pic.items[i];
        CGContextSetRGBFillColor(ctx, ((p.rgb>>16)&255)/255., ((p.rgb>>8)&255)/255., (p.rgb&255)/255., 1);
        if (p.label < 0) {
            CGContextFillRect(ctx, CGRectMake(p.x, 720-p.y-p.h, p.w, p.h));
            continue;
        }
        NSString *text = [NSString stringWithUTF8String:pic.text+p.label];
        if (!text) continue;
        CTFontRef font = CTFontCreateWithName(CFSTR("HelveticaNeue-Medium"), p.w, NULL);
        NSDictionary *attrs = @{(id)kCTFontAttributeName:(id)font, (id)kCTForegroundColorFromContextAttributeName:@YES};
        NSAttributedString *str = [[NSAttributedString alloc] initWithString:text attributes:attrs];
        CTLineRef line = CTLineCreateWithAttributedString((CFAttributedStringRef)str);
        CGFloat ascent, descent;
        double width = CTLineGetTypographicBounds(line, &ascent, &descent, nullptr);
        CGContextSetTextPosition(ctx, p.x-width/2, 720-p.y-(ascent-descent)/2);
        CGContextSetShouldAntialias(ctx, true);
        CTLineDraw(line, ctx);
        CGContextSetShouldAntialias(ctx, false);
        CFRelease(line);
        [str release];
        CFRelease(font);
    }
    for (int i = 0; i < 2; ++i) {
        CGContextSetRGBFillColor(ctx, i, i, i, 1);
        CGContextFillRect(ctx, CGRectMake(x-8, 720-y-2+i, 17, 5-2*i));
        CGContextFillRect(ctx, CGRectMake(x-2+i, 720-y-8, 5-2*i, 17));
    }
}

static void wired_present_picture(WiredSurface *s, unsigned slot, bool draw, int x, int y, double stamp) {
    const bool measure = s->trace && draw && stamp;
    const double begin = measure ? CACurrentMediaTime() : 0;
    id<CAMetalDrawable> target = [s->layer nextDrawable];
    const double acquired = measure ? CACurrentMediaTime() : 0;
    if (!target) return;
    constexpr int row = 1280*4, bytes = row*720;
    // The jobs queue is the only producer. A completed blit releases
    // its shared buffer. Never overwrite bytes still read by the GPU.
    unsigned index = 0;
    while (index < 2 && s->inFlight[index].load()) ++index;
    id<MTLBuffer> pixels = index < 2 ? s->staging[index] : nil;
    if (!pixels) {
        pixels = [s->layer.device newBufferWithLength:bytes options:MTLResourceStorageModeShared];
        if (!pixels) return;
        if (index < 2) s->staging[index] = pixels;
    }
    if (draw) {
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGContextRef ctx = CGBitmapContextCreate(pixels.contents, 1280, 720, 8, row, space,
            (CGBitmapInfo)kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
        CGColorSpaceRelease(space);
        if (!ctx) {
            if (index == 2) [pixels release];
            return;
        }
        wired_paint_picture(ctx, s->snapshot[slot], x, y);
        CGContextRelease(ctx);
    } else {
        memset(pixels.contents, 0, bytes);
    }
    // In the display probe, distinguish animation from repeated presentation
    // of a frozen image without retaining the pixels through the callback.
    uint32_t signature = 2166136261u;
    if (draw && s->trace) {
        const uint32_t *rgb = (const uint32_t *)pixels.contents;
        for (int i = 0; i < 1280*720; i += 17) signature = (signature ^ rgb[i]) * 16777619u;
    }
    const double painted = measure ? CACurrentMediaTime() : 0;
    id<MTLCommandBuffer> cmd = [s->queue commandBuffer];
    id<MTLBlitCommandEncoder> blit = [cmd blitCommandEncoder];
    [blit copyFromBuffer:pixels sourceOffset:0 sourceBytesPerRow:row sourceBytesPerImage:bytes
        sourceSize:MTLSizeMake(1280,720,1) toTexture:target.texture destinationSlice:0
        destinationLevel:0 destinationOrigin:MTLOriginMake(0,0,0)];
    [blit endEncoding];
    if (index == 2) [pixels release];
    else s->inFlight[index].store(true);
    if (draw) [target addPresentedHandler:^(id<MTLDrawable> drawable) {
        if (drawable.presentedTime > 0) {
            s->presented.fetch_add(1);
            if (measure) fprintf(stderr, "Surface shown %.9f %.9f\n", stamp, drawable.presentedTime);
            if (s->trace && stamp) fprintf(stderr, "Surface press %.3f ms\n", (drawable.presentedTime-stamp)*1000);
            if (s->trace) fprintf(stderr, "Surface display %.9f %u\n", drawable.presentedTime, signature);
        }
    }];
    const double encoded = measure ? CACurrentMediaTime() : 0;
    [cmd addCompletedHandler:^(id<MTLCommandBuffer> buffer) {
        if (index < 2) s->inFlight[index].store(false);
        if (draw && buffer.status == MTLCommandBufferStatusCompleted) s->completed.fetch_add(1);
        if (measure) fprintf(stderr, "Surface gpu %.9f %.9f %.9f %.9f %.9f %.9f %.9f\n",
            stamp, begin, acquired, painted, encoded, buffer.GPUStartTime, buffer.GPUEndTime);
    }];
    [cmd presentDrawable:target];
    [cmd commit];
    s->visible = draw;
}

void wired_surface_enqueue(void *surface, const wired_picture_t *pic, int x, int y, double stamp) {
    WiredSurface *s = (WiredSurface *)surface;
    // One ordinary animation job and one reserved action snapshot.
    // An early input tick can race the previous motion tick. Do not
    // overwrite its picture or wait for the drawable on the Lua thread.
    const bool draw = pic != nullptr;
    unsigned mask = s->busy.load();
    unsigned slot;
    do {
        if (mask && (!draw || !stamp || mask == 3)) return;
        if (!draw && !s->visible) return;
        slot = (mask & 1) ? 1 : 0;
    } while (!s->busy.compare_exchange_weak(mask, mask | (1u << slot)));
    if (draw) {
        s->snapshot[slot] = *pic;
        if (pic->rgba) {
            const size_t bytes = WIRED_SCENE_W*WIRED_SCENE_H*4;
            if (!s->scenePixels[slot]) s->scenePixels[slot] = (unsigned char *)malloc(bytes);
            s->snapshot[slot].rgba = s->scenePixels[slot];
            if (s->scenePixels[slot]) memcpy(s->scenePixels[slot], pic->rgba, bytes);
        }
    }
    dispatch_async(s->jobs, ^{
        @autoreleasepool {
            wired_present_picture(s, slot, draw, x, y, stamp);
        }
        s->busy.fetch_and(~(1u << slot));
    });
}
