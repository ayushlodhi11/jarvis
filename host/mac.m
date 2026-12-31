// The thin Mac layer: one global key, the microphone, one panel, and the local speech engine.
// Sound lives in memory only. It is never written to disk and never sent anywhere.
#import <AVFoundation/AVFoundation.h>
#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>
#import <CommonCrypto/CommonCrypto.h>
#import <LocalAuthentication/LocalAuthentication.h>
#import <QuartzCore/QuartzCore.h>
#import <Security/Security.h>
#import <ServiceManagement/ServiceManagement.h>
#include <fcntl.h>
#include <pthread.h>
#include <time.h>
#include <sys/stat.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/un.h>
#include "transcribe.h"

enum { EV_TICK, EV_DOWN, EV_UP, EV_ESC, EV_READY, EV_FAILED, EV_TEXT, EV_NO_TEXT, EV_ANSWER, EV_NO_ANSWER, EV_CHOSEN, EV_DICTATE, EV_SHORTCUT, EV_TYPED = 17, EV_OPEN, EV_HELP };
#define RATE 16000
#define MAX_SAMPLES (RATE * 181)
#define MIN_SAMPLES (RATE / 5)

uint64_t nos_start(void);
uint64_t nos_next_event(uint64_t wait_ms);
uint64_t nos_now_ms(void);
void nos_load_engine(const uint8_t *path, size_t n);
uint64_t nos_mic_start(void);
void nos_mic_stop(uint64_t keep);
uint64_t nos_play_file(const uint8_t *path, size_t n);
uint64_t nos_text(uint8_t *out, size_t cap);
void nos_show(const uint8_t *text, size_t n, uint64_t live);
void nos_hide(void);
uint64_t nos_shown(uint8_t *out, size_t cap);
uint64_t nos_snapshot(const uint8_t *path, size_t n);
void nos_stop(void);
void nos_think(const uint8_t *model, size_t mn, const uint8_t *rules, size_t rn, const uint8_t *text, size_t tn);
uint64_t nos_answer(uint8_t *out, size_t cap);
void nos_rest(void);
uint64_t nos_copied(uint8_t *out, size_t cap, uint64_t *size);
void nos_copy(const uint8_t *text, size_t n);
void nos_test_copied(const uint8_t *text, size_t n);
void nos_menu(const uint8_t *head, size_t hn, const uint8_t *rows, size_t rn, const uint8_t *field, size_t fn, uint64_t take);
void nos_sign(uint64_t state);
void nos_rows(const uint8_t *rows, size_t n);
uint64_t nos_typed(uint8_t *out, size_t cap);
void nos_usage_facts(const uint8_t *folders, size_t n);
void nos_pages(const uint8_t *text, size_t n);
uint64_t nos_hotkey(uint64_t i, uint64_t mods, const uint8_t *letter, size_t n);
uint64_t nos_selection(uint8_t *out, size_t cap, uint64_t *size);
uint64_t nos_replace(const uint8_t *text, size_t n);
uint64_t nos_chosen(uint8_t *out, size_t cap, uint64_t *row);
uint64_t nos_read_file(const uint8_t *path, size_t pn, uint8_t *out, size_t cap, uint64_t *size);
uint64_t nos_write_file(const uint8_t *path, size_t pn, const uint8_t *text, size_t tn);
int64_t nos_today(void);
void nos_mark_app(void);
uint64_t nos_tool(const uint8_t *name, size_t nn, const uint8_t *args, size_t an, const uint8_t *in, size_t il, const uint8_t *folder, size_t fl);
uint64_t nos_codex_limits(const uint8_t *folder, size_t fl, uint8_t *out, size_t cap);
void nos_copy_secret(const uint8_t *text, size_t n);
uint64_t nos_hour(void);
void nos_private_ask(const uint8_t *reason, size_t n);
uint64_t nos_private_open(uint8_t *out, size_t cap, uint64_t *size);
uint64_t nos_private_save(const uint8_t *text, size_t n);
void nos_private_close(void);
void nos_show_private(const uint8_t *text, size_t n);
uint64_t nos_backup_pick(uint64_t file, uint8_t *out, size_t cap);
uint64_t nos_has_file(const uint8_t *path, size_t n);
uint64_t nos_has_tool(const uint8_t *name, size_t n);
uint64_t nos_find_model(uint64_t kind, const uint8_t *home, size_t hn, uint8_t *out, size_t cap);
uint64_t nos_fetch(uint64_t kind, const uint8_t *path, size_t n);
uint64_t nos_fetch_state(uint64_t kind);
static void fetch_stop(void);
uint64_t nos_version(uint8_t *out, size_t cap);
void nos_update(const uint8_t *skip, size_t n);
void nos_update_stop(void);
uint64_t nos_update_state(uint8_t *out, size_t cap, uint64_t *size);
void nos_restart(void);
uint64_t nos_backup_password(uint64_t kind);
uint64_t nos_backup_write(const uint8_t *folder, size_t fn, const uint8_t *day, size_t dn, const uint8_t *text, size_t n, uint64_t private_one);
uint64_t nos_backup_read(const uint8_t *path, size_t pn, uint8_t *out, size_t cap, uint64_t *size);
void nos_backup_close(void);
void nos_backup_forget(void);
uint64_t nos_there(void);
uint64_t nos_type(const uint8_t *text, size_t n);
void nos_test_pick(uint64_t row, const uint8_t *text, size_t n);

static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static float pcm[MAX_SAMPLES];
static size_t pcm_n;
static float level;
static bool recording;
static NSString *words = @"";
static NSPasteboard *test_board; // set in test runs, which stay off screen and never touch keyboard or clipboard
static NSString *answer = @"";
static NSMutableArray<NSNumber *> *queue;
static uint64_t job; // the newest work asked for; older answers are dropped

static NSPasteboard *board(void) { return test_board ?: NSPasteboard.generalPasteboard; }
static EventHotKeyRef escRef;
static AVAudioEngine *engine;
static struct transcribe_model *model;
static struct transcribe_session *session;
static dispatch_queue_t speech;

static NSString *str(const uint8_t *p, size_t n) {
    return [[NSString alloc] initWithBytes:p length:n encoding:NSUTF8StringEncoding] ?: @"";
}

static void post(int ev) {
    pthread_mutex_lock(&lock);
    [queue addObject:@(ev)];
    pthread_mutex_unlock(&lock);
    dispatch_async(dispatch_get_main_queue(), ^{
        [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0
                                           timestamp:0 windowNumber:0 context:nil subtype:0 data1:0 data2:0]
                 atStart:NO];
    });
}

// ---- panel

@interface NosView : NSView
@property(copy) NSString *text;
@property BOOL live;
@end
@implementation NosView
- (NSDictionary *)style {
    return @{NSFontAttributeName: [NSFont systemFontOfSize:self.text.length > 700 ? 14 : 19 weight:NSFontWeightRegular],
             NSForegroundColorAttributeName: NSColor.whiteColor};
}
- (CGFloat)textLeft { return 52; }
- (CGFloat)heightForWidth:(CGFloat)w {
    NSRect r = [self.text boundingRectWithSize:NSMakeSize(w - self.textLeft - 24, 700)
                                       options:NSStringDrawingUsesLineFragmentOrigin attributes:self.style];
    return MAX(64, ceil(r.size.height) + 40);
}
- (void)drawRect:(NSRect)dirty {
    (void)dirty;
    NSRect b = self.bounds;
    [[NSColor colorWithWhite:0.09 alpha:0.97] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:b xRadius:18 yRadius:18] fill];
    pthread_mutex_lock(&lock);
    float lv = level;
    pthread_mutex_unlock(&lock);
    CGFloat r = self.live ? 6 + 9 * MIN(1.0f, lv * 8) : 6;
    [(self.live ? NSColor.systemRedColor : NSColor.systemGreenColor) setFill];
    [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(28 - r, NSMidY(b) - r, 2 * r, 2 * r)] fill];
    CGFloat h = [self heightForWidth:b.size.width] - 40;
    [self.text drawWithRect:NSMakeRect(self.textLeft, NSMidY(b) - MAX(h, 24) / 2, b.size.width - self.textLeft - 24, MAX(h, 24))
                    options:NSStringDrawingUsesLineFragmentOrigin attributes:self.style];
}
@end

// The panel takes the keyboard only while the menu is open. Showing words never steals what is being typed.
@interface NosPanel : NSPanel
@property BOOL typing;
@end
@implementation NosPanel
- (BOOL)canBecomeKeyWindow { return self.typing; }
// There is no menu bar, so the usual editing keys need a hand.
- (BOOL)performKeyEquivalent:(NSEvent *)e {
    if ((e.modifierFlags & NSEventModifierFlagDeviceIndependentFlagsMask) == NSEventModifierFlagCommand) {
        NSDictionary *does = @{@"v": @"paste:", @"c": @"copy:", @"x": @"cut:", @"a": @"selectAll:", @"z": @"undo:"};
        NSString *what = does[e.charactersIgnoringModifiers ?: @""];
        if (what) return [NSApp sendAction:NSSelectorFromString(what) to:nil from:self];
    }
    return [super performKeyEquivalent:e];
}
@end

static NosPanel *panel;
static NosView *view;

// Escape is ours only while something of ours is on screen.
static void grab_esc(void) {
    if (escRef || test_board) return;
    EventHotKeyID ident = {'NOSA', 2};
    RegisterEventHotKey(kVK_Escape, 0, ident, GetApplicationEventTarget(), 0, &escRef);
}

// The listening sign: a small glowing capsule in the manner of Hex's, red while listening, blue while working.
@interface NosSign : NSView
@property int state;
@property CGFloat wide, loud;
@end
@implementation NosSign
- (void)drawRect:(NSRect)dirty {
    (void)dirty;
    if (!self.state) return;
    pthread_mutex_lock(&lock);
    CGFloat lv = test_board ? 0.12 : level;
    pthread_mutex_unlock(&lock);
    bool on = self.state == 1;
    CGFloat avg = on ? MIN(1, lv * 3) : 0, peak = on ? MIN(1, lv * 5) : 0;
    self.loud += (avg - self.loud) * 0.5;
    CGFloat goal = on ? 56 : 16;
    self.wide = test_board ? goal : self.wide + (goal - self.wide) * 0.4;
    avg = test_board ? avg : self.loud;
    NSColor *base = on ? NSColor.redColor : NSColor.blueColor, *black = NSColor.blackColor;
    CGContextRef c = NSGraphicsContext.currentContext.CGContext;
    NSRect r = NSMakeRect(NSMidX(self.bounds) - self.wide / 2, NSMidY(self.bounds) - 8, self.wide, 16);
    NSBezierPath *cap = [NSBezierPath bezierPathWithRoundedRect:r xRadius:8 yRadius:8];
    CGFloat beat = on ? 0 : 0.25 + 0.25 * sin(CACurrentMediaTime() * 8);
    // the body, with its glow
    CGContextSaveGState(c);
    CGContextSetShadowWithColor(c, CGSizeZero, on ? 12 : 8, [base colorWithAlphaComponent:on ? avg : 0.5].CGColor);
    [[[base blendedColorWithFraction:0.5 ofColor:black] blendedColorWithFraction:on ? avg : beat ofColor:base] setFill];
    [cap fill];
    CGContextRestoreGState(c);
    // light coming in from the edge
    CGContextSaveGState(c);
    [cap addClip];
    CGContextSetShadowWithColor(c, CGSizeZero, 5, base.CGColor);
    NSBezierPath *outside = [NSBezierPath bezierPathWithRect:NSInsetRect(r, -20, -20)];
    [outside appendBezierPath:cap];
    outside.windingRule = NSWindingRuleEvenOdd;
    [base setFill];
    [outside fill];
    // the voice in the middle
    if (on) {
        CGContextSetBlendMode(c, kCGBlendModeScreen);
        CGFloat a = avg < 0.1 ? avg / 0.1 : 1;
        NSRect mid = NSInsetRect(r, 6, 6), core = NSInsetRect(r, 7, 7);
        CGFloat pw = mid.size.width * MIN(1.1, peak + 0.6);
        CGContextSetShadowWithColor(c, CGSizeZero, 6, [base colorWithAlphaComponent:a].CGColor);
        [[base colorWithAlphaComponent:a] setFill];
        [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(NSMidX(r) - pw / 2, mid.origin.y, pw, mid.size.height) xRadius:2 yRadius:2] fill];
        CGContextSetShadowWithColor(c, CGSizeZero, 2, [NSColor colorWithWhite:1 alpha:a * 0.5].CGColor);
        [[NSColor colorWithWhite:1 alpha:a * 0.5] setFill];
        [[NSBezierPath bezierPathWithRoundedRect:core xRadius:1 yRadius:1] fill];
    }
    CGContextRestoreGState(c);
    [[[base blendedColorWithFraction:0.1 ofColor:NSColor.whiteColor] colorWithAlphaComponent:0.6] setStroke];
    cap.lineWidth = 1;
    [cap stroke];
}
@end

static NSPanel *sign_panel;
static NosSign *sign;

void nos_sign(uint64_t state) {
    if (!sign) {
        sign_panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 140, 60) styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                                                  backing:NSBackingStoreBuffered defer:NO];
        sign_panel.level = NSStatusWindowLevel + 1;
        sign_panel.opaque = NO;
        sign_panel.backgroundColor = NSColor.clearColor;
        sign_panel.ignoresMouseEvents = YES;
        sign_panel.hidesOnDeactivate = NO;
        sign_panel.hasShadow = NO;
        sign_panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary;
        sign = [[NosSign alloc] initWithFrame:NSMakeRect(0, 0, 140, 60)];
        sign_panel.contentView = sign;
    }
    if (state == 1) { sign.wide = 16; sign.loud = 0; }
    sign.state = (int)state;
    if (!state) { [sign_panel orderOut:nil]; return; }
    NSRect s = (NSScreen.mainScreen ?: NSScreen.screens.firstObject).visibleFrame;
    [sign_panel setFrameOrigin:NSMakePoint(NSMidX(s) - 70, NSMaxY(s) - 120 - 8)]; // the menu starts 120 below the top
    [sign setNeedsDisplay:YES];
    if (test_board) return;
    [sign_panel orderFrontRegardless];
    grab_esc();
}

static void place(NSView *content, CGFloat h) {
    if (panel.contentView != content) panel.contentView = content;
    NSRect screen = (NSScreen.mainScreen ?: NSScreen.screens.firstObject).visibleFrame;
    CGFloat w = 620, top = NSMaxY(screen) - (content == view ? 180 : 120);
    [panel setFrame:NSMakeRect(NSMidX(screen) - w / 2, top - h, w, h) display:YES];
    grab_esc();
}

// ---- menu

#define ROW_H 34
#define TOP_H 84
static NSString *picked = @"";
static bool secret_view; // set before something private is drawn, so it is never capturable, not even for a moment
static uint64_t picked_row;

static void guard_field(void);
@interface NosMenu : NSView <NSTextFieldDelegate>
@property(copy) NSString *head;
@property(copy) NSArray<NSArray<NSString *> *> *rows;
@property NSInteger at;
@property NSTextField *field;
@end
@implementation NosMenu
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstMouse:(NSEvent *)e { (void)e; return YES; }
- (BOOL)ready:(NSInteger)i { return i >= 0 && i < (NSInteger)self.rows.count && [self.rows[i][2] isEqual:@"1"]; }
- (CGFloat)height { return TOP_H + ROW_H * self.rows.count + 12; }
- (void)updateTrackingAreas {
    [super updateTrackingAreas];
    for (NSTrackingArea *t in self.trackingAreas) [self removeTrackingArea:t];
    [self addTrackingArea:[[NSTrackingArea alloc] initWithRect:self.bounds options:NSTrackingMouseMoved | NSTrackingActiveAlways owner:self userInfo:nil]];
}
- (NSInteger)rowAt:(NSEvent *)e {
    CGFloat y = [self convertPoint:e.locationInWindow fromView:nil].y - TOP_H;
    return y < 0 ? -1 : (NSInteger)(y / ROW_H);
}
- (void)mouseMoved:(NSEvent *)e {
    NSInteger i = [self rowAt:e];
    if ([self ready:i] && i != self.at) { self.at = i; [self setNeedsDisplay:YES]; }
}
- (void)mouseDown:(NSEvent *)e { NSInteger i = [self rowAt:e]; if ([self ready:i]) [self pick:i]; }
- (void)pick:(NSInteger)i { picked_row = (uint64_t)i + 1; picked = self.field.stringValue; post(EV_CHOSEN); }
- (void)move:(NSInteger)by {
    NSInteger i = self.at;
    do { i += by; } while (i >= 0 && i < (NSInteger)self.rows.count && ![self ready:i]);
    if ([self ready:i]) { self.at = i; [self setNeedsDisplay:YES]; }
}
- (BOOL)control:(NSControl *)c textView:(NSTextView *)t doCommandBySelector:(SEL)sel {
    (void)c;
    if (sel == @selector(moveUp:)) { [self move:-1]; return YES; }
    if (sel == @selector(moveDown:)) { [self move:1]; return YES; }
    if (sel == @selector(insertNewline:)) {
        if (t.hasMarkedText) return NO;
        if ([self ready:self.at]) { [self pick:self.at]; return YES; }
        if (![t.string stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length) return YES;
        picked_row = 0;
        picked = [t.string copy];
        post(EV_CHOSEN);
        return YES;
    }
    return NO;
}
- (void)controlTextDidChange:(NSNotification *)n { (void)n; guard_field(); post(EV_TYPED); }
- (void)drawRect:(NSRect)dirty {
    (void)dirty;
    NSRect b = self.bounds;
    [[NSColor colorWithWhite:0.09 alpha:0.98] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:b xRadius:18 yRadius:18] fill];
    NSMutableParagraphStyle *cut = [NSMutableParagraphStyle new];
    cut.lineBreakMode = NSLineBreakByTruncatingTail;
    NSMutableParagraphStyle *right = [cut mutableCopy];
    right.alignment = NSTextAlignmentRight;
    CGFloat w = b.size.width;
    [self.head drawInRect:NSMakeRect(24, 14, w - 48, 18) withAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:13],
        NSForegroundColorAttributeName: [NSColor colorWithWhite:1 alpha:0.65], NSParagraphStyleAttributeName: cut}];
    for (NSInteger i = 0; i < (NSInteger)self.rows.count; i++) {
        NSRect r = NSMakeRect(10, TOP_H + ROW_H * i, w - 20, ROW_H);
        BOOL on = [self ready:i];
        if (on && i == self.at) {
            [[NSColor colorWithWhite:1 alpha:0.16] setFill];
            [[NSBezierPath bezierPathWithRoundedRect:r xRadius:9 yRadius:9] fill];
        }
        // The name comes first: the hint gets what is left, and at least a third.
        CGFloat want = ceil([self.rows[i][1] sizeWithAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:13]}].width) + 4;
        CGFloat name = ceil([self.rows[i][0] sizeWithAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:16]}].width) + 4;
        CGFloat left = MAX(MIN(name, w - 56 - MIN(want, w / 3)), 60);
        [self.rows[i][0] drawInRect:NSMakeRect(24, r.origin.y + 7, left, 22) withAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:16],
            NSForegroundColorAttributeName: [NSColor colorWithWhite:1 alpha:on ? 1 : 0.5], NSParagraphStyleAttributeName: cut}];
        [self.rows[i][1] drawInRect:NSMakeRect(24 + left + 8, r.origin.y + 9, w - 56 - left, 20) withAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:13],
            NSForegroundColorAttributeName: [NSColor colorWithWhite:1 alpha:on ? 0.65 : 0.5], NSParagraphStyleAttributeName: right}];
    }
}
@end

static NosMenu *menu;

// While something private is typed, ordinary screenshots and screen sharing do not see the box.
static void guard_field(void) {
    NSString *t = menu.field.stringValue.lowercaseString;
    panel.sharingType = [t containsString:@"private"] || [t containsString:@"="] ? NSWindowSharingNone : NSWindowSharingReadOnly;
}

// Pages turned with the arrow keys: the short answer first, details one key away.
@interface NosPages : NSView
@property(copy) NSArray<NSArray<NSString *> *> *all;
@property NSUInteger at;
@end
@implementation NosPages
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstResponder { return YES; }
- (BOOL)acceptsFirstMouse:(NSEvent *)e { (void)e; return YES; }
- (NSDictionary *)font { return @{NSFontAttributeName: [NSFont monospacedSystemFontOfSize:13 weight:NSFontWeightRegular], NSForegroundColorAttributeName: [NSColor colorWithWhite:0.95 alpha:1]}; }
- (CGFloat)height {
    CGFloat h = 0; // the same for every page, so turning does not make the box jump
    for (NSArray *p in self.all) h = MAX(h, [p[1] boundingRectWithSize:NSMakeSize(572, 2000) options:NSStringDrawingUsesLineFragmentOrigin attributes:self.font].size.height);
    return MIN(760, ceil(h) + 104);
}
- (NSRect)tab:(NSUInteger)i { CGFloat w = MIN(100, 572.0 / MAX(1u, self.all.count)); return NSMakeRect(24 + w * i, 16, w - 4, 26); }
- (void)turn:(NSInteger)by { self.at = (self.at + self.all.count + (NSUInteger)by) % self.all.count; [self setNeedsDisplay:YES]; }
- (void)keyDown:(NSEvent *)e {
    if (e.keyCode == kVK_RightArrow || (e.keyCode == kVK_Tab && !(e.modifierFlags & NSEventModifierFlagShift))) { [self turn:1]; return; }
    if (e.keyCode == kVK_LeftArrow || e.keyCode == kVK_Tab) { [self turn:-1]; return; }
    NSInteger n = e.charactersIgnoringModifiers.integerValue;
    if (n >= 1 && n <= (NSInteger)self.all.count) { self.at = (NSUInteger)n - 1; [self setNeedsDisplay:YES]; }
}
- (void)mouseDown:(NSEvent *)e {
    NSPoint p = [self convertPoint:e.locationInWindow fromView:nil];
    for (NSUInteger i = 0; i < self.all.count; i++) if (NSPointInRect(p, [self tab:i])) { self.at = i; [self setNeedsDisplay:YES]; }
}
- (void)copy:(id)x { (void)x; [board() clearContents]; [board() setString:self.all[self.at][1] forType:NSPasteboardTypeString]; }
- (void)drawRect:(NSRect)dirty {
    (void)dirty;
    [[NSColor colorWithWhite:0.09 alpha:0.98] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:self.bounds xRadius:18 yRadius:18] fill];
    NSMutableParagraphStyle *mid = [NSMutableParagraphStyle new];
    mid.alignment = NSTextAlignmentCenter;
    for (NSUInteger i = 0; i < self.all.count; i++) {
        NSRect t = [self tab:i];
        if (i == self.at) { [[NSColor colorWithWhite:1 alpha:0.16] setFill]; [[NSBezierPath bezierPathWithRoundedRect:t xRadius:8 yRadius:8] fill]; }
        [self.all[i][0] drawInRect:NSOffsetRect(t, 0, 4) withAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:13 weight:i == self.at ? NSFontWeightSemibold : NSFontWeightRegular],
            NSForegroundColorAttributeName: [NSColor colorWithWhite:1 alpha:i == self.at ? 1 : 0.6], NSParagraphStyleAttributeName: mid}];
    }
    [self.all[self.at][1] drawWithRect:NSMakeRect(24, 58, 572, self.bounds.size.height - 98) options:NSStringDrawingUsesLineFragmentOrigin attributes:self.font];
    [@"← → more      ⌘C copy      Esc close" drawInRect:NSMakeRect(24, self.bounds.size.height - 30, 572, 18) withAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:12],
        NSForegroundColorAttributeName: [NSColor colorWithWhite:1 alpha:0.55], NSParagraphStyleAttributeName: mid}];
}
@end

static NosPages *pages;

void nos_pages(const uint8_t *text, size_t n) {
    NSMutableArray *all = [NSMutableArray new];
    for (NSString *p in [str(text, n) componentsSeparatedByString:@"\x1e"]) {
        NSArray *part = [p componentsSeparatedByString:@"\x1f"];
        if (part.count == 2) [all addObject:part];
    }
    if (!all.count) return;
    if (!pages) pages = [[NosPages alloc] initWithFrame:NSMakeRect(0, 0, 620, 100)];
    bool same = panel.contentView == pages && pages.all.count == all.count && [pages.all[0][0] isEqual:all[0][0]];
    if (!same) pages.at = 0; // fresh numbers must not turn the page back
    pages.all = all;
    view.text = [str(text, n) stringByReplacingOccurrencesOfString:@"\x1f" withString:@": "];
    nos_sign(0);
    panel.sharingType = NSWindowSharingReadOnly;
    if (!same || panel.frame.size.height != pages.height) place(pages, pages.height);
    [pages setNeedsDisplay:YES];
    if (test_board || (same && panel.typing)) return;
    panel.ignoresMouseEvents = NO;
    panel.typing = YES;
    [panel makeKeyAndOrderFront:nil];
    [panel makeFirstResponder:pages];
}

static uint64_t gave_back; // when the keyboard went back to the other app

static void menu_close(void) {
    if (!panel.typing) return;
    gave_back = nos_now_ms();
    panel.typing = NO;
    menu.field.stringValue = @""; // what was typed does not stay behind
    [panel orderOut:nil]; // gives the keyboard back to the app being used
    panel.ignoresMouseEvents = YES;
}

static void fill_menu(NSString *rows) {
    NSMutableArray *all = [NSMutableArray new];
    for (NSString *row in [rows componentsSeparatedByString:@"\x1e"]) {
        NSArray *part = [row componentsSeparatedByString:@"\x1f"];
        if (part.count == 3) [all addObject:part];
    }
    menu.rows = all;
    menu.at = 0;
    NSMutableString *seen = [NSMutableString stringWithFormat:@"%@\n[%@]", menu.head, menu.field.stringValue];
    for (NSUInteger i = 0; i < all.count; i++) [seen appendFormat:@"\n%lu %@ | %@", (unsigned long)i + 1, all[i][0], all[i][1]];
    view.text = seen;
}

void nos_rows(const uint8_t *rows, size_t n) {
    if (panel.contentView != menu) return;
    fill_menu(str(rows, n));
    NSRect f = panel.frame; // the typing line stays where it is, only the bottom edge moves
    CGFloat h = menu.height;
    [panel setFrame:NSMakeRect(f.origin.x, NSMaxY(f) - h, f.size.width, h) display:YES];
    [menu setNeedsDisplay:YES];
}

void nos_menu(const uint8_t *head, size_t hn, const uint8_t *rows, size_t rn, const uint8_t *field, size_t fn, uint64_t take) {
    if (!menu) {
        menu = [[NosMenu alloc] initWithFrame:NSMakeRect(0, 0, 620, 100)];
        NSTextField *f = [[NSTextField alloc] initWithFrame:NSMakeRect(22, 40, 576, 30)];
        f.font = [NSFont systemFontOfSize:20];
        f.textColor = NSColor.whiteColor;
        f.bordered = NO;
        f.drawsBackground = NO;
        f.focusRingType = NSFocusRingTypeNone;
        f.usesSingleLineMode = YES;
        f.cell.scrollable = YES;
        f.placeholderAttributedString = [[NSAttributedString alloc] initWithString:@"What do you need?" attributes:@{NSFontAttributeName: f.font,
            NSForegroundColorAttributeName: [NSColor colorWithWhite:1 alpha:0.5]}];
        f.automaticTextCompletionEnabled = NO;
        f.delegate = menu;
        menu.field = f;
        [menu addSubview:f];
    }
    menu.head = str(head, hn);
    menu.field.stringValue = str(field, fn);
    fill_menu(str(rows, rn));
    if (take != 1) menu.at = -1; // listening picks nothing, and a finished task takes an arrow key first
    view.live = NO;
    if (take) nos_sign(0);
    guard_field();
    place(menu, menu.height);
    [menu setNeedsDisplay:YES];
    if (test_board) return;
    if (!take) { [panel orderFrontRegardless]; return; }
    panel.ignoresMouseEvents = NO;
    panel.typing = YES;
    [panel makeKeyAndOrderFront:nil];
    [panel makeFirstResponder:menu.field];
    menu.field.currentEditor.selectedRange = NSMakeRange(menu.field.stringValue.length, 0);
}


void nos_show(const uint8_t *text, size_t n, uint64_t live) {
    view.text = str(text, n);
    view.live = live != 0;
    nos_sign(0);
    menu_close();
    panel.sharingType = secret_view ? NSWindowSharingNone : NSWindowSharingReadOnly;
    place(view, [view heightForWidth:620]);
    [view setNeedsDisplay:YES];
    if (!test_board) [panel orderFrontRegardless];
}

static void private_forget(void);

void nos_hide(void) {
    nos_sign(0);
    menu_close();
    private_forget();
    [panel orderOut:nil];
    view.text = @"";
    pthread_mutex_lock(&lock);
    words = @"";
    pthread_mutex_unlock(&lock);
    if (escRef) { UnregisterEventHotKey(escRef); escRef = NULL; }
}

uint64_t nos_snapshot(const uint8_t *path, size_t n) {
    NSView *v = panel.contentView;
    NSBitmapImageRep *rep = [v bitmapImageRepForCachingDisplayInRect:v.bounds];
    if (!rep) return 1;
    [v cacheDisplayInRect:v.bounds toBitmapImageRep:rep];
    if (sign.state) { // the picture shows both windows as they sit on screen
        NSBitmapImageRep *top = [sign bitmapImageRepForCachingDisplayInRect:sign.bounds];
        [sign cacheDisplayInRect:sign.bounds toBitmapImageRep:top];
        NSImage *both = [[NSImage alloc] initWithSize:NSMakeSize(v.bounds.size.width, v.bounds.size.height + 60)];
        [both lockFocus];
        [[NSColor colorWithWhite:0.75 alpha:1] setFill];
        NSRectFill(NSMakeRect(0, 0, both.size.width, both.size.height));
        [rep drawInRect:v.bounds fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:NO hints:nil];
        [top drawInRect:NSMakeRect(both.size.width / 2 - 70, v.bounds.size.height - 8, 140, 60) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:NO hints:nil];
        [both unlockFocus];
        rep = [NSBitmapImageRep imageRepWithData:both.TIFFRepresentation];
    }
    return [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:str(path, n) atomically:YES] ? 0 : 1;
}

// ---- keys and events

static OSStatus on_key(EventHandlerCallRef next, EventRef e, void *ctx) {
    (void)next; (void)ctx;
    EventHotKeyID ident;
    if (GetEventParameter(e, kEventParamDirectObject, typeEventHotKeyID, NULL, sizeof ident, NULL, &ident) != noErr) return noErr;
    bool down = GetEventKind(e) == kEventHotKeyPressed;
    if (ident.id == 1) post(down ? EV_DOWN : EV_UP);
    if (ident.id == 2 && down) post(EV_ESC);
    if (ident.id >= 4 && down) post(EV_SHORTCUT + (int)ident.id - 4);
    if (ident.id == 3) post(down ? EV_DICTATE : EV_UP);
    return noErr;
}

static void wipe_copy(void);
// The icon in the menu bar: the way in when a shortcut is taken, and the way out.
@interface NosBar : NSObject
@end
@implementation NosBar
- (void)open:(id)x { (void)x; post(EV_OPEN); }
- (void)help:(id)x { (void)x; post(EV_HELP); }
- (void)login:(NSMenuItem *)x {
    SMAppService *me = SMAppService.mainAppService;
    if (me.status == SMAppServiceStatusEnabled) [me unregisterAndReturnError:nil]; else [me registerAndReturnError:nil];
    x.state = me.status == SMAppServiceStatusEnabled ? NSControlStateValueOn : NSControlStateValueOff;
}
- (void)quit:(id)x { (void)x; wipe_copy(); nos_private_close(); nos_stop(); exit(0); }
@end

static void menu_bar(void) {
    static NSStatusItem *item;
    static NosBar *bar;
    bar = [NosBar new];
    item = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    item.button.image = [NSImage imageWithSystemSymbolName:@"capsule.fill" accessibilityDescription:@"NudgeOS"];
    NSMenu *m = [NSMenu new];
    [m addItemWithTitle:@"Open the menu" action:@selector(open:) keyEquivalent:@""];
    [m addItemWithTitle:@"Help" action:@selector(help:) keyEquivalent:@""];
    [m addItem:NSMenuItem.separatorItem];
    NSMenuItem *at = [m addItemWithTitle:@"Start at login" action:@selector(login:) keyEquivalent:@""];
    at.state = SMAppService.mainAppService.status == SMAppServiceStatusEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    [m addItemWithTitle:@"Quit NudgeOS" action:@selector(quit:) keyEquivalent:@""];
    for (NSMenuItem *i in m.itemArray) i.target = bar;
    item.menu = m;
}

uint64_t nos_start(void) {
    queue = [NSMutableArray new];
    speech = dispatch_queue_create("nudgeos.speech", DISPATCH_QUEUE_SERIAL);
    [NSApplication sharedApplication];
    [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    [NSApp finishLaunching];
    panel = [[NosPanel alloc] initWithContentRect:NSMakeRect(0, 0, 620, 64)
                                       styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                                         backing:NSBackingStoreBuffered defer:NO];
    panel.level = NSStatusWindowLevel;
    panel.opaque = NO;
    panel.backgroundColor = NSColor.clearColor;
    panel.ignoresMouseEvents = YES;
    panel.hidesOnDeactivate = NO;
    panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary;
    view = [NosView new];
    view.text = @"";
    panel.contentView = view;
        [NSNotificationCenter.defaultCenter addObserverForName:NSWindowDidResignKeyNotification object:panel queue:nil usingBlock:^(NSNotification *n) {
            (void)n;
            if (panel.typing) post(EV_ESC); // clicked elsewhere
        }];
    EventTypeSpec kinds[] = {{kEventClassKeyboard, kEventHotKeyPressed}, {kEventClassKeyboard, kEventHotKeyReleased}};
    InstallApplicationEventHandler(on_key, 2, kinds, NULL, NULL);
    if (NSProcessInfo.processInfo.arguments.count == 1) menu_bar();
    return 0;
}

static int take(void) {
    pthread_mutex_lock(&lock);
    int ev = EV_TICK;
    if (queue.count) { ev = queue.firstObject.intValue; [queue removeObjectAtIndex:0]; }
    pthread_mutex_unlock(&lock);
    return ev;
}

uint64_t nos_next_event(uint64_t wait_ms) {
    @autoreleasepool {
        int ev = take();
        if (ev != EV_TICK) return (uint64_t)ev;
        NSDate *until = [NSDate dateWithTimeIntervalSinceNow:(sign.state ? MIN(wait_ms, 33) : wait_ms) / 1000.0];
        NSEvent *e;
        while ((e = [NSApp nextEventMatchingMask:NSEventMaskAny untilDate:until inMode:NSDefaultRunLoopMode dequeue:YES])) {
            [NSApp sendEvent:e];
            if ((ev = take()) != EV_TICK) break;
        }
        if (sign.state) [sign setNeedsDisplay:YES];
        return (uint64_t)ev;
    }
}

uint64_t nos_now_ms(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW) / 1000000; }

// ---- sound

static void add_samples(const float *p, size_t n) {
    float sum = 0;
    for (size_t i = 0; i < n; i++) sum += p[i] * p[i];
    pthread_mutex_lock(&lock);
    size_t room = MAX_SAMPLES - pcm_n, k = n < room ? n : room;
    if (recording) { memcpy(pcm + pcm_n, p, k * sizeof(float)); pcm_n += k; }
    level = n ? sqrtf(sum / n) : 0;
    pthread_mutex_unlock(&lock);
}

static void set_recording(bool on) {
    pthread_mutex_lock(&lock);
    recording = on;
    if (on) pcm_n = 0;
    level = 0;
    pthread_mutex_unlock(&lock);
}

static void convert(AVAudioConverter *conv, AVAudioPCMBuffer *in) {
    AVAudioFrameCount cap = (AVAudioFrameCount)(in.frameLength * (RATE / in.format.sampleRate)) + 64;
    AVAudioPCMBuffer *out = [[AVAudioPCMBuffer alloc] initWithPCMFormat:conv.outputFormat frameCapacity:cap];
    __block BOOL given = NO;
    NSError *err = nil;
    [conv convertToBuffer:out error:&err withInputFromBlock:^AVAudioBuffer *(AVAudioPacketCount c, AVAudioConverterInputStatus *st) {
        (void)c;
        *st = given ? AVAudioConverterInputStatus_NoDataNow : AVAudioConverterInputStatus_HaveData;
        given = YES;
        return *st == AVAudioConverterInputStatus_HaveData ? in : nil;
    }];
    if (!err && out.frameLength) add_samples(out.floatChannelData[0], out.frameLength);
}

static AVAudioFormat *mono16k(void) {
    return [[AVAudioFormat alloc] initWithCommonFormat:AVAudioPCMFormatFloat32 sampleRate:RATE channels:1 interleaved:NO];
}

uint64_t nos_mic_start(void) {
    AVAuthorizationStatus st = [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio];
    if (st == AVAuthorizationStatusNotDetermined)
        [AVCaptureDevice requestAccessForMediaType:AVMediaTypeAudio completionHandler:^(BOOL ok) { (void)ok; }];
    if (st != AVAuthorizationStatusAuthorized) return 1;
    engine = [AVAudioEngine new];
    AVAudioInputNode *in = engine.inputNode;
    AVAudioFormat *f = [in outputFormatForBus:0];
    if (f.sampleRate <= 0 || f.channelCount == 0) { engine = nil; return 2; }
    AVAudioConverter *conv = [[AVAudioConverter alloc] initFromFormat:f toFormat:mono16k()];
    if (!conv) { engine = nil; return 2; }
    set_recording(true);
    [in installTapOnBus:0 bufferSize:2048 format:f block:^(AVAudioPCMBuffer *b, AVAudioTime *t) { (void)t; convert(conv, b); }];
    NSError *err = nil;
    if (![engine startAndReturnError:&err]) {
        [in removeTapOnBus:0];
        set_recording(false);
        engine = nil;
        return 2;
    }
    return 0;
}

static void send_to_engine(void) {
    pthread_mutex_lock(&lock);
    size_t n = pcm_n;
    float *copy = n ? malloc(n * sizeof(float)) : NULL;
    if (copy) memcpy(copy, pcm, n * sizeof(float));
    memset(pcm, 0, sizeof pcm);
    pcm_n = 0;
    pthread_mutex_unlock(&lock);
    dispatch_async(speech, ^{
        NSString *got = @"";
        if (copy && n >= MIN_SAMPLES && session) {
            struct transcribe_run_params rp;
            transcribe_run_params_init(&rp);
            if (session && transcribe_run(session, copy, (int)n, &rp) == TRANSCRIBE_OK)
                got = [NSString stringWithUTF8String:transcribe_full_text(session) ?: ""] ?: @"";
        }
        if (copy) { memset(copy, 0, n * sizeof(float)); free(copy); }
        got = [got stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        pthread_mutex_lock(&lock);
        words = got;
        pthread_mutex_unlock(&lock);
        post(got.length ? EV_TEXT : EV_NO_TEXT);
    });
}

void nos_mic_stop(uint64_t keep) {
    if (engine) {
        [engine.inputNode removeTapOnBus:0];
        [engine stop];
        engine = nil;
    }
    set_recording(false);
    if (keep) { send_to_engine(); return; }
    pthread_mutex_lock(&lock);
    memset(pcm, 0, sizeof pcm);
    pcm_n = 0;
    pthread_mutex_unlock(&lock);
}

uint64_t nos_play_file(const uint8_t *path, size_t n) {
    NSError *err = nil;
    AVAudioFile *file = [[AVAudioFile alloc] initForReading:[NSURL fileURLWithPath:str(path, n)] error:&err];
    if (!file) return 1;
    AVAudioPCMBuffer *b = [[AVAudioPCMBuffer alloc] initWithPCMFormat:file.processingFormat frameCapacity:(AVAudioFrameCount)file.length];
    if (![file readIntoBuffer:b error:&err]) return 1;
    set_recording(true);
    convert([[AVAudioConverter alloc] initFromFormat:file.processingFormat toFormat:mono16k()], b);
    return 0;
}

static uint64_t give(NSString *s, uint8_t *out, size_t cap) {
    NSData *d = [s dataUsingEncoding:NSUTF8StringEncoding];
    size_t n = d.length < cap ? d.length : cap;
    while (n < d.length && n && (((const uint8_t *)d.bytes)[n] & 0xC0) == 0x80) n--;
    memcpy(out, d.bytes, n);
    return n;
}

uint64_t nos_text(uint8_t *out, size_t cap) {
    pthread_mutex_lock(&lock);
    NSString *s = words;
    pthread_mutex_unlock(&lock);
    return give(s, out, cap);
}

uint64_t nos_answer(uint8_t *out, size_t cap) {
    pthread_mutex_lock(&lock);
    NSString *s = answer;
    answer = @"";
    pthread_mutex_unlock(&lock);
    return give(s, out, cap);
}

uint64_t nos_shown(uint8_t *out, size_t cap) { return give(view.text, out, cap); }

uint64_t nos_typed(uint8_t *out, size_t cap) { return give(menu.field.stringValue, out, cap); }

uint64_t nos_chosen(uint8_t *out, size_t cap, uint64_t *row) {
    *row = picked_row;
    uint64_t n = give(picked, out, cap);
    picked = @"";
    return n;
}

void nos_test_pick(uint64_t row, const uint8_t *text, size_t n) {
    picked_row = row;
    picked = row ? @"" : str(text, n);
    post(EV_CHOSEN);
}

static NSInteger secret_copy = -1;

static void wipe_copy(void) {
    if (secret_copy >= 0 && board().changeCount == secret_copy) [board() clearContents];
    secret_copy = -1;
}

void nos_copy_secret(const uint8_t *text, size_t n) {
    NSPasteboard *pb = board();
    [pb prepareForNewContentsWithOptions:NSPasteboardContentsCurrentHostOnly]; // never to the person's other devices
    [pb setString:@"" forType:@"org.nspasteboard.ConcealedType"]; // marked before the value is there
    [pb setString:str(text, n) forType:NSPasteboardTypeString];
    NSInteger mine = secret_copy = pb.changeCount;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 60 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ if (secret_copy == mine) wipe_copy(); });
    static dispatch_source_t term;
    if (term) return;
    // Quitting early wipes it too.
    [NSNotificationCenter.defaultCenter addObserverForName:NSApplicationWillTerminateNotification object:nil queue:nil usingBlock:^(NSNotification *x) { (void)x; wipe_copy(); }];
    signal(SIGTERM, SIG_IGN);
    term = dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL, SIGTERM, 0, dispatch_get_main_queue());
    dispatch_source_set_event_handler(term, ^{ wipe_copy(); fetch_stop(); exit(0); });
    dispatch_resume(term);
}

uint64_t nos_hour(void) {
    time_t now = time(NULL);
    struct tm t;
    localtime_r(&now, &t);
    return (uint64_t)t.tm_hour;
}

uint64_t nos_there(void) {
    NSDictionary *s = CFBridgingRelease(CGSessionCopyCurrentDictionary());
    if (!s || [s[@"CGSSessionScreenIsLocked"] boolValue]) return 0;
    return CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateHIDSystemState, kCGAnyInputEventType) < 60;
}

// ---- other programs

static NSString *home(void) { return NSProcessInfo.processInfo.environment[@"HOME"] ?: NSHomeDirectory(); }

static NSString *find_program(NSString *name) {
    NSMutableArray *dirs = [@[[home() stringByAppendingString:@"/.local/bin"], @"/opt/homebrew/bin", @"/usr/local/bin"] mutableCopy];
    for (NSString *d in @[@"/.bun/bin", @"/.volta/bin", @"/.npm-global/bin"]) [dirs addObject:[home() stringByAppendingString:d]];
    NSString *nvm = [home() stringByAppendingString:@"/.nvm/versions/node"];
    NSArray *nodes = [[NSFileManager.defaultManager contentsOfDirectoryAtPath:nvm error:nil] sortedArrayUsingComparator:^(NSString *a, NSString *b) { return [b compare:a options:NSNumericSearch]; }];
    for (NSString *v in nodes) [dirs addObject:[NSString stringWithFormat:@"%@/%@/bin", nvm, v]];
    for (NSString *dir in dirs) {
        NSString *p = [dir stringByAppendingPathComponent:name];
        if ([NSFileManager.defaultManager isExecutableFileAtPath:p]) return p;
    }
    return nil;
}

static NSString *clean(id v) {
    NSString *s = [v isKindOfClass:NSString.class] ? v : [v isKindOfClass:NSNumber.class] ? [v stringValue] : @"";
    s = [[s componentsSeparatedByCharactersInSet:NSCharacterSet.controlCharacterSet] componentsJoinedByString:@" "];
    return s.length > 80 ? [s substringToIndex:80] : s;
}

// The plain facts out of what the GoRun and Strava tools themselves answered. What the model says is ignored.
static NSString *fitness_facts(NSString *raw) {
    NSMutableString *out = [NSMutableString new];
    NSMutableDictionary *names = [NSMutableDictionary new];
    for (NSString *line in [raw componentsSeparatedByString:@"\n"]) {
        NSDictionary *d = [NSJSONSerialization JSONObjectWithData:[line dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil];
        if (![d isKindOfClass:NSDictionary.class] || ![d[@"message"] isKindOfClass:NSDictionary.class]) continue;
        NSArray *parts = d[@"message"][@"content"];
        if (![parts isKindOfClass:NSArray.class]) continue;
        for (NSDictionary *p in parts) {
            if (![p isKindOfClass:NSDictionary.class]) continue;
            if ([p[@"type"] isEqual:@"tool_use"]) {
                names[clean(p[@"id"])] = clean(p[@"name"]);
                NSDictionary *in = p[@"input"];
                if ([in isKindOfClass:NSDictionary.class] && [clean(p[@"name"]) hasSuffix:@"list_activities"] && !in[@"after"] && clean(in[@"range_start"]).length >= 10)
                    names[[clean(p[@"id"]) stringByAppendingString:@"/from"]] = [clean(in[@"range_start"]) substringToIndex:10];
                continue;
            }
            if (![p[@"type"] isEqual:@"tool_result"] || [p[@"is_error"] boolValue]) continue;
            NSString *text = @"", *who = names[clean(p[@"tool_use_id"])] ?: @"";
            if ([p[@"content"] isKindOfClass:NSString.class]) text = p[@"content"];
            else if ([p[@"content"] isKindOfClass:NSArray.class])
                for (NSDictionary *t in p[@"content"]) if ([t isKindOfClass:NSDictionary.class] && [t[@"text"] isKindOfClass:NSString.class]) text = [text stringByAppendingString:t[@"text"]];
            NSDictionary *j = [NSJSONSerialization JSONObjectWithData:[text dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil];
            if (![j isKindOfClass:NSDictionary.class]) continue;
            if ([who hasSuffix:@"get_challenge"] && [j[@"sportTypes"] isKindOfClass:NSArray.class]) {
                NSMutableArray *kinds = [NSMutableArray new];
                for (id k in j[@"sportTypes"]) [kinds addObject:clean(k)];
                [out appendFormat:@"C\t%@\t%@\t%@\t%@\t%@\t%@\t%@\t%@\t%@\n", clean(j[@"id"]), clean(j[@"title"]), clean(j[@"goalValue"]), clean(j[@"goalUnit"]),
                    clean(j[@"goalType"]), clean(j[@"startDate"]), clean(j[@"endDate"]), clean(j[@"mode"]), [kinds componentsJoinedByString:@","]];
            }
            if ([who hasSuffix:@"list_activities"] && [j[@"activities"] isKindOfClass:NSArray.class]) {
                NSString *from = names[[clean(p[@"tool_use_id"]) stringByAppendingString:@"/from"]];
                if (from) [out appendFormat:@"R\t%@\n", from];
                NSRange more = [out rangeOfString:@"M\n" options:NSBackwardsSearch | NSAnchoredSearch];
                if (more.length) [out deleteCharactersInRange:more];
                for (NSDictionary *a in j[@"activities"]) {
                    if (![a isKindOfClass:NSDictionary.class] || ![a[@"summary"] isKindOfClass:NSDictionary.class]) continue;
                    NSString *day = clean(a[@"start_local"]);
                    id m = a[@"summary"][@"distance"];
                    if (day.length < 10 || ![m isKindOfClass:NSNumber.class]) continue;
                    [out appendFormat:@"A\t%@\t%@\t%@\t%lld\n", clean(a[@"id"]), [day substringToIndex:10], clean(a[@"sport_type"]), (long long)[m doubleValue]];
                }
                if ([j[@"has_next_page"] boolValue]) [out appendString:@"M\n"]; // taken back when the next page arrives
            }
        }
    }
    return out;
}

uint64_t nos_tool(const uint8_t *name, size_t nn, const uint8_t *args, size_t an, const uint8_t *in, size_t il, const uint8_t *folder, size_t fl) {
    NSString *n = str(name, nn), *path = find_program(n), *other = str(folder, fl);
    if (!path) return 1;
    NSArray *list = [str(args, an) componentsSeparatedByString:@"\x1e"];
    NSData *input = [NSData dataWithBytes:in length:il];
    bool facts = [list containsObject:@"stream-json"];
    pthread_mutex_lock(&lock);
    uint64_t mine = ++job;
    [queue removeObject:@(EV_ANSWER)];
    [queue removeObject:@(EV_NO_ANSWER)];
    pthread_mutex_unlock(&lock);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        char dir[] = "/private/tmp/nudgeos-tool.XXXXXX";
        NSString *got = nil;
        if (mkdtemp(dir)) {
            NSTask *t = [NSTask new];
            t.executableURL = [NSURL fileURLWithPath:path];
            t.arguments = list;
            t.currentDirectoryURL = [NSURL fileURLWithPath:@(dir)];
            // Only what a program needs to find itself and its own sign-in: nothing else from our environment.
            NSMutableDictionary *env = [@{@"HOME": home(), @"USER": NSUserName(), @"TMPDIR": NSTemporaryDirectory(), @"LANG": @"en_US.UTF-8",
                @"PATH": [NSString stringWithFormat:@"%@:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin", path.stringByDeletingLastPathComponent]} mutableCopy];
            if (other.length) env[[n isEqual:@"codex"] ? @"CODEX_HOME" : @"CLAUDE_CONFIG_DIR"] = other;
            if (facts) { env[@"ENABLE_CLAUDEAI_MCP_SERVERS"] = @"true"; env[@"MCP_CONNECTION_NONBLOCKING"] = @"0"; } // Strava comes with the Claude account
            t.environment = env;
            NSPipe *to = [NSPipe pipe], *from = [NSPipe pipe];
            t.standardInput = to;
            t.standardOutput = from;
            t.standardError = NSFileHandle.fileHandleWithNullDevice;
            if ([t launchAndReturnError:nil]) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 55 * NSEC_PER_SEC), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{ if (t.running) [t terminate]; });
                fcntl(to.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1);
                [to.fileHandleForWriting writeData:input error:nil];
                [to.fileHandleForWriting closeFile];
                NSData *d = [from.fileHandleForReading readDataToEndOfFile];
                [t waitUntilExit];
                if (t.terminationStatus == 0) got = [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];
            }
            [NSFileManager.defaultManager removeItemAtPath:@(dir) error:nil];
        }
        if (facts && got) got = fitness_facts(got);
        got = [got stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        pthread_mutex_lock(&lock);
        bool old = mine != job;
        if (!old) answer = got ?: @"";
        pthread_mutex_unlock(&lock);
        if (!old) post(got.length ? EV_ANSWER : EV_NO_ANSWER);
    });
    return 0;
}

uint64_t nos_codex_limits(const uint8_t *folder, size_t fl, uint8_t *out, size_t cap) {
    NSString *dir = fl ? str(folder, fl) : [home() stringByAppendingString:@"/.codex"];
    dir = [dir stringByAppendingString:@"/sessions"];
    NSString *newest = nil; // names start with the date, so the last name is the newest
    for (NSString *p in [NSFileManager.defaultManager enumeratorAtPath:dir])
        if ([p hasSuffix:@".jsonl"] && (!newest || [p compare:newest] == NSOrderedDescending)) newest = p;
    if (!newest) return 0;
    NSString *all = [NSString stringWithContentsOfFile:[dir stringByAppendingPathComponent:newest] encoding:NSUTF8StringEncoding error:nil];
    for (NSString *line in [all componentsSeparatedByString:@"\n"].reverseObjectEnumerator)
        if ([line containsString:@"\"rate_limits\""] && [line containsString:@"\"secondary\""]) {
            NSData *d = [line dataUsingEncoding:NSUTF8StringEncoding];
            NSDictionary *j = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
            if (![j isKindOfClass:NSDictionary.class] || ![j[@"payload"] isKindOfClass:NSDictionary.class]) continue;
            NSDictionary *r = j[@"payload"][@"rate_limits"];
            if (![r isKindOfClass:NSDictionary.class] || ![r[@"primary"] isKindOfClass:NSDictionary.class] || ![r[@"secondary"] isKindOfClass:NSDictionary.class]) continue;
            // Only the numbers leave this function, never the chat around them.
            return give([NSString stringWithFormat:@"\"timestamp\":\"%@\" \"used_percent\": %d \"secondary\" \"used_percent\": %d", j[@"timestamp"],
                [r[@"primary"][@"used_percent"] intValue], [r[@"secondary"][@"used_percent"] intValue]], out, cap);
        }
    return 0;
}

uint64_t nos_hotkey(uint64_t i, uint64_t mods, const uint8_t *letter, size_t n) {
    static EventHotKeyRef refs[8];
    static const UInt32 codes[] = {kVK_ANSI_A, kVK_ANSI_B, kVK_ANSI_C, kVK_ANSI_D, kVK_ANSI_E, kVK_ANSI_F, kVK_ANSI_G, kVK_ANSI_H, kVK_ANSI_I, kVK_ANSI_J, kVK_ANSI_K, kVK_ANSI_L, kVK_ANSI_M,
        kVK_ANSI_N, kVK_ANSI_O, kVK_ANSI_P, kVK_ANSI_Q, kVK_ANSI_R, kVK_ANSI_S, kVK_ANSI_T, kVK_ANSI_U, kVK_ANSI_V, kVK_ANSI_W, kVK_ANSI_X, kVK_ANSI_Y, kVK_ANSI_Z};
    bool space = n == 5 && memcmp(letter, "Space", 5) == 0;
    if (i >= 8 || (!space && (n != 1 || *letter < 'A' || *letter > 'Z'))) return 1;
    if (test_board) return 0;
    if (refs[i]) { UnregisterEventHotKey(refs[i]); refs[i] = NULL; }
    UInt32 m = (mods & 1 ? controlKey : 0) | (mods & 2 ? optionKey : 0) | (mods & 4 ? shiftKey : 0) | (mods & 8 ? cmdKey : 0);
    EventHotKeyID one = {'NOSA', i == 5 ? 1 : i == 6 ? 3 : 4 + (UInt32)i}; // same order as KEYS in usage.blood
    return RegisterEventHotKey(space ? kVK_Space : codes[*letter - 'A'], m, one, GetApplicationEventTarget(), i == 5 ? kEventHotKeyExclusive : 0, &refs[i]) == noErr ? 0 : 1;
}

// ---- AI usage, counted by ccusage (MIT, github.com/ccusage/ccusage) from the AI tools' own files on this Mac.
// It runs without any internet access and may not write files.

static NSDictionary *ccusage(NSArray *args, NSString *folders) {
    NSTask *t = [NSTask new];
    t.executableURL = [NSURL fileURLWithPath:@"/usr/bin/sandbox-exec"];
    NSString *prog = [NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:@"Contents/Helpers/ccusage/ccusage"];
    t.arguments = [@[@"-p", @"(version 1)(allow default)(deny network*)(deny file-write*)(allow file-write-data (literal \"/dev/null\"))", prog] arrayByAddingObjectsFromArray:[args arrayByAddingObjectsFromArray:@[@"--offline", @"--json"]]];
    NSMutableDictionary *env = [@{@"HOME": home(), @"USER": NSUserName(), @"PATH": @"/usr/bin:/bin", @"LANG": @"en_US.UTF-8"} mutableCopy];
    if (folders.length) env[@"CLAUDE_CONFIG_DIR"] = folders;
    t.environment = env;
    NSPipe *from = [NSPipe pipe];
    t.standardInput = NSFileHandle.fileHandleWithNullDevice;
    t.standardOutput = from;
    t.standardError = NSFileHandle.fileHandleWithNullDevice;
    if (![t launchAndReturnError:nil]) return nil;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 40 * NSEC_PER_SEC), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{ if (t.running) [t terminate]; });
    NSData *d = [from.fileHandleForReading readDataToEndOfFile];
    [t waitUntilExit];
    id j = d.length ? [NSJSONSerialization JSONObjectWithData:d options:0 error:nil] : nil;
    return [j isKindOfClass:NSDictionary.class] ? j : nil;
}

static double num(id d, NSString *a, NSString *b) {
    if (![d isKindOfClass:NSDictionary.class]) return 0;
    id v = d[a] ?: (b ? d[b] : nil);
    return [v isKindOfClass:NSNumber.class] ? [v doubleValue] : 0;
}

static NSArray *list_of(id d, NSString *k) {
    id v = [d isKindOfClass:NSDictionary.class] ? d[k] : nil;
    return [v isKindOfClass:NSArray.class] ? v : @[];
}

static void add_to(NSMutableDictionary *all, NSString *name, double tokens, double cost) {
    NSArray *old = all[name] ?: @[@0, @0];
    all[name] = @[@([old[0] doubleValue] + tokens), @([old[1] doubleValue] + cost)];
}

static NSString *short_project(NSString *p) {
    NSString *mine = [[home() stringByReplacingOccurrencesOfString:@"/" withString:@"-"] stringByAppendingString:@"-"];
    if ([p hasPrefix:mine]) p = [p substringFromIndex:mine.length];
    NSRange scratch = [p rangeOfString:@"-scratch-" options:NSBackwardsSearch];
    if (scratch.length) p = [@"no folder, " stringByAppendingString:[p substringFromIndex:NSMaxRange(scratch)]];
    for (NSString *lead in @[@"projects-", @"code-", @"Documents-"]) if ([p hasPrefix:lead] && p.length > lead.length) p = [p substringFromIndex:lead.length];
    return clean(p.length ? p : @"home folder");
}

void nos_usage_facts(const uint8_t *text, size_t n) {
    NSString *folders = str(text, n);
    pthread_mutex_lock(&lock);
    uint64_t mine = ++job;
    [queue removeObject:@(EV_ANSWER)];
    [queue removeObject:@(EV_NO_ANSWER)];
    pthread_mutex_unlock(&lock);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSDateFormatter *f = [NSDateFormatter new];
        f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
        NSString *(^day)(int, NSString *) = ^(int ago, NSString *how) { f.dateFormat = how; return [f stringFromDate:[NSCalendar.currentCalendar dateByAddingUnit:NSCalendarUnitDay value:-ago toDate:NSDate.date options:0]]; };
        NSString *today = day(0, @"yyyyMMdd"), *week = day(6, @"yyyyMMdd"), *month = day(29, @"yyyyMMdd"), *weekDash = day(6, @"yyyy-MM-dd"), *todayDash = day(0, @"yyyy-MM-dd");
        NSArray *apps = @[@"claude", @"codex", @"opencode", @"gemini", @"copilot", @"amp", @"goose", @"qwen", @"cline"];
        NSMutableArray *jobs = [@[@[@"daily", @"--since", month], @[@"weekly", @"--since", day(62, @"yyyyMMdd")], @[@"claude", @"daily", @"--instances", @"--since", week], @[@"blocks", @"--session-length", @"1", @"--since", today]] mutableCopy];
        for (NSString *a in apps) [jobs addObject:@[a, @"daily", @"--since", month]];
        NSMutableArray *got = [NSMutableArray new];
        for (NSUInteger i = 0; i < jobs.count; i++) [got addObject:NSNull.null];
        dispatch_apply(jobs.count, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^(size_t i) {
            id r = ccusage(jobs[i], folders);
            @synchronized(got) { if (r) got[i] = r; }
        });
        NSMutableString *out = [NSMutableString new];
        void (^line)(NSString *, NSString *, double, double) = ^(NSString *k, NSString *name, double tokens, double cost) { if (tokens > 0) [out appendFormat:@"%@\t%@\t%.0f\t%.0f\n", k, clean(name), tokens, cost * 100]; };
        NSMutableDictionary *models = [NSMutableDictionary new];
        for (id d in list_of(got[0], @"daily")) {
            line(@"D", clean(d[@"period"]), num(d, @"totalTokens", nil), num(d, @"totalCost", @"costUSD"));
            if ([clean(d[@"period"]) compare:weekDash] == NSOrderedAscending) continue;
            for (id m in list_of(d, @"modelBreakdowns"))
                add_to(models, clean(m[@"modelName"]), num(m, @"inputTokens", nil) + num(m, @"outputTokens", nil) + num(m, @"cacheCreationTokens", nil) + num(m, @"cacheReadTokens", nil), num(m, @"cost", nil));
        }
        for (id w in list_of(got[1], @"weekly")) line(@"W", clean(w[@"period"]), num(w, @"totalTokens", nil), num(w, @"totalCost", @"costUSD"));
        for (NSString *k in models) line(@"M", k, [models[k][0] doubleValue], [models[k][1] doubleValue]);
        id projects = [got[2] isKindOfClass:NSDictionary.class] ? got[2][@"projects"] : nil;
        if ([projects isKindOfClass:NSDictionary.class]) {
            NSMutableDictionary *sum = [NSMutableDictionary new];
            for (NSString *p in projects) for (id d in list_of(projects, p)) add_to(sum, short_project(p), num(d, @"totalTokens", nil), num(d, @"totalCost", nil));
            for (NSString *k in sum) line(@"P", k, [sum[k][0] doubleValue], [sum[k][1] doubleValue]);
        }
        NSISO8601DateFormatter *iso = [NSISO8601DateFormatter new];
        iso.formatOptions = NSISO8601DateFormatWithInternetDateTime | NSISO8601DateFormatWithFractionalSeconds;
        for (id b in list_of(got[3], @"blocks")) {
            NSDate *at = [iso dateFromString:clean(b[@"startTime"])];
            if (!at || [b[@"isGap"] boolValue]) continue;
            f.dateFormat = @"yyyy-MM-dd";
            if (![[f stringFromDate:at] isEqual:todayDash]) continue;
            f.dateFormat = @"HH:mm";
            line(@"H", [f stringFromDate:at], num(b, @"totalTokens", nil), num(b, @"costUSD", nil));
        }
        for (NSUInteger i = 0; i < apps.count; i++) {
            id t = [got[4 + i] isKindOfClass:NSDictionary.class] ? got[4 + i][@"totals"] : nil;
            line(@"A", apps[i], num(t, @"totalTokens", nil), num(t, @"totalCost", @"costUSD"));
        }
        pthread_mutex_lock(&lock);
        bool old = mine != job;
        if (!old) answer = [out copy];
        pthread_mutex_unlock(&lock);
        if (!old) post(out.length ? EV_ANSWER : EV_NO_ANSWER);
    });
}

// ---- typing for the person

static pid_t app_at_start;

void nos_mark_app(void) { app_at_start = NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier; }

static bool keys_up(void) {
    // A held key would turn what we send into another shortcut.
    CGEventFlags held = kCGEventFlagMaskControl | kCGEventFlagMaskShift | kCGEventFlagMaskCommand | kCGEventFlagMaskAlternate;
    for (int i = 0; i < 150 && (CGEventSourceFlagsState(kCGEventSourceStateHIDSystemState) & held); i++) usleep(10000);
    return !(CGEventSourceFlagsState(kCGEventSourceStateHIDSystemState) & held);
}

static void command(CGKeyCode key) {
    CGEventSourceRef src = CGEventSourceCreate(kCGEventSourceStatePrivate);
    for (int down = 1; down >= 0; down--) {
        CGEventRef e = CGEventCreateKeyboardEvent(src, key, down);
        CGEventSetFlags(e, kCGEventFlagMaskCommand);
        CGEventPost(kCGHIDEventTap, e);
        CFRelease(e);
    }
    CFRelease(src);
}

static NSArray *keep_board(void) {
    NSMutableArray *all = [NSMutableArray new];
    for (NSPasteboardItem *i in NSPasteboard.generalPasteboard.pasteboardItems) {
        NSPasteboardItem *copy = [NSPasteboardItem new];
        for (NSPasteboardType t in i.types) { NSData *d = [i dataForType:t]; if (d) [copy setData:d forType:t]; }
        [all addObject:copy];
    }
    return all;
}

static void give_board(NSArray *kept, bool was_secret) {
    NSPasteboard *pb = NSPasteboard.generalPasteboard;
    if (was_secret) [pb prepareForNewContentsWithOptions:NSPasteboardContentsCurrentHostOnly]; else [pb clearContents];
    if (kept.count) [pb writeObjects:kept];
    if (was_secret) secret_copy = pb.changeCount; // still wiped on quit
}

static NSString *selected(void) {
    // Asking the app is quiet and leaves the clipboard alone.
    AXUIElementRef all = AXUIElementCreateSystemWide();
    CFTypeRef el = NULL, got = NULL;
    AXUIElementSetMessagingTimeout(all, 0.5);
    if (AXUIElementCopyAttributeValue(all, kAXFocusedUIElementAttribute, &el) == kAXErrorSuccess && el)
        AXUIElementCopyAttributeValue(el, kAXSelectedTextAttribute, &got);
    CFRelease(all);
    if (el) CFRelease(el);
    id text = CFBridgingRelease(got);
    if ([text isKindOfClass:NSString.class] && [text length]) return text;
    // Some apps do not tell. Then copy like a person would, and put the clipboard back.
    NSPasteboard *pb = NSPasteboard.generalPasteboard;
    bool was_secret = secret_copy >= 0 && pb.changeCount == secret_copy;
    NSArray *kept = keep_board();
    NSInteger before = pb.changeCount;
    command(kVK_ANSI_C);
    for (int i = 0; i < 40 && pb.changeCount == before; i++) usleep(10000);
    if (pb.changeCount == before) return nil;
    usleep(20000);
    NSString *s = [pb stringForType:NSPasteboardTypeString];
    // Code editors copy the whole line when nothing is selected. That is not a selection.
    NSData *code = [pb dataForType:@"org.chromium.web-custom-data"] ?: [pb dataForType:@"vscode-editor-data"];
    NSString *about = code ? ([[NSString alloc] initWithData:code encoding:NSUTF16LittleEndianStringEncoding] ?: [[NSString alloc] initWithData:code encoding:NSUTF8StringEncoding]) : @"";
    give_board(kept, was_secret);
    return [about containsString:@"\"isFromEmptySelection\":true"] ? nil : s;
}

static NSString *grabbed;

static uint64_t may_touch(void) {
    if (!AXIsProcessTrusted()) {
        AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)@{(__bridge NSString *)kAXTrustedCheckOptionPrompt: @YES});
        return 1;
    }
    if (IsSecureEventInputEnabled()) return 2;
    return keys_up() ? 0 : 3;
}

uint64_t nos_selection(uint8_t *out, size_t cap, uint64_t *size) {
    *size = 0;
    if (test_board) { grabbed = NSProcessInfo.processInfo.environment[@"NUDGEOS_TEST_SELECTED"]; if (!grabbed.length) return 3; *size = give(grabbed, out, cap); return 0; }
    while (gave_back && nos_now_ms() < gave_back + 200) usleep(10000); // the app needs a moment to get the keyboard back
    uint64_t no = may_touch();
    if (no) return no;
    grabbed = selected();
    if (![grabbed stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length) return 3;
    app_at_start = NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier;
    *size = [grabbed lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
    if (*size <= cap) give(grabbed, out, cap);
    return 0;
}

// Text on a web page or in a PDF can be selected but not changed, and a terminal would run pasted lines.
static bool can_replace(NSString *whole) {
    NSString *app = NSWorkspace.sharedWorkspace.frontmostApplication.bundleIdentifier.lowercaseString ?: @"";
    for (NSString *t in @[@"terminal", @"iterm", @"ghostty", @"kitty", @"warp", @"cmux", @"alacritty", @"wezterm"]) if ([app containsString:t] && [whole containsString:@"\n"]) return false;
    AXUIElementRef all = AXUIElementCreateSystemWide();
    CFTypeRef at = NULL, role = NULL;
    bool yes = true; // an app that tells nothing gets the benefit of the doubt
    if (AXUIElementCopyAttributeValue(all, kAXFocusedUIElementAttribute, &at) == kAXErrorSuccess && at) {
        if (AXUIElementCopyAttributeValue((AXUIElementRef)at, kAXRoleAttribute, &role) == kAXErrorSuccess && role) {
            NSString *r = (__bridge_transfer NSString *)role;
            if ([r isEqual:@"AXWebArea"] || [r isEqual:@"AXStaticText"]) yes = false;
        }
        CFRelease(at);
    }
    CFRelease(all);
    return yes;
}

uint64_t nos_replace(const uint8_t *text, size_t n) {
    if (test_board) { nos_copy(text, n); return 0; }
    uint64_t no = may_touch();
    if (no) return no;
    if (NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier != app_at_start) return 3;
    // Look again: the person may have clicked somewhere else meanwhile, and pasting there would be a mess.
    if (![selected() isEqual:grabbed]) return 3;
    // Spaces and line breaks around the selection stay as they were.
    NSCharacterSet *blank = NSCharacterSet.whitespaceAndNewlineCharacterSet;
    NSUInteger a = 0, b = grabbed.length;
    while (a < b && [blank characterIsMember:[grabbed characterAtIndex:a]]) a++;
    while (b > a && [blank characterIsMember:[grabbed characterAtIndex:b - 1]]) b--;
    NSString *whole = [NSString stringWithFormat:@"%@%@%@", [grabbed substringToIndex:a], [str(text, n) stringByTrimmingCharactersInSet:blank], [grabbed substringFromIndex:b]];
    if (!can_replace(whole)) return 4;
    NSPasteboard *pb = NSPasteboard.generalPasteboard;
    bool was_secret = secret_copy >= 0 && pb.changeCount == secret_copy;
    NSArray *kept = keep_board();
    [pb prepareForNewContentsWithOptions:NSPasteboardContentsCurrentHostOnly];
    [pb setString:@"" forType:@"org.nspasteboard.TransientType"]; // clipboard managers skip it
    [pb setString:whole forType:NSPasteboardTypeString];
    NSInteger mine = pb.changeCount;
    command(kVK_ANSI_V);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 700 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ if (pb.changeCount == mine) give_board(kept, was_secret); });
    return 0;
}

uint64_t nos_type(const uint8_t *text, size_t n) {
    NSString *s = str(text, n);
    if (test_board) { nos_copy(text, n); return 0; }
    if (!AXIsProcessTrusted()) {
        AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)@{(__bridge NSString *)kAXTrustedCheckOptionPrompt: @YES});
        return 1;
    }
    if (IsSecureEventInputEnabled()) return 2;
    if (NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier != app_at_start) return 3;
    // Control or Shift still held would turn letters into shortcuts.
    CGEventFlags held = kCGEventFlagMaskControl | kCGEventFlagMaskShift | kCGEventFlagMaskCommand | kCGEventFlagMaskAlternate;
    for (int i = 0; i < 100 && (CGEventSourceFlagsState(kCGEventSourceStateHIDSystemState) & held); i++) usleep(10000);
    if (CGEventSourceFlagsState(kCGEventSourceStateHIDSystemState) & held) return 3;
    CGEventSourceRef src = CGEventSourceCreate(kCGEventSourceStatePrivate);
    for (NSUInteger at = 0; at < s.length;) {
        // Whole characters only: half an emoji or a Hindi letter without its sign would come out wrong.
        NSUInteger end = MIN(at + 16, s.length);
        if (end < s.length) {
            NSUInteger start = [s rangeOfComposedCharacterSequenceAtIndex:end].location;
            end = start > at ? start : NSMaxRange([s rangeOfComposedCharacterSequenceAtIndex:at]);
        }
        unichar part[64];
        NSUInteger k = MIN(end - at, 64u);
        [s getCharacters:part range:NSMakeRange(at, k)];
        for (int down = 1; down >= 0; down--) {
            CGEventRef e = CGEventCreateKeyboardEvent(src, 0, down);
            CGEventSetFlags(e, 0);
            CGEventKeyboardSetUnicodeString(e, k, part);
            CGEventPost(kCGHIDEventTap, e);
            CFRelease(e);
        }
        at += k;
        usleep(4000);
    }
    CFRelease(src);
    return 0;
}

// ---- the person's own files

uint64_t nos_read_file(const uint8_t *path, size_t pn, uint8_t *out, size_t cap, uint64_t *size) {
    NSString *p = str(path, pn);
    *size = 0;
    if (![NSFileManager.defaultManager fileExistsAtPath:p]) return 0;
    NSData *d = [NSData dataWithContentsOfFile:p];
    if (!d || d.length > cap) return 1;
    memcpy(out, d.bytes, d.length);
    *size = d.length;
    return 0;
}

uint64_t nos_write_file(const uint8_t *path, size_t pn, const uint8_t *text, size_t tn) {
    NSString *p = str(path, pn);
    NSFileManager *fm = NSFileManager.defaultManager;
    if (![fm createDirectoryAtPath:p.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil]) return 1;
    // Written beside it, readable by this user only, then moved into place in one step.
    NSString *beside = [p stringByAppendingString:@".new"];
    [fm removeItemAtPath:beside error:nil];
    int fd = open(beside.fileSystemRepresentation, O_WRONLY | O_CREAT | O_EXCL, 0600);
    if (fd < 0) return 1;
    bool ok = write(fd, text, tn) == (ssize_t)tn && fsync(fd) == 0;
    ok = close(fd) == 0 && ok;
    ok = ok && rename(beside.fileSystemRepresentation, p.fileSystemRepresentation) == 0;
    if (!ok) unlink(beside.fileSystemRepresentation);
    return ok ? 0 : 1;
}

int64_t nos_today(void) {
    time_t now = time(NULL);
    struct tm t;
    localtime_r(&now, &t);
    return ((int64_t)now + t.tm_gmtoff) / 86400;
}

// ---- copied text


// `--check` runs use their own clipboard, so testing never touches what the person copied.
void nos_test_copied(const uint8_t *text, size_t n) {
    test_board = [NSPasteboard pasteboardWithUniqueName];
    NSString *s = str(text, n);
    if (!s.length) return;
    [test_board clearContents];
    [test_board setString:s forType:NSPasteboardTypeString];
    if ([s hasPrefix:@"secret:"]) [test_board setString:@"" forType:@"org.nspasteboard.ConcealedType"];
}

uint64_t nos_copied(uint8_t *out, size_t cap, uint64_t *size) {
    NSPasteboard *pb = board();
    *size = 0;
    // Password managers mark what they copy with these.
    for (NSString *t in @[@"org.nspasteboard.ConcealedType", @"org.nspasteboard.TransientType"])
        if ([pb.types containsObject:t]) return 2;
    NSString *s = [pb stringForType:NSPasteboardTypeString];
    if (!s.length) return 1;
    *size = [s lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
    give(s, out, cap);
    return 0;
}

void nos_copy(const uint8_t *text, size_t n) {
    [board() clearContents];
    [board() setString:str(text, n) forType:NSPasteboardTypeString];
}

// ---- speech engine

void nos_load_engine(const uint8_t *path, size_t n) {
    NSString *p = str(path, n);
    dispatch_async(speech, ^{
        transcribe_log_set(NULL, NULL);
        struct transcribe_model_load_params mp;
        transcribe_model_load_params_init(&mp);
        mp.backend = TRANSCRIBE_BACKEND_METAL;
        struct transcribe_session_params sp;
        transcribe_session_params_init(&sp);
        // The one in use goes only when the new one works.
        struct transcribe_model *m = NULL;
        struct transcribe_session *s = NULL;
        bool ok = transcribe_model_load_file(p.fileSystemRepresentation, &mp, &m) == TRANSCRIBE_OK && m &&
                  transcribe_session_init(m, &sp, &s) == TRANSCRIBE_OK && s;
        struct transcribe_model *old_m = ok ? model : m;
        struct transcribe_session *old_s = ok ? session : s;
        if (ok) { model = m; session = s; }
        if (old_s) transcribe_session_free(old_s);
        if (old_m) transcribe_model_free(old_m);
        post(ok ? EV_READY : EV_FAILED);
    });
}

// The engine must be closed before the program ends, or its graphics memory check aborts.
void nos_stop(void) {
    fetch_stop();
    nos_mic_stop(0);
    nos_rest();
    dispatch_sync(speech, ^{
        if (session) transcribe_session_free(session);
        if (model) transcribe_model_free(model);
        session = NULL;
        model = NULL;
    });
}

// ---- writing model
// llama-server runs as a separate program behind a private file socket. macOS itself blocks its internet
// access (sandbox-exec) and lets it write only in its own temporary folder. It ends when this app ends:
// the small shell around it waits on a pipe that closes with us.

static dispatch_queue_t writing;
static NSTask *helper;
static NSPipe *leash;
static NSString *den;

static dispatch_queue_t writing_queue(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{ writing = dispatch_queue_create("nudgeos.writing", DISPATCH_QUEUE_SERIAL); });
    return writing;
}

static void helper_stop(void) {
    if (leash) [leash.fileHandleForWriting closeFile];
    if (helper) [helper waitUntilExit];
    helper = nil;
    leash = nil;
    if (den) [NSFileManager.defaultManager removeItemAtPath:den error:nil];
    den = nil;
}

static bool helper_start(NSString *model) {
    if (helper.running) return true;
    helper_stop();
    NSString *server = [NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:@"Contents/Helpers/llama/llama-server"];
    if (![NSFileManager.defaultManager isReadableFileAtPath:model] || ![NSFileManager.defaultManager isExecutableFileAtPath:server]) return false;
    char dir[] = "/private/tmp/nudgeos.XXXXXX"; // short on purpose: socket paths stop at 103 letters
    if (!mkdtemp(dir)) return false;            // made readable by this user only
    den = @(dir);
    NSString *rules = [NSString stringWithFormat:
        @"(version 1)(allow default)(deny network*)(allow network* (local unix-socket (subpath \"%@\")))"
        @"(deny file-write*)(allow file-write* (subpath \"%@\") (literal \"/dev/null\") (subpath \"/private/var/folders\"))", den, den];
    helper = [NSTask new];
    helper.executableURL = [NSURL fileURLWithPath:@"/bin/sh"];
    helper.arguments = @[@"-c", @"/usr/bin/sandbox-exec -p \"$1\" \"$2\" -m \"$3\" --host \"$4\" --offline --no-ui --reasoning off -c 8192 -np 1 -ngl 99 </dev/null >/dev/null 2>&1 & p=$!; read _; kill $p; wait $p",
                         @"nudgeos-writer", rules, server, model, [den stringByAppendingString:@"/s.sock"]];
    helper.environment = @{@"HOME": den, @"TMPDIR": NSTemporaryDirectory(), @"PATH": @"/usr/bin:/bin"};
    leash = [NSPipe pipe];
    helper.standardInput = leash;
    helper.standardOutput = NSFileHandle.fileHandleWithNullDevice;
    helper.standardError = NSFileHandle.fileHandleWithNullDevice;
    NSError *err = nil;
    if (![helper launchAndReturnError:&err]) { helper = nil; helper_stop(); return false; }
    return true;
}

// One small HTTP request over the file socket. Returns the status, or 0 when nobody answers.
static int request(NSString *head, NSData *body, NSData **reply) {
    struct sockaddr_un at = {.sun_family = AF_UNIX};
    strlcpy(at.sun_path, [den stringByAppendingString:@"/s.sock"].fileSystemRepresentation, sizeof at.sun_path);
    int fd = socket(AF_UNIX, SOCK_STREAM, 0);
    if (fd < 0) return 0;
    int on = 1;
    setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, sizeof on);
    struct timeval wait = {.tv_sec = 55};
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &wait, sizeof wait);
    if (connect(fd, (struct sockaddr *)&at, sizeof at) != 0) { close(fd); return 0; }
    NSMutableData *out = [[[NSString stringWithFormat:@"%@ HTTP/1.0\r\nHost: localhost\r\nContent-Type: application/json\r\nContent-Length: %lu\r\n\r\n",
                            head, (unsigned long)body.length] dataUsingEncoding:NSUTF8StringEncoding] mutableCopy];
    [out appendData:body];
    const uint8_t *p = out.bytes;
    for (size_t left = out.length; left;) {
        ssize_t k = write(fd, p, left);
        if (k <= 0) { close(fd); return 0; }
        p += k;
        left -= (size_t)k;
    }
    NSMutableData *in = [NSMutableData new];
    char buf[8192];
    ssize_t k;
    while (in.length < (1 << 20) && (k = read(fd, buf, sizeof buf)) > 0) [in appendBytes:buf length:(size_t)k];
    close(fd);
    NSRange gap = [in rangeOfData:[NSData dataWithBytes:"\r\n\r\n" length:4] options:0 range:NSMakeRange(0, in.length)];
    int status = 0;
    if (gap.location == NSNotFound || sscanf([[[NSString alloc] initWithData:[in subdataWithRange:NSMakeRange(0, gap.location)]
                                                                    encoding:NSASCIIStringEncoding] UTF8String] ?: "", "HTTP/1.%*d %d", &status) != 1) return 0;
    if (reply) *reply = [in subdataWithRange:NSMakeRange(NSMaxRange(gap), in.length - NSMaxRange(gap))];
    return status;
}

static NSString *think(NSString *model, NSString *rules, NSString *text) {
    if (!helper_start(model)) return nil;
    uint64_t until = nos_now_ms() + 50000;
    while (request(@"GET /health", [NSData data], NULL) != 200) {
        if (!helper.running || nos_now_ms() > until) return nil;
        usleep(100000);
    }
    // `text` is a whole conversation, split by the record separator: user, assistant, user, ...
    NSMutableArray *talk = [@[@{@"role": @"system", @"content": rules}] mutableCopy];
    for (NSString *turn in [text componentsSeparatedByString:@"\x1e"])
        [talk addObject:@{@"role": talk.count % 2 ? @"user" : @"assistant", @"content": turn}];
    NSDictionary *ask = @{@"messages": talk,
                          @"temperature": @0, @"max_tokens": @2048};
    NSData *reply = nil;
    if (request(@"POST /v1/chat/completions", [NSJSONSerialization dataWithJSONObject:ask options:0 error:nil], &reply) != 200) return nil;
    id got = [NSJSONSerialization JSONObjectWithData:reply options:0 error:nil];
    if (![got isKindOfClass:NSDictionary.class]) return nil;
    NSArray *choices = got[@"choices"];
    if (![choices isKindOfClass:NSArray.class] || !choices.count) return nil;
    if (![choices[0][@"finish_reason"] isEqual:@"stop"]) return nil; // cut off half way: never paste that
    id content = choices[0][@"message"][@"content"];
    return [content isKindOfClass:NSString.class] ? content : nil;
}

void nos_think(const uint8_t *model, size_t mn, const uint8_t *rules, size_t rn, const uint8_t *text, size_t tn) {
    NSString *m = str(model, mn), *r = str(rules, rn), *t = str(text, tn);
    pthread_mutex_lock(&lock);
    uint64_t mine = ++job;
    [queue removeObject:@(EV_ANSWER)];
    [queue removeObject:@(EV_NO_ANSWER)];
    pthread_mutex_unlock(&lock);
    dispatch_async(writing_queue(), ^{
        pthread_mutex_lock(&lock);
        bool old = mine != job;
        pthread_mutex_unlock(&lock);
        if (old) return;
        NSString *got = think(m, r, t);
        pthread_mutex_lock(&lock);
        old = mine != job;
        if (!old) answer = got ?: @"";
        pthread_mutex_unlock(&lock);
        if (old) return;
        post(got.length ? EV_ANSWER : EV_NO_ANSWER);
    });
}

void nos_rest(void) { dispatch_sync(writing_queue(), ^{ helper_stop(); }); }

// ---- Private
// One file, encrypted with AES-256 and sealed with HMAC-SHA256 (Apple's own code). Both keys are random, made on this
// Mac, and stored only locked: opening them takes a key inside the Mac's Secure Enclave that works only after the
// finger or the Mac password, for every single opening. The keychain holds the locked copy. Test runs use another file and a well known key, so they can never open the real one.

#define SEAL CC_SHA256_DIGEST_LENGTH
static bool allowed, opened;
static LAContext *finger;
static uint8_t keys[64];

static NSString *private_path(void) {
    return [home() stringByAppendingString:test_board ? @"/Library/Application Support/NudgeOS/private-sample.bin" : @"/Library/Application Support/NudgeOS/private.bin"];
}

void nos_show_private(const uint8_t *text, size_t n) {
    secret_view = true;
    nos_show(text, n, 0);
    secret_view = false;
}

void nos_private_ask(const uint8_t *reason, size_t n) {
    NSString *why = str(reason, n);
    pthread_mutex_lock(&lock);
    uint64_t mine = ++job;
    allowed = false;
    pthread_mutex_unlock(&lock);
    [finger invalidate];
    finger = nil;
    if (test_board) { allowed = true; post(EV_ANSWER); return; }
    LAContext *la = [LAContext new];
    la.touchIDAuthenticationAllowableReuseDuration = 0;
    finger = la;
    [la evaluatePolicy:LAPolicyDeviceOwnerAuthentication localizedReason:why reply:^(BOOL ok, NSError *e) {
        (void)e;
        pthread_mutex_lock(&lock);
        bool now = mine == job;
        if (now) allowed = ok;
        pthread_mutex_unlock(&lock);
        if (now) post(ok ? EV_ANSWER : EV_NO_ANSWER);
    }];
}

static NSDictionary *item(void) {
    return @{(id)kSecClass: (id)kSecClassGenericPassword, (id)kSecAttrService: @"NudgeOS Private", (id)kSecAttrAccount: @"key"};
}

#define WRAP kSecKeyAlgorithmECIESEncryptionCofactorVariableIVX963SHA256AESGCM

// Makes the keys the very first time only. `first` says there is no file: then a key that is already there means the
// file was lost, or somebody else put the key there, and both must stop here.
static bool get_keys(bool first) {
    if (test_board) { memset(keys, 7, sizeof keys); return true; }
    NSMutableDictionary *ask = [item() mutableCopy];
    ask[(id)kSecReturnData] = @YES;
    CFTypeRef got = NULL;
    OSStatus st = SecItemCopyMatching((CFDictionaryRef)ask, &got);
    NSData *stored = CFBridgingRelease(got);
    if (st == errSecSuccess) {
        if (first) return false;
        NSDictionary *d = [NSPropertyListSerialization propertyListWithData:stored options:0 format:NULL error:nil];
        if (![d isKindOfClass:NSDictionary.class] || ![d[@"chip"] isKindOfClass:NSData.class] || ![d[@"locked"] isKindOfClass:NSData.class] || !finger) return false;
        id k = CFBridgingRelease(SecKeyCreateWithData((CFDataRef)[NSData data], (CFDictionaryRef)@{(id)kSecAttrKeyType: (id)kSecAttrKeyTypeECSECPrimeRandom,
            (id)kSecAttrKeyClass: (id)kSecAttrKeyClassPrivate, (id)kSecAttrTokenID: (id)kSecAttrTokenIDSecureEnclave, @"toid": d[@"chip"],
            (id)kSecUseAuthenticationContext: finger}, NULL));
        NSData *open = k ? CFBridgingRelease(SecKeyCreateDecryptedData((__bridge SecKeyRef)k, WRAP, (CFDataRef)d[@"locked"], NULL)) : nil;
        if (open.length != sizeof keys) return false;
        memcpy(keys, open.bytes, sizeof keys);
        return true;
    }
    if (st != errSecItemNotFound || !first) return false;
    if (SecRandomCopyBytes(kSecRandomDefault, sizeof keys, keys) != errSecSuccess) return false;
    id rule = CFBridgingRelease(SecAccessControlCreateWithFlags(NULL, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, kSecAccessControlPrivateKeyUsage | kSecAccessControlUserPresence, NULL));
    if (!rule) return false;
    id k = CFBridgingRelease(SecKeyCreateRandomKey((CFDictionaryRef)@{(id)kSecAttrKeyType: (id)kSecAttrKeyTypeECSECPrimeRandom, (id)kSecAttrKeySizeInBits: @256,
        (id)kSecAttrTokenID: (id)kSecAttrTokenIDSecureEnclave, (id)kSecPrivateKeyAttrs: @{(id)kSecAttrIsPermanent: @NO, (id)kSecAttrAccessControl: rule}}, NULL));
    NSDictionary *about = k ? CFBridgingRelease(SecKeyCopyAttributes((__bridge SecKeyRef)k)) : nil;
    id pub = k ? CFBridgingRelease(SecKeyCopyPublicKey((__bridge SecKeyRef)k)) : nil;
    NSData *locked = pub ? CFBridgingRelease(SecKeyCreateEncryptedData((__bridge SecKeyRef)pub, WRAP, (CFDataRef)[NSData dataWithBytes:keys length:sizeof keys], NULL)) : nil;
    if (![about[@"toid"] isKindOfClass:NSData.class] || !locked) return false;
    NSMutableDictionary *add = [item() mutableCopy];
    add[(id)kSecValueData] = [NSPropertyListSerialization dataWithPropertyList:@{@"chip": about[@"toid"], @"locked": locked} format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil];
    add[(id)kSecAttrLabel] = @"NudgeOS Private";
    if (SecItemAdd((CFDictionaryRef)add, NULL) != errSecSuccess) return false;
    // An empty file right away, so a missing file is always noticed later.
    opened = true;
    if (nos_private_save((const uint8_t *)"", 0) == 0) return true;
    SecItemDelete((CFDictionaryRef)item());
    return false;
}

static void private_forget(void) {
    pthread_mutex_lock(&lock);
    allowed = false;
    pthread_mutex_unlock(&lock);
    [finger invalidate];
    finger = nil;
}

static const uint8_t MAGIC[4] = {'N', 'O', 'S', '1'};

static uint64_t unlock_into(uint8_t *out, size_t cap, uint64_t *size) {
    NSString *p = private_path();
    bool there = [NSFileManager.defaultManager fileExistsAtPath:p];
    if (!get_keys(!there)) return 2;
    if (!there) return 0;
    NSData *d = [NSData dataWithContentsOfFile:p];
    const uint8_t *b = d.bytes;
    size_t head = 4 + kCCBlockSizeAES128;
    if (d.length < head + kCCBlockSizeAES128 + SEAL || d.length > cap || memcmp(b, MAGIC, 4)) return 2;
    size_t body = d.length - SEAL, got = 0;
    uint8_t seal[SEAL];
    CCHmac(kCCHmacAlgSHA256, keys + 32, 32, b, body, seal);
    if (timingsafe_bcmp(seal, b + body, SEAL)) return 2; // checked before anything is decrypted
    if (CCCrypt(kCCDecrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding, keys, 32, b + 4, b + head, body - head, out, cap, &got) != kCCSuccess) return 2;
    *size = got;
    return 0;
}

uint64_t nos_private_open(uint8_t *out, size_t cap, uint64_t *size) {
    *size = 0;
    pthread_mutex_lock(&lock);
    bool ok = allowed;
    allowed = false; // one yes opens it once
    pthread_mutex_unlock(&lock);
    if (!ok) return 1;
    uint64_t r = unlock_into(out, cap, size);
    [finger invalidate];
    finger = nil;
    if (r) nos_private_close(); else opened = true;
    return r;
}

uint64_t nos_private_save(const uint8_t *text, size_t n) {
    if (!opened) return 1;
    NSMutableData *d = [NSMutableData dataWithBytes:MAGIC length:4];
    uint8_t iv[kCCBlockSizeAES128], seal[SEAL];
    if (SecRandomCopyBytes(kSecRandomDefault, sizeof iv, iv) != errSecSuccess) return 1;
    [d appendBytes:iv length:sizeof iv];
    size_t head = d.length, got = 0;
    [d increaseLengthBy:n + kCCBlockSizeAES128];
    if (CCCrypt(kCCEncrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding, keys, 32, iv, text, n, (uint8_t *)d.mutableBytes + head, d.length - head, &got) != kCCSuccess) return 1;
    d.length = head + got;
    CCHmac(kCCHmacAlgSHA256, keys + 32, 32, d.bytes, d.length, seal);
    [d appendBytes:seal length:sizeof seal];
    NSData *p = [private_path() dataUsingEncoding:NSUTF8StringEncoding];
    return nos_write_file(p.bytes, p.length, d.bytes, d.length);
}

void nos_private_close(void) {
    opened = false;
    memset_s(keys, sizeof keys, 0, sizeof keys);
}

// ---- backup: locked on this Mac first, then written to a folder the person chose. No server.
//
// A backup file is "NOSB", 16 bytes salt, 16 bytes IV, AES-256-CBC, then HMAC-SHA256 over all of it. Both keys come
// from the recovery password with PBKDF2 (600,000 rounds). The password never leaves this part and is never stored.
// The everyday backup keeps its keys in the Keychain, so it can run by itself. Private never does: it asks each time.

static const uint8_t BMAGIC[4] = {'N', 'O', 'S', 'B'};
static uint8_t bkeys[64], bsalt[16];
static NSMutableData *bword; // typed a moment ago

static void word_forget(void) {
    if (bword) memset_s(bword.mutableBytes, bword.length, 0, bword.length);
    bword = nil;
}

void nos_backup_close(void) {
    word_forget();
    memset_s(bkeys, sizeof bkeys, 0, sizeof bkeys);
}

static bool bderive(void) {
    return bword.length && CCKeyDerivationPBKDF(kCCPBKDF2, bword.bytes, bword.length, bsalt, sizeof bsalt, kCCPRFHmacAlgSHA256, 600000, bkeys, sizeof bkeys) == kCCSuccess;
}

static NSDictionary *bitem(void) {
    return @{(id)kSecClass: (id)kSecClassGenericPassword, (id)kSecAttrService: @"NudgeOS Backup", (id)kSecAttrAccount: @"key"};
}
static NSData *btest; // stands in for the Keychain in test runs

static bool bstore(void) {
    NSMutableData *d = [NSMutableData dataWithBytes:bsalt length:sizeof bsalt];
    [d appendBytes:bkeys length:sizeof bkeys];
    if (test_board) { btest = d; return true; }
    SecItemDelete((CFDictionaryRef)bitem());
    NSMutableDictionary *add = [bitem() mutableCopy];
    add[(id)kSecValueData] = d;
    add[(id)kSecAttrLabel] = @"NudgeOS Backup";
    return SecItemAdd((CFDictionaryRef)add, NULL) == errSecSuccess;
}

static bool bload(void) {
    NSData *d = btest;
    if (!test_board) {
        NSMutableDictionary *ask = [bitem() mutableCopy];
        ask[(id)kSecReturnData] = @YES;
        CFTypeRef got = NULL;
        if (SecItemCopyMatching((CFDictionaryRef)ask, &got) != errSecSuccess) return false;
        d = CFBridgingRelease(got);
    }
    if (d.length != sizeof bsalt + sizeof bkeys) return false;
    memcpy(bsalt, d.bytes, sizeof bsalt);
    memcpy(bkeys, (const uint8_t *)d.bytes + sizeof bsalt, sizeof bkeys);
    return true;
}

void nos_backup_forget(void) {
    btest = nil;
    if (!test_board) SecItemDelete((CFDictionaryRef)bitem());
}

uint64_t nos_backup_pick(uint64_t file, uint8_t *out, size_t cap) {
    if (test_board) {
        NSString *dir = NSProcessInfo.processInfo.environment[@"NUDGEOS_TEST_BACKUP"];
        if (file == 3) return give(NSProcessInfo.processInfo.environment[@"NUDGEOS_TEST_PICK"] ?: @"", out, cap);
        if (!file || !dir) return give(dir ?: @"", out, cap);
        for (NSString *n in [[NSFileManager.defaultManager contentsOfDirectoryAtPath:dir error:nil] sortedArrayUsingSelector:@selector(compare:)])
            if ([n hasPrefix:file == 2 ? @"NudgeOS private " : @"NudgeOS 2"]) return give([dir stringByAppendingPathComponent:n], out, cap);
        return 0;
    }
    NSOpenPanel *p = [NSOpenPanel openPanel];
    p.canChooseFiles = file != 0;
    p.canChooseDirectories = file == 0;
    p.canCreateDirectories = file == 0;
    p.message = file == 3 ? @"Pick a model file ending in .gguf. Use only files from people you trust." : file ? @"Pick the NudgeOS backup file." : @"Where should the locked backup go? A Google Drive or iCloud Drive folder keeps it safe if this Mac is lost.";
    p.prompt = file == 3 ? @"Use this model" : file ? @"Restore" : @"Back up here";
    [NSApp activateIgnoringOtherApps:YES];
    if ([p runModal] != NSModalResponseOK || !p.URL.path) return 0;
    return give(p.URL.path, out, cap);
}

// kind 0 opens a backup; 1 makes the everyday password and stores its keys; 2 makes one for Private.
// 0 done, 1 cancelled, 2 could not.
uint64_t nos_backup_password(uint64_t kind) {
    word_forget();
    NSString *word = nil;
    if (!NSApp.mainMenu && !test_board) {
        // An app without a Dock icon has no menus, and then ⌘V from a password app does nothing.
        NSMenu *bar = [NSMenu new], *edit = [[NSMenu alloc] initWithTitle:@"Edit"];
        [edit addItemWithTitle:@"Paste" action:@selector(paste:) keyEquivalent:@"v"];
        [edit addItemWithTitle:@"Select All" action:@selector(selectAll:) keyEquivalent:@"a"];
        [bar addItem:[NSMenuItem new]];
        bar.itemArray[0].submenu = edit;
        NSApp.mainMenu = bar;
    }
    if (test_board) word = NSProcessInfo.processInfo.environment[@"NUDGEOS_TEST_PASSWORD"] ?: @"";
    NSString *more = kind ? @"At least 12 characters. Write it down somewhere safe: without it nobody can open the backup, not even you." : @"The recovery password you chose for this backup.";
    while (!word) {
        NSAlert *a = [NSAlert new];
        a.messageText = kind == 1 ? @"Choose a recovery password" : kind == 2 ? @"Choose a recovery password for Private" : @"Recovery password";
        a.informativeText = more;
        [a addButtonWithTitle:kind ? @"Back up" : @"Restore"];
        [a addButtonWithTitle:@"Cancel"];
        NSSecureTextField *one = [[NSSecureTextField alloc] initWithFrame:NSMakeRect(0, kind ? 32 : 0, 260, 24)];
        NSSecureTextField *two = [[NSSecureTextField alloc] initWithFrame:NSMakeRect(0, 0, 260, 24)];
        one.placeholderString = @"Password";
        two.placeholderString = @"Again";
        NSView *v = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 260, kind ? 56 : 24)];
        [v addSubview:one];
        if (kind) { [v addSubview:two]; one.nextKeyView = two; }
        a.accessoryView = v;
        a.window.initialFirstResponder = one;
        [NSApp activateIgnoringOtherApps:YES];
        if ([a runModal] != NSAlertFirstButtonReturn) return 1;
        if (kind && one.stringValue.length < 12) { more = @"That is too short. Use at least 12 characters, such as four words in a row."; continue; }
        if (kind && ![one.stringValue isEqualToString:two.stringValue]) { more = @"The two did not match. Type it twice."; continue; }
        word = one.stringValue;
    }
    if (!word.length) return 1;
    bword = [[word dataUsingEncoding:NSUTF8StringEncoding] mutableCopy];
    if (!kind) return 0;
    if (SecRandomCopyBytes(kSecRandomDefault, sizeof bsalt, bsalt) != errSecSuccess || !bderive()) return 2;
    word_forget();
    return kind == 1 && !bstore() ? 2 : 0;
}

// 0 written, 1 the folder is gone, 2 no key on this Mac, 3 could not write.
uint64_t nos_backup_write(const uint8_t *folder, size_t fn, const uint8_t *day, size_t dn, const uint8_t *text, size_t n, uint64_t private_one) {
    NSString *dir = str(folder, fn);
    BOOL is_dir = NO;
    NSFileManager *fm = NSFileManager.defaultManager;
    if (![fm fileExistsAtPath:dir isDirectory:&is_dir] || !is_dir) return 1;
    if (!private_one && !bload()) return 2;
    NSMutableData *d = [NSMutableData dataWithBytes:BMAGIC length:4];
    uint8_t iv[kCCBlockSizeAES128], seal[SEAL];
    if (SecRandomCopyBytes(kSecRandomDefault, sizeof iv, iv) != errSecSuccess) return 3;
    [d appendBytes:bsalt length:sizeof bsalt];
    [d appendBytes:iv length:sizeof iv];
    size_t head = d.length, got = 0;
    [d increaseLengthBy:n + kCCBlockSizeAES128];
    if (CCCrypt(kCCEncrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding, bkeys, 32, iv, text, n, (uint8_t *)d.mutableBytes + head, d.length - head, &got) != kCCSuccess) return 3;
    d.length = head + got;
    CCHmac(kCCHmacAlgSHA256, bkeys + 32, 32, d.bytes, d.length, seal);
    [d appendBytes:seal length:sizeof seal];
    // The salt names this Mac's own backups, so two Macs can share a folder.
    NSString *mine = [NSString stringWithFormat:@" %02x%02x%02x%02x.nudgeosbackup", bsalt[0], bsalt[1], bsalt[2], bsalt[3]];
    NSString *lead = private_one ? @"NudgeOS private " : @"NudgeOS ";
    NSData *p = [[dir stringByAppendingPathComponent:[NSString stringWithFormat:@"%@%@%@", lead, str(day, dn), mine]] dataUsingEncoding:NSUTF8StringEncoding];
    nos_backup_close();
    if (nos_write_file(p.bytes, p.length, d.bytes, d.length)) return 3;
    if (private_one) return 0;
    // Keeps this Mac's newest 14 and touches nothing else.
    NSMutableArray<NSString *> *old = [NSMutableArray array];
    for (NSString *f in [fm contentsOfDirectoryAtPath:dir error:nil]) if ([f hasPrefix:@"NudgeOS 2"] && [f hasSuffix:mine] && f.length == 8 + 10 + mine.length) [old addObject:f];
    [old sortUsingSelector:@selector(compare:)];
    for (NSUInteger i = 0; i + 14 < old.count; i++) [fm removeItemAtPath:[dir stringByAppendingPathComponent:old[i]] error:nil];
    return 0;
}

// Uses the password typed just before. 0 opened, 1 not a backup or too big, 2 wrong password or damaged.
uint64_t nos_backup_read(const uint8_t *path, size_t pn, uint8_t *out, size_t cap, uint64_t *size) {
    *size = 0;
    NSData *d = [NSData dataWithContentsOfFile:str(path, pn)];
    const uint8_t *b = d.bytes;
    size_t head = 4 + sizeof bsalt + kCCBlockSizeAES128, got = 0;
    if (d.length < head + kCCBlockSizeAES128 + SEAL || d.length > cap || memcmp(b, BMAGIC, 4)) { nos_backup_close(); return 1; }
    memcpy(bsalt, b + 4, sizeof bsalt);
    size_t body = d.length - SEAL;
    uint8_t seal[SEAL];
    bool ok = bderive();
    if (ok) {
        CCHmac(kCCHmacAlgSHA256, bkeys + 32, 32, b, body, seal);
        ok = !timingsafe_bcmp(seal, b + body, SEAL) && CCCrypt(kCCDecrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding, bkeys, 32, b + 4 + sizeof bsalt, b + head, body - head, out, cap, &got) == kCCSuccess;
    }
    nos_backup_close();
    *size = ok ? got : 0;
    return ok ? 0 : 2;
}

// ---- the two local models, fetched only when the person picks them

// kind 0 is the writing model, 1 the speech model
static NSTask *fetching[2];
static NSString *fetch_part[2];
static uint64_t fetch_now[2]; // 0 nothing, 1 to 100 per cent, 200 done, 201 no space, 202 failed
static NSString *const FETCH_URL[2] = {
    @"https://huggingface.co/unsloth/Qwen3.5-4B-GGUF/resolve/e87f176479d0855a907a41277aca2f8ee7a09523/Qwen3.5-4B-Q4_K_M.gguf",
    @"https://huggingface.co/handy-computer/parakeet-unified-en-0.6b-gguf/resolve/7e948f21b7bdbac698d3318db9d350f1096f3b6c/parakeet-unified-en-0.6b-Q8_0.gguf"};
static NSString *const FETCH_SHA[2] = {@"00fe7986ff5f6b463e62455821146049db6f9313603938a70800d1fb69ef11a4", @"4b50b6dd862bf6e346929aaf4f5eaacec003bfa3f56462d6c874b41ef2f38795"};
static const unsigned long long FETCH_BYTES[2] = {2740000000ull, 731357568ull};

uint64_t nos_has_file(const uint8_t *path, size_t n) { return [NSFileManager.defaultManager fileExistsAtPath:str(path, n)]; }
uint64_t nos_has_tool(const uint8_t *name, size_t n) { return find_program(str(name, n)) != nil; }

// A model another app already put on this Mac: kind 0 the exact writing model NudgeOS would download, 1 one that
// hears, 2 any other that can write. Only the usual model folders are looked at, never Documents or Downloads.
uint64_t nos_find_model(uint64_t kind, const uint8_t *home, size_t hn, uint8_t *out, size_t cap) {
    NSArray *in = kind == 1 ? @[@"Library/Application Support/hex/models"]
                            : @[@".lmstudio/models", @".cache/lm-studio/models", @".cache/huggingface/hub", @"Library/Caches/llama.cpp"];
    NSString *usual = FETCH_URL[0].lastPathComponent.lowercaseString, *best = @"";
    unsigned long long best_size = 0;
    for (NSString *d in in) {
        NSString *dir = [str(home, hn) stringByAppendingPathComponent:d];
        NSDirectoryEnumerator *e = [NSFileManager.defaultManager enumeratorAtPath:dir];
        int seen = 0;
        for (NSString *f in e) {
            if (++seen > 20000) break;
            if (e.level > 8) [e skipDescendants];
            NSString *n = f.lastPathComponent.lowercaseString;
            if (![n hasSuffix:@".gguf"]) continue;
            NSString *path = [dir stringByAppendingPathComponent:f];
            struct stat st;
            if (stat(path.fileSystemRepresentation, &st) != 0 || !S_ISREG(st.st_mode)) continue;
            unsigned long long size = (unsigned long long)st.st_size;
            // llama.cpp puts the maker's name before the file name.
            bool same = [n hasSuffix:usual];
            if (kind == 0) {
                if (same && size > FETCH_BYTES[0] - 5000000 && size < FETCH_BYTES[0] + 5000000) return give(path, out, cap);
                continue;
            }
            if (kind == 1) {
                bool hears = false;
                for (NSString *w in @[@"parakeet", @"whisper", @"canary", @"moonshine", @"sensevoice", @"voxtral"]) hears |= [n containsString:w];
                if (!hears || size < 20000000) continue;
                if ([n containsString:@"parakeet"]) size += 1ull << 40; // the fastest one first
            } else {
                bool other = false;
                for (NSString *w in @[@"mmproj", @"embed", @"rerank", @"-of-0", @"whisper", @"parakeet", @"tts", @"lora"]) other |= [n containsString:w];
                // Too small writes badly, too big does not fit in a small Mac.
                if (same || other || size < 1000000000ull || size > 6000000000ull) continue;
            }
            if (size > best_size) { best_size = size; best = path; }
        }
    }
    return give(best, out, cap);
}

static void fetch_set(uint64_t kind, uint64_t s) {
    pthread_mutex_lock(&lock);
    fetch_now[kind] = s;
    pthread_mutex_unlock(&lock);
}

static void fetch_stop(void) {
    // The part stays: the next start goes on from there.
    for (int k = 0; k < 2; k++) {
        if (fetching[k].running) [fetching[k] terminate];
        fetching[k] = nil;
    }
}

static NSString *file_sha(NSString *path) {
    FILE *f = fopen(path.fileSystemRepresentation, "rb");
    if (!f) return nil;
    CC_SHA256_CTX c;
    CC_SHA256_Init(&c);
    NSMutableData *b = [NSMutableData dataWithLength:1 << 20];
    size_t n;
    while ((n = fread(b.mutableBytes, 1, b.length, f)) > 0) CC_SHA256_Update(&c, b.bytes, (CC_LONG)n);
    fclose(f);
    uint8_t d[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256_Final(d, &c);
    NSMutableString *s = [NSMutableString string];
    for (size_t i = 0; i < sizeof d; i++) [s appendFormat:@"%02x", d[i]];
    return s;
}

// Starts, or goes on with, the download. 0 started, 1 already busy, 2 could not.
uint64_t nos_fetch(uint64_t kind, const uint8_t *path, size_t n) {
    if (kind > 1) return 2;
    if (fetching[kind]) return 1;
    NSString *to = str(path, n), *part = [to stringByAppendingString:@".part"], *url = FETCH_URL[kind], *sha = FETCH_SHA[kind];
    if (test_board) {
        NSDictionary *e = NSProcessInfo.processInfo.environment;
        if (!e[@"NUDGEOS_TEST_REAL"]) { url = e[@"NUDGEOS_TEST_MODEL"] ?: @"file:///none"; sha = e[@"NUDGEOS_TEST_SHA"] ?: @""; }
    }
    NSFileManager *fm = NSFileManager.defaultManager;
    NSString *dir = to.stringByDeletingLastPathComponent;
    if (![fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil]) return 2;
    unsigned long long have = [[fm attributesOfItemAtPath:part error:nil] fileSize], room = [[fm attributesOfFileSystemForPath:dir error:nil][NSFileSystemFreeSize] unsignedLongLongValue];
    if (room + have < FETCH_BYTES[kind] + 1000000000ull) { fetch_set(kind, 201); return 0; }
    NSTask *t = [NSTask new];
    t.executableURL = [NSURL fileURLWithPath:@"/usr/bin/curl"];
    // -q: no settings file of the person changes what is fetched. A lost connection is tried again.
    t.arguments = @[@"-q", @"-fsSL", @"--retry", @"20", @"--retry-all-errors", @"--retry-delay", @"5", @"--speed-limit", @"1000", @"--speed-time", @"60", @"-C", @"-", @"-o", part, url];
    t.standardInput = NSFileHandle.fileHandleWithNullDevice;
    t.standardOutput = NSFileHandle.fileHandleWithNullDevice;
    t.standardError = NSFileHandle.fileHandleWithNullDevice;
    if (![t launchAndReturnError:nil]) return 2;
    fetching[kind] = t;
    fetch_part[kind] = part;
    fetch_set(kind, 1);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        [t waitUntilExit];
        if (t.terminationReason == NSTaskTerminationReasonUncaughtSignal) return; // stopped with the app
        // 33 and 22: the whole file may be there already, so the checksum decides.
        bool whole = [file_sha(part) isEqualToString:sha];
        if (whole) {
            [fm removeItemAtPath:to error:nil];
            whole = [fm moveItemAtPath:part toPath:to error:nil];
        } else if (t.terminationStatus == 0) {
            [fm removeItemAtPath:part error:nil]; // complete but wrong: never go on from it
        }
        fetch_set(kind, whole ? 200 : 202);
    });
    return 0;
}

// An end is told once, and then it is 0 again.
uint64_t nos_fetch_state(uint64_t k) {
    pthread_mutex_lock(&lock);
    uint64_t s = fetch_now[k];
    if (s >= 200) fetch_now[k] = 0;
    pthread_mutex_unlock(&lock);
    if (s >= 200) { fetching[k] = nil; return s; }
    if (!s) return 0;
    unsigned long long have = [[NSFileManager.defaultManager attributesOfItemAtPath:fetch_part[k] error:nil] fileSize];
    uint64_t p = have * 100 / FETCH_BYTES[k];
    return p < 1 ? 1 : p > 99 ? 99 : p;
}

// ---- updates
// A release carries update.txt: a signature made with a key that only the maker has, then the version, the checksum of
// the zip and what is new. The app installs nothing that this public key does not vouch for, and never an older version.

#define UPDATE_KEY @"BOUP0mzk1LBqRZWaCX5DpAvv+ekoSieG0FoxZMKLs0LrBeBUSrOBB7T5BS6PF9zvIVOaIC9bKTIdTdOugm3h0AQ="
#define RELEASES @"https://github.com/ayushlodhi11/nudgeos/releases"
static uint64_t update_now;
static NSString *update_news = @"";
static bool update_busy, update_off;

static NSString *own_version(void) { return NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"] ?: @"0"; }
uint64_t nos_version(uint8_t *out, size_t cap) { return give(own_version(), out, cap); }

static NSString *os_version(void) {
    NSOperatingSystemVersion o = NSProcessInfo.processInfo.operatingSystemVersion;
    return [NSString stringWithFormat:@"%ld.%ld.%ld", (long)o.majorVersion, (long)o.minorVersion, (long)o.patchVersion];
}

static int run(NSString *tool, NSArray *args) {
    NSTask *t = [NSTask new];
    t.executableURL = [NSURL fileURLWithPath:tool];
    t.arguments = args;
    t.standardInput = NSFileHandle.fileHandleWithNullDevice;
    t.standardOutput = NSFileHandle.fileHandleWithNullDevice;
    t.standardError = NSFileHandle.fileHandleWithNullDevice;
    if (![t launchAndReturnError:nil]) return -1;
    [t waitUntilExit];
    return t.terminationStatus;
}

static bool get(NSString *url, NSString *to, NSString *most) {
    return run(@"/usr/bin/curl", @[@"-q", @"-fsSL", @"--proto", test_board ? @"=https,file" : @"=https", @"--retry", @"3", @"--max-time", @"900", @"--max-filesize", most, @"-o", to, url]) == 0
        // curl can report success for a file it never got.
        && [NSFileManager.defaultManager attributesOfItemAtPath:to error:nil].fileSize > 0;
}

static bool vouched(NSData *text, NSData *sig) {
    NSData *key = [[NSData alloc] initWithBase64EncodedString:UPDATE_KEY options:0];
    NSDictionary *kind = @{(id)kSecAttrKeyType: (id)kSecAttrKeyTypeECSECPrimeRandom, (id)kSecAttrKeyClass: (id)kSecAttrKeyClassPublic};
    SecKeyRef k = SecKeyCreateWithData((__bridge CFDataRef)key, (__bridge CFDictionaryRef)kind, NULL);
    if (!k) return false;
    bool ok = SecKeyVerifySignature(k, kSecKeyAlgorithmECDSASignatureMessageX962SHA256, (__bridge CFDataRef)text, (__bridge CFDataRef)sig, NULL);
    CFRelease(k);
    return ok;
}

// The new app must count as this same app for macOS, or the microphone and Accessibility permissions would be lost.
static bool same_app(NSString *path) {
    SecCodeRef me = NULL;
    SecStaticCodeRef mine = NULL, other = NULL;
    SecRequirementRef rule = NULL;
    bool ok = SecCodeCopySelf(kSecCSDefaultFlags, &me) == errSecSuccess && SecCodeCopyStaticCode(me, kSecCSDefaultFlags, &mine) == errSecSuccess
        && SecCodeCopyDesignatedRequirement(mine, kSecCSDefaultFlags, &rule) == errSecSuccess
        && SecStaticCodeCreateWithPath((__bridge CFURLRef)[NSURL fileURLWithPath:path], kSecCSDefaultFlags, &other) == errSecSuccess
        && SecStaticCodeCheckValidity(other, kSecCSStrictValidate | kSecCSCheckNestedCode, rule) == errSecSuccess;
    if (me) CFRelease(me);
    if (mine) CFRelease(mine);
    if (other) CFRelease(other);
    if (rule) CFRelease(rule);
    return ok;
}

// Signed with this Mac's own certificate. A copy built by hand is signed for itself only, and nothing can take its place.
static bool can_be_replaced(void) {
    SecCodeRef me = NULL;
    SecStaticCodeRef mine = NULL;
    SecRequirementRef rule = NULL;
    CFStringRef words = NULL;
    bool ok = SecCodeCopySelf(kSecCSDefaultFlags, &me) == errSecSuccess && SecCodeCopyStaticCode(me, kSecCSDefaultFlags, &mine) == errSecSuccess
        && SecCodeCopyDesignatedRequirement(mine, kSecCSDefaultFlags, &rule) == errSecSuccess && SecRequirementCopyString(rule, kSecCSDefaultFlags, &words) == errSecSuccess
        && [(__bridge NSString *)words containsString:@"certificate"];
    if (me) CFRelease(me);
    if (mine) CFRelease(mine);
    if (rule) CFRelease(rule);
    if (words) CFRelease(words);
    return ok;
}

static NSString *beside(NSString *name) { return [NSBundle.mainBundle.bundlePath.stringByDeletingLastPathComponent stringByAppendingPathComponent:name]; }

static uint64_t update_work(NSString *dir, NSString *skip) {
    NSFileManager *fm = NSFileManager.defaultManager;
    NSString *app = NSBundle.mainBundle.bundlePath, *test = test_board ? NSProcessInfo.processInfo.environment[@"NUDGEOS_TEST_UPDATE"] : nil;
    NSString *(^in)(NSString *) = ^(NSString *n) { return [dir stringByAppendingPathComponent:n]; };
    if (![app.lastPathComponent isEqual:@"NudgeOS.app"] || ![fm isWritableFileAtPath:app.stringByDeletingLastPathComponent] || ![fm isWritableFileAtPath:app] || !can_be_replaced()) return 6;
    if (!get([(test ?: RELEASES @"/latest/download") stringByAppendingString:@"/update.txt"], in(@"update.txt"), @"4000")) return 4;
    NSData *all = [NSData dataWithContentsOfFile:in(@"update.txt")];
    NSRange first = [all rangeOfData:[NSData dataWithBytes:"\n" length:1] options:0 range:NSMakeRange(0, all.length)];
    if (first.location == NSNotFound) return 5;
    NSData *sig = [[NSData alloc] initWithBase64EncodedData:[all subdataWithRange:NSMakeRange(0, first.location)] options:0];
    NSData *text = [all subdataWithRange:NSMakeRange(first.location + 1, all.length - first.location - 1)];
    if (!sig || !vouched(text, sig)) return 5;
    NSArray<NSString *> *line = [[[NSString alloc] initWithData:text encoding:NSUTF8StringEncoding] componentsSeparatedByString:@"\n"];
    if (line.count < 4 || ![line[0] isEqual:@"NudgeOS update 1"]) return 4;
    NSString *v = line[1];
    if ([v rangeOfString:@"^[0-9]{1,4}\\.[0-9]{1,4}\\.[0-9]{1,4}$" options:NSRegularExpressionSearch].location == NSNotFound) return 4;
    if ([v compare:own_version() options:NSNumericSearch] != NSOrderedDescending) return 2;
    if ([v isEqual:skip]) return 2;
    if (!get(test ? [test stringByAppendingString:@"/NudgeOS.zip"] : [NSString stringWithFormat:RELEASES @"/download/v%@/NudgeOS.zip", v], in(@"n.zip"), @"200000000")) return 4;
    if (![file_sha(in(@"n.zip")) isEqual:line[2]]) return 5;
    if (run(@"/usr/bin/ditto", @[@"-xk", in(@"n.zip"), in(@"new")]) != 0) return 4;
    NSString *new = in(@"new/NudgeOS.app");
    NSDictionary *plist = [NSDictionary dictionaryWithContentsOfFile:[new stringByAppendingPathComponent:@"Contents/Info.plist"]];
    if (![plist[@"CFBundleShortVersionString"] isEqual:v]) return 4;
    if ([plist[@"LSMinimumSystemVersion"] ?: @"0" compare:os_version() options:NSNumericSearch] == NSOrderedDescending) return 2;
    if (run(@"/bin/zsh", @[@"-f", in(@"new/sign-local.sh"), new]) != 0 || !same_app(new)) return 4;
    NSString *next = beside(@".NudgeOS.new.app"), *old = beside(@".NudgeOS.old.app");
    [fm removeItemAtPath:next error:nil];
    [fm removeItemAtPath:old error:nil];
    // Copied beside the app first, so the change itself is two renames.
    if (run(@"/usr/bin/ditto", @[new, next]) != 0) return 4;
    pthread_mutex_lock(&lock);
    bool off = update_off;
    pthread_mutex_unlock(&lock);
    if (off) {
        [fm removeItemAtPath:next error:nil];
        return 0;
    }
    if (rename(app.fileSystemRepresentation, old.fileSystemRepresentation) != 0) return 4;
    if (rename(next.fileSystemRepresentation, app.fileSystemRepresentation) != 0) {
        rename(old.fileSystemRepresentation, app.fileSystemRepresentation);
        return 4;
    }
    pthread_mutex_lock(&lock);
    update_news = [NSString stringWithFormat:@"Updated to %@. %@", v, line[3]];
    pthread_mutex_unlock(&lock);
    return 3;
}

void nos_update_stop(void) {
    pthread_mutex_lock(&lock);
    update_off = true;
    pthread_mutex_unlock(&lock);
}

void nos_update(const uint8_t *skip, size_t n) {
    NSString *bad = str(skip, n);
    pthread_mutex_lock(&lock);
    update_off = false;
    bool busy = update_busy;
    update_busy = true;
    if (!busy) update_now = 1;
    pthread_mutex_unlock(&lock);
    if (busy) return;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent:[@"nudgeos-update-" stringByAppendingString:NSUUID.UUID.UUIDString]];
        uint64_t got = 4;
        if ([NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:NO attributes:@{NSFilePosixPermissions: @0700} error:nil]) got = update_work(dir, bad);
        [NSFileManager.defaultManager removeItemAtPath:dir error:nil];
        pthread_mutex_lock(&lock);
        update_now = got;
        if (!got) update_busy = false;
        pthread_mutex_unlock(&lock);
    });
}

// An end is told once, and then it is 0 again. After 3 no other update starts before the restart.
uint64_t nos_update_state(uint8_t *out, size_t cap, uint64_t *size) {
    pthread_mutex_lock(&lock);
    uint64_t s = update_now;
    if (s >= 2) {
        update_now = 0;
        update_busy = s == 3;
        *size = give(update_news, out, cap);
    }
    pthread_mutex_unlock(&lock);
    return s;
}

void nos_restart(void) {
    if (test_board) return;
    NSTask *t = [NSTask new];
    t.executableURL = [NSURL fileURLWithPath:@"/bin/sh"];
    NSString *mark = [home() stringByAppendingString:@"/Library/Application Support/NudgeOS/started"];
    unlink(mark.fileSystemRepresentation);
    // The new app writes that file once it has run for a while. Until then the old one stays beside it.
    NSString *script = @"while kill -0 \"$1\" 2>/dev/null; do sleep 0.2; done; /usr/bin/open -g \"$2\"; "
                       @"i=0; while [ $i -lt 45 ]; do sleep 1; i=$((i+1)); [ -e \"$4\" ] && { rm -rf \"$3\"; exit; }; done; "
                       @"/bin/ps -Axo comm= | /usr/bin/grep -qxF \"$2/Contents/MacOS/NudgeOS\" && exit; "
                       @"[ -d \"$3\" ] && { rm -rf \"$2\"; mv \"$3\" \"$2\"; /usr/bin/open -g \"$2\"; }";
    t.arguments = @[@"-c", script,
                    @"nudgeos-restart", [NSString stringWithFormat:@"%d", getpid()], NSBundle.mainBundle.bundlePath, beside(@".NudgeOS.old.app"), mark];
    t.standardInput = NSFileHandle.fileHandleWithNullDevice;
    t.standardOutput = NSFileHandle.fileHandleWithNullDevice;
    t.standardError = NSFileHandle.fileHandleWithNullDevice;
    if (![t launchAndReturnError:nil]) return;
    wipe_copy();
    nos_private_close();
    nos_stop();
    exit(0);
}
