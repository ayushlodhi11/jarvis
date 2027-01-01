// The thin Mac layer: one global key, the microphone, one panel, and the local speech engine.
// Sound lives in memory only, except in a recording the person starts. It is never sent anywhere.
#import <AVFoundation/AVFoundation.h>
#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>
#import <CommonCrypto/CommonCrypto.h>
#import <LocalAuthentication/LocalAuthentication.h>
#import <Network/Network.h>
#import <PDFKit/PDFKit.h>
#import <QuartzCore/QuartzCore.h>
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#import <Security/Security.h>
#import <ServiceManagement/ServiceManagement.h>
#import <Vision/Vision.h>
#import <WebKit/WebKit.h>
#include <fcntl.h>
#include <pthread.h>
#include <time.h>
#include <sys/stat.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/un.h>
#include "transcribe.h"

enum { EV_TICK, EV_DOWN, EV_UP, EV_ESC, EV_READY, EV_FAILED, EV_TEXT, EV_NO_TEXT, EV_ANSWER, EV_NO_ANSWER, EV_CHOSEN, EV_DICTATE, EV_SHORTCUT, EV_TYPED = 17, EV_OPEN, EV_HELP, EV_POKE, EV_ATTACH, EV_DID, EV_LATER, EV_CARD_DID, EV_CARD_LATER, EV_HEARD, EV_TAPED, EV_EARLY, EV_SET, EV_SETTINGS, EV_LIVE, EV_TOUR, EV_AWAY, EV_LOOKED };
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
uint64_t nos_held(void);
uint64_t nos_open(void);
void nos_pet(const uint8_t *kind, size_t n);
void nos_pose(const uint8_t *pose, size_t n, uint64_t offer);
void nos_bubble(const uint8_t *text, size_t n);
void nos_hint(const uint8_t *text, size_t n);
void nos_can_back(uint64_t on);
void nos_tour(const uint8_t *page, size_t n);
void nos_tour_done(const uint8_t *praise, size_t n);
uint64_t nos_tour_did(uint8_t *out, size_t cap);
uint64_t nos_on_tour(void);
void nos_card(const uint8_t *text, size_t n);
uint64_t nos_attached(uint8_t *out, size_t cap, uint64_t *size);
int64_t nos_minute(void);
uint64_t nos_ears(uint64_t on);
uint64_t nos_overheard(uint8_t *out, size_t cap);
uint64_t nos_test_room(const uint8_t *path, size_t n, uint64_t live);
uint64_t nos_look(void);
uint64_t nos_hears(void);
uint64_t nos_may_look(uint64_t ask);
uint64_t nos_seen(uint8_t *out, size_t cap);
uint64_t nos_early(uint8_t *out, size_t cap);
void nos_early_took(void);
uint64_t nos_since_voice(void);
void nos_test_heard(const uint8_t *text, size_t n);
void nos_settings(const uint8_t *text, size_t n, uint64_t show);
void nos_in_settings(uint64_t on);
uint64_t nos_setting_did(uint8_t *out, size_t cap);
uint64_t nos_login(uint64_t on);
uint64_t nos_settings_picture(const uint8_t *path, size_t n, uint64_t page);
uint64_t nos_record(const uint8_t *folder, size_t fn, uint8_t *out, size_t cap);
void nos_record_stop(void);
uint64_t nos_open_thing(const uint8_t *what, size_t n);
uint64_t nos_is_calm(const uint8_t *what, size_t n);
uint64_t nos_locked(void);
uint64_t nos_clouds(uint8_t *out, size_t cap);
uint64_t nos_make_folder(const uint8_t *path, size_t n);
int64_t nos_clock_ms(void);
uint64_t nos_sync_join(const uint8_t *folder, size_t n, uint64_t anew);
uint64_t nos_sync_age(void);
void nos_sync(const uint8_t *folder, size_t fn, const uint8_t *text, size_t n);
uint64_t nos_sync_state(uint64_t *macs, uint64_t *shut);
uint64_t nos_sync_take(uint8_t *out, size_t cap, uint64_t *size);
void nos_sync_forget(const uint8_t *folder, size_t n);
void nos_sync_fresh(void);
void nos_live(uint64_t on);
void nos_live_send(const uint8_t *text, size_t n);
uint64_t nos_live_macs(void);
uint64_t nos_came(void);
uint64_t nos_wrote(const uint8_t *path, size_t pn, const uint8_t *text, size_t n);
int64_t nos_changed_ms(const uint8_t *path, size_t n);
uint64_t nos_stamp(const uint8_t *folder, size_t fn, const uint8_t *names, size_t n);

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

static bool back_step; // Esc goes back a step instead of closing

static NSPasteboard *board(void) { return test_board ?: NSPasteboard.generalPasteboard; }
static EventHotKeyRef escRef;
static AVAudioEngine *engine;
static NSStatusItem *menu_item;
static NSMutableArray<NSString *> *overheard; // talk from the room, as words, not looked at yet
static NSString *home(void);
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

// The pet: drawn by the system's web view from two files inside the app, with no way out to the internet.
// ---- motion

// One clock for everything that moves, running only while something does. Off in test runs and when the Mac asks for less motion.
static bool no_motion(void) { return test_board || NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion; }
static double now_s(void) { return CACurrentMediaTime(); }
static CGFloat eased(double t) { t = 1 - MIN(1, MAX(0, t)); return 1 - t * t * t; }
static bool move_all(void); // draws one step, and says whether anything still moves
static NSTimer *mover;
static void move_on(void) {
    if (mover || no_motion()) return;
    mover = [NSTimer timerWithTimeInterval:1.0 / 60 repeats:YES block:^(NSTimer *t) { if (!move_all()) { [t invalidate]; mover = nil; } }];
    [NSRunLoop.mainRunLoop addTimer:mover forMode:NSRunLoopCommonModes];
}
// A window comes in: it fades up while its content springs to full size.
static void come_in(NSWindow *w, CGFloat from) {
    if (no_motion()) { w.alphaValue = 1; return; }
    w.alphaValue = 0;
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *c) { c.duration = 0.13; w.animator.alphaValue = 1; } completionHandler:^{ [w invalidateShadow]; }];
    CALayer *l = w.contentView.layer;
    CGSize z = l.bounds.size;
    CATransform3D small = CATransform3DMakeTranslation(z.width / 2 * (1 - from), z.height * (1 - from), 0); // grows from its top edge
    CASpringAnimation *a = [CASpringAnimation animationWithKeyPath:@"transform"];
    a.fromValue = [NSValue valueWithCATransform3D:CATransform3DScale(small, from, from, 1)];
    a.toValue = [NSValue valueWithCATransform3D:CATransform3DIdentity];
    a.mass = 1; a.stiffness = 420; a.damping = 26;
    a.duration = MIN(0.6, a.settlingDuration);
    [l addAnimation:a forKey:@"come"];
}

// Light running round the edge while it listens or thinks. The window server turns it, so it stays smooth under load.
@interface NosHalo : NSView
@property int state; // 0 off, 1 listening, 2 working
@property CAGradientLayer *light;
@property CAShapeLayer *ring;
@end
@implementation NosHalo
- (NSView *)hitTest:(NSPoint)p { (void)p; return nil; }
- (void)shape {
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    CGRect b = self.bounds;
    self.ring.frame = b;
    CGPathRef line = CGPathCreateWithRoundedRect(CGRectInset(b, 1.5, 1.5), 16.5, 16.5, NULL);
    self.ring.path = line;
    CGPathRelease(line);
    CGFloat d = hypot(b.size.width, b.size.height) + 8;
    self.light.bounds = CGRectMake(0, 0, d, d);
    self.light.position = CGPointMake(CGRectGetMidX(b), CGRectGetMidY(b));
    [CATransaction commit];
}
- (void)setFrameSize:(NSSize)z { [super setFrameSize:z]; if (self.light) [self shape]; }
- (void)glow:(int)state {
    if (no_motion() || state == self.state) return;
    if (!self.light) {
        self.wantsLayer = YES;
        self.light = [CAGradientLayer layer];
        self.light.type = kCAGradientLayerConic;
        self.light.startPoint = CGPointMake(0.5, 0.5);
        self.light.endPoint = CGPointMake(0.5, 0);
        self.ring = [CAShapeLayer layer];
        self.ring.fillColor = NULL;
        self.ring.strokeColor = NSColor.whiteColor.CGColor;
        self.ring.lineWidth = 2.5;
        self.ring.shadowColor = NSColor.whiteColor.CGColor;
        self.ring.shadowOffset = CGSizeZero;
        self.ring.shadowRadius = 9;
        self.ring.shadowOpacity = 0.9;
        [self.layer addSublayer:self.light];
        self.layer.mask = self.ring;
        self.layer.opacity = 0;
        [self shape];
    }
    self.state = state;
    if (state) {
        NSArray *warm = @[@0xFF5F6D, @0xFFB25E, @0xFF7AC6, @0xB26BFF, @0xFF5F6D], *cool = @[@0x7C6BFF, @0x36C9FF, @0x4BE3B1, @0xC77BFF, @0x7C6BFF];
        NSMutableArray *c = [NSMutableArray new];
        for (NSNumber *n in state == 1 ? warm : cool) [c addObject:(id)[NSColor colorWithSRGBRed:((n.intValue >> 16) & 255) / 255.0 green:((n.intValue >> 8) & 255) / 255.0 blue:(n.intValue & 255) / 255.0 alpha:1].CGColor];
        self.light.colors = c;
        CABasicAnimation *a = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
        a.fromValue = @0;
        a.toValue = @(-2 * M_PI);
        a.duration = state == 1 ? 5 : 1.9;
        a.repeatCount = HUGE_VALF;
        [self.light addAnimation:a forKey:@"turn"];
    }
    CGFloat to = state ? (state == 1 ? 0.6 : 0.95) : 0;
    CABasicAnimation *f = [CABasicAnimation animationWithKeyPath:@"opacity"];
    f.fromValue = @((self.layer.presentationLayer ?: self.layer).opacity);
    f.toValue = @(to);
    f.duration = 0.35;
    self.layer.opacity = to;
    [self.layer addAnimation:f forKey:@"fade"];
    if (!state) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 400 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ if (!self.state) [self.light removeAnimationForKey:@"turn"]; });
}
- (void)loud:(CGFloat)v { // brighter with the voice
    if (self.state != 1) return;
    [CATransaction begin];
    [CATransaction setAnimationDuration:0.08];
    self.layer.opacity = 0.55 + 0.45 * MIN(1, v);
    [CATransaction commit];
}
@end

static NSString *dropped; // a file let go on the box, waiting to be read
static NSString *pet_kind = @"Cat";
@interface NosPet : NSView <WKNavigationDelegate>
@property WKWebView *web;
@property(copy) NSString *want;
@property BOOL ready;
@property int click;
@property NSPoint saw;
@end
@implementation NosPet
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstMouse:(NSEvent *)e { (void)e; return YES; }
- (NSView *)hitTest:(NSPoint)p { return NSPointInRect(p, self.frame) ? self : nil; } // the web view gets no clicks
- (void)mouseDown:(NSEvent *)e { (void)e; if (self.click) post(self.click); }
- (void)begin {
    WKWebViewConfiguration *c = [WKWebViewConfiguration new];
    c.websiteDataStore = WKWebsiteDataStore.nonPersistentDataStore;
    self.web = [[WKWebView alloc] initWithFrame:self.bounds configuration:c];
    [self.web setValue:@NO forKey:@"drawsBackground"];
    self.web.navigationDelegate = self;
    [self addSubview:self.web];
    self.accessibilityElement = YES;
    self.accessibilityRole = NSAccessibilityButtonRole;
    self.accessibilityLabel = @"Your pet";
    NSString *(^file)(NSString *) = ^(NSString *n) { return [NSString stringWithContentsOfFile:[NSBundle.mainBundle.resourcePath stringByAppendingPathComponent:n] encoding:NSUTF8StringEncoding error:nil] ?: @""; };
    [self.web loadHTMLString:[NSString stringWithFormat:@"<!DOCTYPE html><meta charset=utf-8><meta http-equiv=Content-Security-Policy content=\"default-src 'none';style-src 'unsafe-inline';script-src 'unsafe-inline'\">"
        "<style>%@ html,body{margin:0;height:100%%;overflow:hidden;background:none}body{display:flex;align-items:flex-end;justify-content:center;padding-bottom:4px;box-sizing:border-box}svg{overflow:visible}</style><body><script>%@\n"
        "let P,K,t;const S=%d;window.PET_TEST=%d;function go(k,p,c){clearTimeout(t);if(!P||K!==k){if(P)P.stop();document.body.textContent='';P=makePet(document.body,k,S);K=k}if(c){P.come();t=setTimeout(()=>P.pose(p),1700)}else P.pose(p);if(window.PET_TEST)P.at(1400)}function gone(){clearTimeout(t);if(P)P.stop();P=null;document.body.textContent=''}</script>",
        file(@"pets.css"), file(@"pets.js"), (int)(self.bounds.size.height * 0.8), test_board ? 1 : 0] baseURL:nil];
}
- (void)webView:(WKWebView *)w didFinishNavigation:(WKNavigation *)n { (void)w; (void)n; self.ready = YES; if (self.want) [self.web evaluateJavaScript:self.want completionHandler:nil]; }
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)w { (void)w; [self.web removeFromSuperview]; self.web = nil; self.ready = NO; if (self.window.visible) [self begin]; }
- (void)webView:(WKWebView *)w decidePolicyForNavigationAction:(WKNavigationAction *)a decisionHandler:(void (^)(WKNavigationActionPolicy))ok { (void)w; ok([a.request.URL.absoluteString isEqual:@"about:blank"] ? WKNavigationActionPolicyAllow : WKNavigationActionPolicyCancel); }
// Only names made of letters reach the script.
- (void)pose:(NSString *)pose comes:(BOOL)comes {
    NSCharacterSet *odd = NSCharacterSet.letterCharacterSet.invertedSet;
    if ([pose rangeOfCharacterFromSet:odd].length || [pet_kind rangeOfCharacterFromSet:odd].length) return;
    self.want = [NSString stringWithFormat:@"go('%@','%@',%d)", pet_kind, pose, comes && !test_board];
    if (!self.web) [self begin]; else if (self.ready) [self.web evaluateJavaScript:self.want completionHandler:nil];
}
- (void)hears:(CGFloat)v { if (self.ready && self.want) [self.web evaluateJavaScript:[NSString stringWithFormat:@"P&&P.level(%.2f)", MIN(1, MAX(0, v))] completionHandler:nil]; }
// The eyes follow the pointer, a few times a second and only when it moved.
- (void)watch {
    if (!self.ready || !self.want || !self.window.visible) return;
    NSRect f = [self.window convertRectToScreen:[self convertRect:self.bounds toView:nil]];
    NSPoint m = NSEvent.mouseLocation;
    if (hypot(m.x - self.saw.x, m.y - self.saw.y) < 3) return;
    self.saw = m;
    CGFloat x = (m.x - NSMidX(f)) / 420, y = (NSMidY(f) - m.y) / 320;
    [self.web evaluateJavaScript:[NSString stringWithFormat:@"P&&P.look(%.2f,%.2f)", MIN(1, MAX(-1, x)), MIN(1, MAX(-1, y))] completionHandler:nil];
}
- (void)leave { self.want = nil; if (self.ready) [self.web evaluateJavaScript:@"gone()" completionHandler:nil]; }
@end

static NSButton *small_button(NSString *title, id target, SEL does, NSView *in) {
    NSButton *b = [NSButton buttonWithTitle:title target:target action:does];
    b.bezelStyle = NSBezelStylePush;
    b.controlSize = NSControlSizeSmall;
    b.refusesFirstResponder = YES;
    b.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    [b sizeToFit];
    [in addSubview:b];
    return b;
}

// A thin bar over the list, also for people whose Mac always shows the wide one.
@interface NosScroll : NSScroller
@end
@implementation NosScroll
+ (BOOL)isCompatibleWithOverlayScrollers { return YES; }
+ (CGFloat)scrollerWidthForControlSize:(NSControlSize)c scrollerStyle:(NSScrollerStyle)s { (void)c; (void)s; return 8; }
- (void)drawKnobSlotInRect:(NSRect)r highlight:(BOOL)h { (void)r; (void)h; }
- (void)drawKnob {
    NSRect k = [self rectForPart:NSScrollerKnob];
    [[NSColor colorWithWhite:1 alpha:0.3] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(NSMidX(k) - 2, k.origin.y + 3, 4, MAX(8, k.size.height - 6)) xRadius:2 yRadius:2] fill];
}
@end
// The bar lies over the words instead of taking room from them.
@interface NosRoll : NSScrollView
@end
@implementation NosRoll
- (void)tile {
    [super tile];
    self.contentView.frame = self.bounds;
    self.verticalScroller.frame = NSMakeRect(self.bounds.size.width - 9, 4, 8, self.bounds.size.height - 8);
}
@end

#define BOX_W 620
#define BUB_X 112
#define FIELD_H 48
#define LIST_H 312 // nine rows; a fade at the bottom says there are more

// The box: the pet and what it says on top, always in the same place. Below it, while the menu is open, the typing line and the list.
@interface NosFade : NSView
@property(weak) NSScrollView *over;
@end
@implementation NosFade
- (NSView *)hitTest:(NSPoint)p { (void)p; return nil; }
- (void)drawRect:(NSRect)d {
    (void)d;
    NSRect seen = self.over.contentView.bounds;
    if (NSMaxY(seen) >= self.over.documentView.frame.size.height - 20) return;
    [[[NSGradient alloc] initWithStartingColor:[NSColor colorWithWhite:0.09 alpha:1] endingColor:[NSColor colorWithWhite:0.09 alpha:0]] drawInRect:self.bounds angle:90];
}
@end

@interface NosBox : NSView
@property NosFade *fade;
@property(copy) NSString *text; // all that is on screen, as words, for test runs
@property(copy) NSString *said;
@property BOOL oops, offer, open;
@property NosPet *pet;
@property NSScrollView *words, *list;
@property NSTextField *field;
@property NSButton *mic, *clip, *did, *later;
@property CGFloat top;
@property NosHalo *halo;
@property double said_at; // when these words came, for the way they appear
@end
@implementation NosBox
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstMouse:(NSEvent *)e { (void)e; return YES; }
- (void)didIt:(id)x { (void)x; post(EV_DID); }
- (void)notNow:(id)x { (void)x; post(EV_LATER); }
- (void)attach:(id)x { (void)x; post(EV_ATTACH); }
- (NSRect)bubble { CGFloat h = self.top - 20; return NSMakeRect(BUB_X, 12, BOX_W - BUB_X - 18, h); }
// Puts everything in place and says how high the box is.
- (CGFloat)arrange {
    NSFont *f = [NSFont systemFontOfSize:self.said.length > 700 ? 13.5 : 16];
    NSTextView *t = self.words.documentView;
    CGFloat w = BOX_W - BUB_X - 18 - 28;
    [t.textStorage setAttributedString:[[NSAttributedString alloc] initWithString:self.said ?: @"" attributes:@{NSFontAttributeName: f,
        NSForegroundColorAttributeName: self.oops ? [NSColor colorWithRed:1 green:0.89 blue:0.66 alpha:1] : NSColor.whiteColor}]];
    CGFloat all = ceil([t.string boundingRectWithSize:NSMakeSize(w, 100000) options:NSStringDrawingUsesLineFragmentOrigin attributes:@{NSFontAttributeName: f}].size.height) + 2;
    CGFloat shown = MIN(all, self.open ? 330 : 600), extra = self.offer ? 30 : 0;
    self.top = MAX(96, shown + extra + 22 + 20);
    NSRect b = self.bubble;
    self.words.frame = NSMakeRect(b.origin.x + 14, b.origin.y + (b.size.height - shown - extra) / 2, w, shown);
    t.frame = NSMakeRect(0, 0, w, all);
    [t scrollPoint:NSZeroPoint];
    self.did.hidden = self.later.hidden = !self.offer;
    CGFloat y = NSMaxY(self.words.frame) + 6;
    [self.did setFrameOrigin:NSMakePoint(b.origin.x + 14, y)];
    [self.later setFrameOrigin:NSMakePoint(NSMaxX(self.did.frame) + 6, y)];
    self.pet.frame = NSMakeRect(0, 2, 112, 92);
    for (NSView *v in @[self.field, self.mic, self.clip, self.list, self.fade]) v.hidden = !self.open;
    self.field.frame = NSMakeRect(22, self.top + 8, BOX_W - 22 - 88, 30);
    self.mic.frame = NSMakeRect(BOX_W - 82, self.top + 6, 32, 32);
    self.clip.frame = NSMakeRect(BOX_W - 48, self.top + 6, 32, 32);
    self.list.frame = NSMakeRect(0, self.top + FIELD_H, BOX_W, LIST_H);
    self.fade.frame = NSMakeRect(18, self.top + FIELD_H + LIST_H - 40, BOX_W - 36, 40);
    self.fade.needsDisplay = YES;
    [self setNeedsDisplay:YES];
    CGFloat h = self.open ? self.top + FIELD_H + LIST_H + 8 : self.top;
    self.halo.frame = NSMakeRect(0, 0, BOX_W, h);
    [self reveal];
    return h;
}
// Words come in one after another, quickly. Long text and private text are simply there.
- (BOOL)reveal {
    NSTextStorage *t = ((NSTextView *)self.words.documentView).textStorage;
    if (!self.said_at || !t.length) return NO;
    double age = now_s() - self.said_at;
    NSColor *ink = self.oops ? [NSColor colorWithRed:1 green:0.89 blue:0.66 alpha:1] : NSColor.whiteColor;
    __block NSUInteger n = 0;
    NSString *s = t.string;
    NSMutableArray<NSValue *> *each = [NSMutableArray new];
    [s enumerateSubstringsInRange:NSMakeRange(0, s.length) options:NSStringEnumerationByWords | NSStringEnumerationSubstringNotRequired usingBlock:^(NSString *w, NSRange a, NSRange all, BOOL *stop) { (void)w; (void)a; (void)stop; [each addObject:[NSValue valueWithRange:all]]; n++; }];
    double step = n ? MIN(0.028, 0.32 / n) : 0;
    bool more = age < step * n + 0.2;
    [t beginEditing];
    [t addAttribute:NSForegroundColorAttributeName value:more ? [ink colorWithAlphaComponent:eased(age / 0.2)] : ink range:NSMakeRange(0, t.length)];
    if (more) for (NSUInteger i = 0; i < n; i++) [t addAttribute:NSForegroundColorAttributeName value:[ink colorWithAlphaComponent:eased((age - step * i) / 0.2)] range:each[i].rangeValue];
    [t endEditing];
    if (!more) self.said_at = 0;
    return more;
}
- (void)drawRect:(NSRect)dirty {
    (void)dirty;
    [[NSColor colorWithWhite:0.09 alpha:0.98] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:self.bounds xRadius:18 yRadius:18] fill];
    NSRect b = self.bubble;
    [(self.oops ? [NSColor colorWithRed:0.29 green:0.22 blue:0.11 alpha:1] : [NSColor colorWithWhite:0.2 alpha:1]) setFill];
    [[NSBezierPath bezierPathWithRoundedRect:b xRadius:12 yRadius:12] fill];
    NSBezierPath *tip = [NSBezierPath bezierPath];
    CGFloat y = MIN(NSMidY(b), 56);
    [tip moveToPoint:NSMakePoint(b.origin.x + 1, y - 7)];
    [tip lineToPoint:NSMakePoint(b.origin.x - 7, y)];
    [tip lineToPoint:NSMakePoint(b.origin.x + 1, y + 7)];
    [tip fill];
    if (self.open) { [[NSColor colorWithWhite:1 alpha:0.12] setFill]; NSRectFillUsingOperation(NSMakeRect(16, self.top + FIELD_H - 2, BOX_W - 32, 1), NSCompositingOperationSourceOver); }
}
// A file dropped anywhere on the box.
- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)d { (void)d; return self.open ? NSDragOperationCopy : NSDragOperationNone; }
- (BOOL)performDragOperation:(id<NSDraggingInfo>)d {
    NSURL *u = [NSURL URLFromPasteboard:d.draggingPasteboard];
    if (!u.isFileURL) return NO;
    dropped = u.path;
    post(EV_ATTACH);
    return YES;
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
        if ([e.charactersIgnoringModifiers isEqual:@","]) { post(EV_SETTINGS); return YES; }
    }
    return [super performKeyEquivalent:e];
}
@end

static NosPanel *panel;
static bool picking; // a file window of ours is open
static NosBox *view;
static bool pages_step(void);

// Escape is ours only while something of ours is on screen.
static void grab_esc(void) {
    if (escRef || test_board) return;
    EventHotKeyID ident = {'NOSA', 2};
    RegisterEventHotKey(kVK_Escape, 0, ident, GetApplicationEventTarget(), 0, &escRef);
}

#define SIGN_W 220
#define SIGN_H 74
#define MIDDLE 44 // the light sits here, above its caption
// The listening sign: a small glowing capsule in the manner of Hex's, red while listening, blue while working.
@interface NosSign : NSView
@property int state; // 1 listening, 2 working, 3 done
@property CGFloat wide, loud;
@property double since;
@end
@implementation NosSign
// What a long wait says under the light, so it never looks stuck.
- (void)caption:(NSString *)t alpha:(CGFloat)a {
    NSDictionary *f = @{NSFontAttributeName: [NSFont systemFontOfSize:12 weight:NSFontWeightMedium], NSForegroundColorAttributeName: [NSColor colorWithWhite:1 alpha:0.92 * a]};
    NSSize z = [t sizeWithAttributes:f];
    NSRect r = NSMakeRect(NSMidX(self.bounds) - z.width / 2 - 11, 2, z.width + 22, z.height + 8);
    [[NSColor colorWithWhite:0.09 alpha:0.95 * a] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:r xRadius:r.size.height / 2 yRadius:r.size.height / 2] fill];
    [t drawAtPoint:NSMakePoint(r.origin.x + 11, r.origin.y + 4) withAttributes:f];
}
// Done: the capsule closes into a green dot, the tick draws itself, and a few sparks fly off.
- (void)tick:(double)age {
    CGFloat in = eased(age / 0.18), out = 1 - eased((age - 0.75) / 0.25), pop = 1 + 0.22 * sin(M_PI * MIN(1, age / 0.3));
    NSPoint m = NSMakePoint(NSMidX(self.bounds), MIDDLE);
    NSColor *green = [NSColor colorWithSRGBRed:0.2 green:0.82 blue:0.5 alpha:in * out];
    CGFloat d = 11 * pop;
    CGContextRef c = NSGraphicsContext.currentContext.CGContext;
    CGContextSaveGState(c);
    CGContextSetShadowWithColor(c, CGSizeZero, 10, [green colorWithAlphaComponent:0.7 * out].CGColor);
    [green setFill];
    [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(m.x - d, m.y - d, 2 * d, 2 * d)] fill];
    CGContextRestoreGState(c);
    CGFloat k = eased((age - 0.1) / 0.22) * 14;
    NSBezierPath *t = [NSBezierPath bezierPath];
    [t moveToPoint:NSMakePoint(m.x - 5, m.y)];
    [t lineToPoint:NSMakePoint(m.x - 1.5, m.y - 3.6)];
    [t lineToPoint:NSMakePoint(m.x + 5, m.y + 4)];
    CGFloat dash[] = {k, 40};
    [t setLineDash:dash count:2 phase:0];
    t.lineWidth = 2.2;
    t.lineCapStyle = NSLineCapStyleRound;
    t.lineJoinStyle = NSLineJoinStyleRound;
    [[NSColor colorWithWhite:1 alpha:out] setStroke];
    if (k > 0) [t stroke];
    CGFloat fly = eased((age - 0.12) / 0.5);
    if (fly > 0) for (int i = 0; i < 8; i++) {
        CGFloat a = i * M_PI / 4 + 0.3, far = 13 + 13 * fly * (i % 2 ? 1 : 0.75), size = 1.9 * (1 - fly) + 0.3;
        [[NSColor colorWithHue:0.38 + 0.06 * (i % 3) saturation:0.5 brightness:1 alpha:(1 - fly) * out] setFill];
        [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(m.x + cos(a) * far - size, m.y + sin(a) * far - size, 2 * size, 2 * size)] fill];
    }
}
- (void)drawRect:(NSRect)dirty {
    (void)dirty;
    if (!self.state) return;
    pthread_mutex_lock(&lock);
    CGFloat lv = test_board ? 0.12 : level;
    pthread_mutex_unlock(&lock);
    double age = now_s() - self.since;
    if (self.state == 3) { [self tick:test_board ? 0.4 : age]; return; }
    bool on = self.state == 1;
    CGFloat avg = on ? MIN(1, lv * 3) : 0, peak = on ? MIN(1, lv * 5) : 0;
    self.loud += (avg - self.loud) * (avg > self.loud ? 0.35 : 0.12); // quick to rise, slow to fall
    CGFloat goal = on ? 56 : 16;
    self.wide = test_board ? goal : self.wide + (goal - self.wide) * 0.22;
    avg = test_board ? avg : self.loud;
    NSColor *base = on ? NSColor.redColor : NSColor.blueColor, *black = NSColor.blackColor;
    CGContextRef c = NSGraphicsContext.currentContext.CGContext;
    NSRect r = NSMakeRect(NSMidX(self.bounds) - self.wide / 2, MIDDLE - 8, self.wide, 16);
    NSBezierPath *cap = [NSBezierPath bezierPathWithRoundedRect:r xRadius:8 yRadius:8];
    CGFloat beat = on ? 0 : 0.25 + 0.25 * sin(CACurrentMediaTime() * 8);
    // rings of sound leave it while someone talks
    if (on && !no_motion()) for (int i = 0; i < 3; i++) {
        double t = fmod(age * 0.9 + i / 3.0, 1);
        CGFloat out = 14 * t, a = 0.5 * (1 - t) * MIN(1, avg * 1.6);
        if (a < 0.02) continue;
        NSBezierPath *w = [NSBezierPath bezierPathWithRoundedRect:NSInsetRect(r, -out, -out) xRadius:8 + out yRadius:8 + out];
        w.lineWidth = 1.4;
        [[NSColor colorWithSRGBRed:1 green:0.35 blue:0.4 alpha:a] setStroke];
        [w stroke];
    }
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
    // working: three lights chase each other round it
    if (!on && !no_motion()) for (int i = 0; i < 3; i++) for (int k = 0; k < 7; k++) {
        double a = age * 4.4 + i * 2 * M_PI / 3 - k * 0.13;
        CGFloat far = 17 + 1.5 * sin(age * 3 + i), size = 2.6 - k * 0.32;
        [[NSColor colorWithHue:i == 0 ? 0.52 : i == 1 ? 0.7 : 0.42 saturation:0.62 brightness:1 alpha:0.95 - k * 0.13] setFill];
        [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(NSMidX(r) + cos(a) * far - size, MIDDLE + sin(a) * far * 0.72 - size, 2 * size, 2 * size)] fill];
    }
    if (!on && age > 3) [self caption:age > 9 ? @"Waking the model. Esc stops" : @"Still working. Esc stops" alpha:eased((age - 3) / 0.3)];
}
@end

static NSPanel *sign_panel;
static NosSign *sign;
static void show_halo(int state) { [view.halo glow:state == 3 ? 0 : state]; }

void nos_sign(uint64_t state) {
    if (!sign) {
        sign_panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, SIGN_W, SIGN_H) styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                                                  backing:NSBackingStoreBuffered defer:NO];
        sign_panel.level = NSStatusWindowLevel + 1;
        sign_panel.opaque = NO;
        sign_panel.backgroundColor = NSColor.clearColor;
        sign_panel.ignoresMouseEvents = YES;
        sign_panel.hidesOnDeactivate = NO;
        sign_panel.hasShadow = NO;
        sign_panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary;
        sign = [[NosSign alloc] initWithFrame:NSMakeRect(0, 0, SIGN_W, SIGN_H)];
        sign_panel.contentView = sign;
    }
    if (state == 1) { sign.wide = 16; sign.loud = 0; }
    if (!state && sign.state == 3 && !no_motion()) return; // the tick ends by itself
    if (sign.state == 1 && state != 1) [view.pet hears:0]; // the voice ended, so the pet calms down
    if ((int)state != sign.state) sign.since = now_s();
    sign.state = (int)state;
    show_halo((int)state);
    if (!state || (state == 3 && no_motion() && !test_board)) { sign.state = 0; [sign_panel orderOut:nil]; return; }
    NSRect s = (NSScreen.mainScreen ?: NSScreen.screens.firstObject).visibleFrame;
    [sign_panel setFrameOrigin:NSMakePoint(NSMidX(s) - SIGN_W / 2, NSMaxY(s) - 120 - 8 + 30 - MIDDLE)]; // the menu starts 120 below the top
    [sign setNeedsDisplay:YES];
    if (test_board) return;
    [sign_panel orderFrontRegardless];
    move_on();
    if (state != 3) grab_esc();
}

static void place(NSView *content, CGFloat h) {
    if (panel.contentView != content) panel.contentView = content;
    NSRect screen = (NSScreen.mainScreen ?: NSScreen.screens.firstObject).visibleFrame;
    CGFloat w = BOX_W, top = NSMaxY(screen) - 120;
    NSRect to = NSMakeRect(NSMidX(screen) - w / 2, top - h, w, h), was = panel.frame;
    // On screen it grows or shrinks in one move, with its top edge fixed.
    if (panel.visible && !no_motion() && !NSEqualRects(was, to) && was.size.width == w && fabs(NSMaxY(was) - top) < 1)
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *c) {
            c.duration = 0.24;
            c.timingFunction = [CAMediaTimingFunction functionWithControlPoints:0.2 :0.9 :0.25 :1];
            [panel.animator setFrame:to display:YES];
        } completionHandler:^{ [panel invalidateShadow]; }];
    else [panel setFrame:to display:YES];
    grab_esc();
}

// To the front, with its entrance when it was not there yet.
static void bring(void) {
    bool fresh = !panel.visible;
    if (fresh) come_in(panel, 0.93);
    [panel orderFrontRegardless];
    move_on();
}

// ---- menu

#define ROW_H 34
#define TOP_H 6
static NSString *picked = @"";
static bool secret_view; // set before something private is drawn, so it is never capturable, not even for a moment
static uint64_t picked_row;

static double key_down_at, key_up_at; // when the keys really moved, in seconds: opening the microphone can hold up the news
uint64_t nos_held(void) { return (uint64_t)(MAX(0, key_up_at - key_down_at) * 1000); }

static void guard_field(void);
@interface NosMenu : NSView <NSTextFieldDelegate>
@property(copy) NSString *head;
@property(copy) NSArray<NSArray<NSString *> *> *rows;
@property NSInteger at;
@property NSTextField *field;
@property double shown_at; // when these rows came
@property CGFloat glide, speed; // where the choice is drawn while it slides to its row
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
// One step of the slide and of the rows coming in.
- (BOOL)step {
    CGFloat to = ROW_H * self.at;
    if (self.at < 0) { self.glide = -1; self.speed = 0; }
    else if (self.glide < 0) self.glide = to;
    self.speed = (self.speed + (to - self.glide) * 0.16) * 0.62;
    self.glide += self.speed;
    bool sliding = self.at >= 0 && (fabs(self.speed) > 0.05 || fabs(to - self.glide) > 0.3);
    if (!sliding && self.at >= 0) { self.glide = to; self.speed = 0; }
    bool coming = self.shown_at && now_s() - self.shown_at < 0.55;
    if (!coming) self.shown_at = 0;
    [self setNeedsDisplay:YES];
    return sliding || coming;
}
- (void)mouseMoved:(NSEvent *)e {
    NSInteger i = [self rowAt:e];
    if ([self ready:i] && i != self.at) { self.at = i; [self setNeedsDisplay:YES]; move_on(); }
}
- (void)mouseDown:(NSEvent *)e { NSInteger i = [self rowAt:e]; if ([self ready:i]) [self pick:i]; }
- (void)pick:(NSInteger)i { picked_row = (uint64_t)i + 1; picked = self.field.stringValue; post(EV_CHOSEN); }
- (void)move:(NSInteger)by {
    NSInteger i = self.at;
    do { i += by; } while (i >= 0 && i < (NSInteger)self.rows.count && ![self ready:i]);
    if ([self ready:i]) { self.at = i; [self setNeedsDisplay:YES]; move_on(); [self scrollRectToVisible:NSMakeRect(0, TOP_H + ROW_H * i - 6, 10, ROW_H + 12)]; }
}
- (BOOL)control:(NSControl *)c textView:(NSTextView *)t doCommandBySelector:(SEL)sel {
    (void)c;
    if (sel == @selector(moveUp:)) { [self move:-1]; return YES; }
    if (sel == @selector(moveDown:)) { [self move:1]; return YES; }
    if (sel == @selector(moveLeft:) && back_step && !t.string.length) { post(EV_ESC); return YES; }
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
- (void)talk:(id)x {
    (void)x;
    key_down_at = key_up_at = 0;
    if (sign.state == 1) key_up_at = 60; // a click is never a short tap
    post(sign.state == 1 ? EV_UP : EV_DOWN);
}
- (void)controlTextDidChange:(NSNotification *)n { (void)n; guard_field(); post(EV_TYPED); }
- (void)drawRect:(NSRect)dirty {
    NSRect b = self.bounds;
    NSMutableParagraphStyle *cut = [NSMutableParagraphStyle new];
    cut.lineBreakMode = NSLineBreakByTruncatingTail;
    NSMutableParagraphStyle *right = [cut mutableCopy];
    right.alignment = NSTextAlignmentRight;
    CGFloat w = b.size.width;
    bool calm = no_motion();
    double age = self.shown_at && !calm ? now_s() - self.shown_at : 9;
    CGContextRef ctx = NSGraphicsContext.currentContext.CGContext;
    if ([self ready:self.at]) {
        CGFloat y = TOP_H + (calm || self.glide < 0 ? ROW_H * self.at : self.glide), pull = calm ? 0 : MIN(5, fabs(self.speed) * 0.5);
        NSBezierPath *bar = [NSBezierPath bezierPathWithRoundedRect:NSInsetRect(NSMakeRect(10, y, w - 20, ROW_H), pull * 0.7, -pull * 0.4) xRadius:9 yRadius:9];
        CGFloat a = eased(age / 0.25);
        [[[NSGradient alloc] initWithStartingColor:[NSColor colorWithSRGBRed:0.48 green:0.42 blue:1 alpha:0.38 * a] endingColor:[NSColor colorWithSRGBRed:0.2 green:0.72 blue:0.95 alpha:0.2 * a]] drawInBezierPath:bar angle:0];
        [[NSColor colorWithWhite:1 alpha:0.1 * a] setStroke];
        [bar stroke];
    }
    for (NSInteger i = 0; i < (NSInteger)self.rows.count; i++) {
        NSRect r = NSMakeRect(10, TOP_H + ROW_H * i, w - 20, ROW_H);
        if (!NSIntersectsRect(NSInsetRect(r, 0, -14), dirty)) continue;
        BOOL on = [self ready:i];
        CGFloat here = eased((age - 0.024 * MIN(i, 10)) / 0.28);
        CGContextSaveGState(ctx);
        CGContextSetAlpha(ctx, here);
        CGContextTranslateCTM(ctx, 0, 12 * (1 - here));
        // The name comes first: the hint gets what is left, and at least a third.
        CGFloat want = ceil([self.rows[i][1] sizeWithAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:13]}].width) + 4;
        CGFloat name = ceil([self.rows[i][0] sizeWithAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:16]}].width) + 4;
        CGFloat left = MAX(MIN(name, w - 56 - MIN(want, w / 3)), 60);
        [self.rows[i][0] drawInRect:NSMakeRect(24, r.origin.y + 7, left, 22) withAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:16],
            NSForegroundColorAttributeName: [NSColor colorWithWhite:1 alpha:on ? 1 : 0.5], NSParagraphStyleAttributeName: cut}];
        [self.rows[i][1] drawInRect:NSMakeRect(24 + left + 8, r.origin.y + 9, w - 56 - left, 20) withAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:13],
            NSForegroundColorAttributeName: [NSColor colorWithWhite:1 alpha:on ? 0.65 : 0.5], NSParagraphStyleAttributeName: right}];
        CGContextRestoreGState(ctx);
    }
}
@end

static NosMenu *menu;

static bool move_all(void) {
    bool more = false;
    if (sign.state) {
        [sign setNeedsDisplay:YES];
        more = true;
        if (sign.state == 3 && now_s() - sign.since > 1) { sign.state = 0; [sign_panel orderOut:nil]; }
        if (sign.state == 1) {
            static int beat;
            [view.halo loud:sign.loud * 1.4];
            if (++beat % 5 == 0) [view.pet hears:sign.loud * 1.4];
        }
    }
    if (panel.visible && panel.contentView == view) {
        if (view.open && [menu step]) more = true;
        if ([view reveal]) more = true;
    }
    if (pages_step()) more = true;
    return more;
}

// While something private is typed, ordinary screenshots and screen sharing do not see the box.
static void guard_field(void) {
    NSString *t = menu.field.stringValue.lowercaseString;
    panel.sharingType = [t containsString:@"private"] || [t containsString:@"="] ? NSWindowSharingNone : NSWindowSharingReadOnly;
}

// Pages turned with the arrow keys: the short answer first, details one key away.
@interface NosPages : NSView
@property(copy) NSArray<NSArray<NSString *> *> *all;
@property(nonatomic) NSUInteger at;
@property double turned_at;
@property CGFloat side, tab_x;
@end
@implementation NosPages
@synthesize at = _at;
- (void)setAt:(NSUInteger)i {
    if (i == _at) return;
    self.side = i > _at ? 1 : -1;
    _at = i;
    self.turned_at = now_s();
    move_on();
}
- (BOOL)step {
    CGFloat to = [self tab:self.at].origin.x;
    if (self.tab_x < 1) self.tab_x = to;
    self.tab_x += (to - self.tab_x) * 0.28;
    bool more = fabs(to - self.tab_x) > 0.4 || (self.turned_at && now_s() - self.turned_at < 0.3);
    if (!more) { self.tab_x = to; self.turned_at = 0; }
    [self setNeedsDisplay:YES];
    return more;
}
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
    NSRect mark = [self tab:self.at];
    if (!no_motion() && self.tab_x > 0) mark.origin.x = self.tab_x;
    [[NSColor colorWithSRGBRed:0.48 green:0.42 blue:1 alpha:0.36] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:mark xRadius:8 yRadius:8] fill];
    for (NSUInteger i = 0; i < self.all.count; i++) {
        NSRect t = [self tab:i];
        [self.all[i][0] drawInRect:NSOffsetRect(t, 0, 4) withAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:13 weight:i == self.at ? NSFontWeightSemibold : NSFontWeightRegular],
            NSForegroundColorAttributeName: [NSColor colorWithWhite:1 alpha:i == self.at ? 1 : 0.6], NSParagraphStyleAttributeName: mid}];
    }
    CGFloat here = self.turned_at && !no_motion() ? eased((now_s() - self.turned_at) / 0.28) : 1;
    CGContextRef c = NSGraphicsContext.currentContext.CGContext;
    CGContextSaveGState(c);
    CGContextSetAlpha(c, here);
    [self.all[self.at][1] drawWithRect:NSMakeRect(24 + 26 * self.side * (1 - here), 58, 572, self.bounds.size.height - 98) options:NSStringDrawingUsesLineFragmentOrigin attributes:self.font];
    CGContextRestoreGState(c);
    [(back_step ? @"← → more      ⌘C copy      Esc back" : @"← → more      ⌘C copy      Esc close") drawInRect:NSMakeRect(24, self.bounds.size.height - 30, 572, 18) withAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:12],
        NSForegroundColorAttributeName: [NSColor colorWithWhite:1 alpha:0.55], NSParagraphStyleAttributeName: mid}];
}
@end

static NosPages *pages;
static bool pages_step(void) { return panel.visible && panel.contentView == pages && [pages step]; }

void nos_pages(const uint8_t *text, size_t n) {
    NSMutableArray *all = [NSMutableArray new];
    for (NSString *p in [str(text, n) componentsSeparatedByString:@"\x1e"]) {
        NSArray *part = [p componentsSeparatedByString:@"\x1f"];
        if (part.count == 2) [all addObject:part];
    }
    if (!all.count) return;
    if (!pages) { pages = [[NosPages alloc] initWithFrame:NSMakeRect(0, 0, 620, 100)]; pages.wantsLayer = !test_board; }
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
    bring();
    [panel makeKeyAndOrderFront:nil];
    [panel makeFirstResponder:pages];
}

static uint64_t gave_back; // when the keyboard went back to the other app

static void hint(NSString *t);
static NSString *resting;
static void menu_close(void) {
    if (!panel.typing) return;
    gave_back = nos_now_ms();
    panel.typing = NO;
    menu.field.stringValue = @""; // what was typed does not stay behind
    hint(@"What do you need?");
    [panel orderOut:nil]; // gives the keyboard back to the app being used
    panel.ignoresMouseEvents = YES;
}

static bool filtering; // typing narrows the list: that is not a new list, so it does not come in again
static void fill_menu(NSString *rows) {
    NSMutableArray *all = [NSMutableArray new];
    for (NSString *row in [rows componentsSeparatedByString:@"\x1e"]) {
        NSArray *part = [row componentsSeparatedByString:@"\x1f"];
        if (part.count == 3) [all addObject:part];
    }
    bool other = menu.rows.count != all.count;
    for (NSUInteger i = 0; !other && i < all.count; i++) other = ![menu.rows[i][0] isEqual:all[i][0]];
    menu.rows = all;
    menu.at = 0;
    if (other && !no_motion() && !filtering) { menu.shown_at = now_s(); menu.glide = 0; menu.speed = 0; }
    move_on();
    menu.frame = NSMakeRect(0, 0, BOX_W, MAX(LIST_H, menu.height));
    [menu scrollPoint:NSZeroPoint];
    NSMutableString *seen = [NSMutableString stringWithFormat:@"%@\n[%@]", menu.head, menu.field.stringValue];
    for (NSUInteger i = 0; i < all.count; i++) [seen appendFormat:@"\n%lu %@ | %@", (unsigned long)i + 1, all[i][0], all[i][1]];
    view.text = seen;
}

void nos_rows(const uint8_t *rows, size_t n) {
    if (panel.contentView != view || !view.open) return;
    filtering = true;
    fill_menu(str(rows, n));
    filtering = false;
    [menu setNeedsDisplay:YES];
}

static NSString *next_pose; // for what is said next, then the pet just talks
static bool next_offer;

// The bubble's words, with the pet acting them out.
static void bubble(NSString *text) {
    bool fresh = test_board || !panel.visible || panel.contentView != view;
    bool same = !fresh && [text isEqual:view.said];
    NSString *pose = next_pose ?: @"talk";
    view.oops = [pose isEqual:@"oops"];
    if (view.oops) pose = @"ask";
    view.said = text;
    view.offer = next_offer;
    view.said_at = same || no_motion() || secret_view || text.length > 700 ? 0 : now_s();
    if (view.said_at) move_on();
    if (!same || next_pose) [view.pet pose:pose comes:fresh];
    next_pose = nil;
    next_offer = false;
}

void nos_pose(const uint8_t *pose, size_t n, uint64_t offer) { next_pose = str(pose, n); next_offer = offer != 0; }
void nos_pet(const uint8_t *kind, size_t n) { if (n) pet_kind = str(kind, n); }
uint64_t nos_open(void) { return panel.typing && panel.contentView == view; }

static void hint(NSString *t) {
    menu.field.placeholderAttributedString = [[NSAttributedString alloc] initWithString:t attributes:@{NSFontAttributeName: menu.field.font,
        NSForegroundColorAttributeName: [NSColor colorWithWhite:1 alpha:0.5]}];
}
static NSString *resting = @"What do you need?"; // what the typing line says when nobody is talking
void nos_hint(const uint8_t *text, size_t n) {
    NSString *t = str(text, n);
    if (![t hasPrefix:@"Listening"]) resting = t;
    hint(t);
}
void nos_can_back(uint64_t on) { back_step = on; }

// New words from the pet over the same list.
void nos_bubble(const uint8_t *text, size_t n) {
    if (panel.contentView != view || !view.open) return;
    menu.head = view.text = str(text, n);
    bubble(menu.head);
    place(view, view.arrange);
}

static uint64_t give(NSString *s, uint8_t *out, size_t cap);
static bool in_settings;
static void settings_say(NSString *t);

void nos_menu(const uint8_t *head, size_t hn, const uint8_t *rows, size_t rn, const uint8_t *field, size_t fn, uint64_t take) {
    if (in_settings) { settings_say(str(head, hn)); return; }
    menu.head = str(head, hn);
    menu.field.stringValue = str(field, fn);
    fill_menu(str(rows, rn));
    if (take != 1) menu.at = -1; // listening picks nothing, and a finished task takes an arrow key first
    if (!take && !next_pose) next_pose = @"listen";
    bubble(menu.head);
    view.open = YES;
    if (take) nos_sign(0);
    guard_field();
    place(view, view.arrange);
    [menu setNeedsDisplay:YES];
    if (!take) { if (!test_board) { bring(); [CATransaction flush]; } return; }
    panel.ignoresMouseEvents = NO;
    panel.typing = YES;
    if (test_board) return;
    bring();
    [panel makeKeyAndOrderFront:nil];
    // Focused once and kept: macOS leaves an unseen window behind every time a typing line gets the focus anew.
    if (!menu.field.currentEditor) [panel makeFirstResponder:menu.field];
    menu.field.currentEditor.selectedRange = NSMakeRange(menu.field.stringValue.length, 0);
}

// While the menu is open a message goes into its bubble and the list stays. The exceptions give the keyboard back:
// something to paste elsewhere, and anything private.
void nos_show(const uint8_t *text, size_t n, uint64_t live) {
    (void)live;
    NSString *t = str(text, n);
    if (in_settings) { settings_say(t); return; }
    bool there = view.open && panel.contentView == view && (panel.visible || test_board);
    bool stay = there && !secret_view && ![t containsString:@"⌘V"];
    view.text = t;
    nos_sign(0);
    if (!stay) { menu_close(); view.open = NO; }
    else hint(resting); // the listening is over
    bubble(t);
    panel.sharingType = secret_view ? NSWindowSharingNone : NSWindowSharingReadOnly;
    place(view, view.arrange);
    if (!test_board) bring();
}

@class NosCard;
static void card_watch(void);
static void make_box(void) {
    view = [[NosBox alloc] initWithFrame:NSMakeRect(0, 0, BOX_W, 100)];
    view.text = view.said = @"";
    view.wantsLayer = !test_board;
    view.top = 96;
    view.pet = [[NosPet alloc] initWithFrame:NSMakeRect(0, 2, 112, 92)];
    view.pet.click = EV_POKE;
    [view addSubview:view.pet];
    NSTextView *t = [[NSTextView alloc] initWithFrame:NSMakeRect(0, 0, 100, 20)];
    t.editable = t.selectable = NO;
    t.drawsBackground = NO;
    t.textContainerInset = NSZeroSize;
    t.textContainer.lineFragmentPadding = 0;
    view.words = [NosRoll new];
    view.words.drawsBackground = NO;
    view.words.hasVerticalScroller = YES;
    view.words.autohidesScrollers = YES;
    view.words.verticalScroller = [NosScroll new];
    view.words.documentView = t;
    [view addSubview:view.words];
    view.did = small_button(@"Done", view, @selector(didIt:), view);
    view.later = small_button(@"Not now", view, @selector(notNow:), view);
    menu = [[NosMenu alloc] initWithFrame:NSMakeRect(0, 0, BOX_W, LIST_H)];
    view.list = [NosRoll new];
    view.list.drawsBackground = NO;
    view.list.hasVerticalScroller = YES;
    view.list.autohidesScrollers = YES;
    view.list.verticalScroller = [NosScroll new];
    view.list.documentView = menu;
    [view addSubview:view.list];
    view.fade = [NosFade new];
    view.fade.over = view.list;
    [view addSubview:view.fade];
    view.list.contentView.postsBoundsChangedNotifications = YES;
    [NSNotificationCenter.defaultCenter addObserverForName:NSViewBoundsDidChangeNotification object:view.list.contentView queue:nil usingBlock:^(NSNotification *n) { (void)n; view.fade.needsDisplay = YES; }];
    NSTextField *f = [NSTextField new];
    f.font = [NSFont systemFontOfSize:20];
    f.textColor = NSColor.whiteColor;
    f.bordered = NO;
    f.drawsBackground = NO;
    f.focusRingType = NSFocusRingTypeNone;
    f.usesSingleLineMode = YES;
    f.cell.scrollable = YES;
    f.automaticTextCompletionEnabled = NO;
    f.delegate = menu;
    menu.field = view.field = f;
    hint(@"What do you need?");
    [view addSubview:f];
    NSButton *(^icon)(NSString *, NSString *, SEL, id) = ^(NSString *name, NSString *says, SEL does, id who) {
        NSButton *b = [NSButton buttonWithImage:[[NSImage imageWithSystemSymbolName:name accessibilityDescription:says] imageWithSymbolConfiguration:[NSImageSymbolConfiguration configurationWithPointSize:16 weight:NSFontWeightRegular]] target:who action:does];
        b.bordered = NO;
        b.contentTintColor = [NSColor colorWithWhite:0.85 alpha:1];
        b.toolTip = says;
        b.refusesFirstResponder = YES;
        [view addSubview:b];
        return b;
    };
    view.mic = icon(@"mic", @"Talk. Click again when you are done.", @selector(talk:), menu);
    view.clip = icon(@"paperclip", @"Add a file, or drop one here", @selector(attach:), view);
    [view registerForDraggedTypes:@[NSPasteboardTypeFileURL]];
    view.halo = [[NosHalo alloc] initWithFrame:view.bounds];
    [view addSubview:view.halo];
    if (!test_board) [NSTimer scheduledTimerWithTimeInterval:0.12 repeats:YES block:^(NSTimer *t) { (void)t; if (panel.visible && panel.contentView == view && !no_motion()) [view.pet watch]; card_watch(); }];
}

static void private_forget(void);

void nos_hide(void) {
    nos_sign(0);
    menu_close();
    private_forget();
    [panel orderOut:nil];
    [view.pet leave];
    view.open = NO;
    view.text = view.said = @"";
    pthread_mutex_lock(&lock);
    words = @"";
    pthread_mutex_unlock(&lock);
    if (escRef) { UnregisterEventHotKey(escRef); escRef = NULL; }
}

// ---- the card: a nudge the person set, in the corner. It never takes the keyboard.

@interface NosCard : NSView
@property NosPet *pet;
@property NSTextField *words;
@property NSButton *did, *later;
@end
@implementation NosCard
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstMouse:(NSEvent *)e { (void)e; return YES; }
- (void)didIt:(id)x { (void)x; post(EV_CARD_DID); }
- (void)notNow:(id)x { (void)x; post(EV_CARD_LATER); }
- (void)drawRect:(NSRect)dirty {
    (void)dirty;
    [[NSColor colorWithWhite:0.12 alpha:0.98] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:self.bounds xRadius:16 yRadius:16] fill];
}
@end

static NSPanel *card_panel;
static NosCard *card;
static bool card_up;
static void card_watch(void) { if (card_up && !no_motion()) [card.pet watch]; }

// Empty text takes it away. Shown again for the reply, with the pet's next pose and the buttons only when asked for.
void nos_card(const uint8_t *text, size_t n) {
    if (!n) {
        if (!card_up) return;
        card_up = false;
        if (no_motion()) { [card.pet leave]; [card_panel orderOut:nil]; return; }
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *c) {
            c.duration = 0.22;
            c.timingFunction = [CAMediaTimingFunction functionWithControlPoints:0.5 :0 :0.9 :0.4];
            [card_panel.animator setFrame:NSOffsetRect(card_panel.frame, 60, 0) display:YES];
            card_panel.animator.alphaValue = 0;
        } completionHandler:^{ if (!card_up) { [card.pet leave]; [card_panel orderOut:nil]; } }];
        return;
    }
    if (!card) {
        card_panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 356, 104) styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                                                  backing:NSBackingStoreBuffered defer:NO];
        card_panel.level = NSStatusWindowLevel;
        card_panel.opaque = NO;
        card_panel.backgroundColor = NSColor.clearColor;
        card_panel.hidesOnDeactivate = NO;
        card_panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary;
        card = [[NosCard alloc] initWithFrame:NSMakeRect(0, 0, 356, 104)];
        card.pet = [[NosPet alloc] initWithFrame:NSMakeRect(2, 10, 96, 84)];
        [card addSubview:card.pet];
        card.words = [NSTextField wrappingLabelWithString:@""];
        card.words.font = [NSFont systemFontOfSize:15];
        card.words.textColor = NSColor.whiteColor;
        card.words.maximumNumberOfLines = 3;
        [card addSubview:card.words];
        card.did = small_button(@"Done", card, @selector(didIt:), card);
        card.later = small_button(@"In 10 min", card, @selector(notNow:), card);
        card_panel.contentView = card;
    }
    bool fresh = !card_up;
    card_up = true;
    card.words.stringValue = str(text, n);
    card.did.hidden = card.later.hidden = !next_offer;
    CGFloat h = MIN(60, ceil([card.words sizeThatFits:NSMakeSize(240, 100)].height)), all = h + (next_offer ? 28 : 0);
    card.words.frame = NSMakeRect(102, (104 - all) / 2, 240, h);
    [card.did setFrameOrigin:NSMakePoint(104, NSMaxY(card.words.frame) + 5)];
    [card.later setFrameOrigin:NSMakePoint(NSMaxX(card.did.frame) + 4, NSMaxY(card.words.frame) + 5)];
    [card.pet pose:next_pose ?: @"talk" comes:fresh];
    next_pose = nil;
    next_offer = false;
    NSRect s = (NSScreen.mainScreen ?: NSScreen.screens.firstObject).visibleFrame;
    NSRect to = NSMakeRect(NSMaxX(s) - 372, NSMaxY(s) - 120, 356, 104);
    if (fresh && !no_motion()) {
        [card_panel setFrame:NSOffsetRect(to, 90, 0) display:NO];
        card_panel.alphaValue = 0;
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *c) {
            c.duration = 0.42;
            c.timingFunction = [CAMediaTimingFunction functionWithControlPoints:0.2 :1.35 :0.4 :1];
            [card_panel.animator setFrame:to display:YES];
            card_panel.animator.alphaValue = 1;
        } completionHandler:nil];
    } else if (!card_panel.visible || no_motion()) { card_panel.alphaValue = 1; [card_panel setFrame:to display:YES]; }
    [card setNeedsDisplay:YES];
    view.text = str(text, n);
    if (!test_board) [card_panel orderFrontRegardless];
}

uint64_t nos_snapshot(const uint8_t *path, size_t n) {
    NSView *v = card_panel && card_up ? card_panel.contentView : panel.contentView;
    NosPet *pet = card_up ? card.pet : view.pet;
    __block NSImage *drawn = nil;
    if (pet.superview == v && pet.web) { // the web view draws elsewhere, so its picture is asked for and laid on top
        NSDate *late = [NSDate dateWithTimeIntervalSinceNow:9], *settle = [NSDate dateWithTimeIntervalSinceNow:1.4];
        while ((!pet.ready || settle.timeIntervalSinceNow > 0) && late.timeIntervalSinceNow > 0) [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
        WKSnapshotConfiguration *c = [WKSnapshotConfiguration new];
        c.afterScreenUpdates = NO;
        __block bool done = false;
        [pet.web takeSnapshotWithConfiguration:c completionHandler:^(NSImage *i, NSError *e) { (void)e; drawn = i; done = true; }];
        while (!done && late.timeIntervalSinceNow > 0) [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
    }
    NSBitmapImageRep *rep = [v bitmapImageRepForCachingDisplayInRect:v.bounds];
    if (!rep) return 1;
    [v cacheDisplayInRect:v.bounds toBitmapImageRep:rep];
    if (drawn) {
        NSGraphicsContext *g = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
        [NSGraphicsContext saveGraphicsState];
        NSGraphicsContext.currentContext = g;
        NSRect f = pet.frame;
        [drawn drawInRect:NSMakeRect(f.origin.x, v.bounds.size.height - NSMaxY(f), f.size.width, f.size.height)];
        [NSGraphicsContext restoreGraphicsState];
    }
    if (sign.state) { // the picture shows both windows as they sit on screen
        NSBitmapImageRep *top = [sign bitmapImageRepForCachingDisplayInRect:sign.bounds];
        [sign cacheDisplayInRect:sign.bounds toBitmapImageRep:top];
        NSImage *both = [[NSImage alloc] initWithSize:NSMakeSize(v.bounds.size.width, v.bounds.size.height + 60)];
        [both lockFocus];
        [[NSColor colorWithWhite:0.75 alpha:1] setFill];
        NSRectFill(NSMakeRect(0, 0, both.size.width, both.size.height));
        [rep drawInRect:v.bounds fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:NO hints:nil];
        [top drawInRect:NSMakeRect(both.size.width / 2 - SIGN_W / 2, v.bounds.size.height - 8 + 30 - MIDDLE, SIGN_W, SIGN_H) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:NO hints:nil];
        [both unlockFocus];
        rep = [NSBitmapImageRep imageRepWithData:both.TIFFRepresentation];
    }
    return [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:str(path, n) atomically:YES] ? 0 : 1;
}

// ---- keys and events

// Clicked elsewhere: the box goes. But a press may be the start of dragging a file here, so it waits for the letting go.
static void left_box(void) {
    if (NSEvent.pressedMouseButtons & 1) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 150 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ if (panel.typing && !panel.isKeyWindow) left_box(); });
        return;
    }
    if (!dropped) post(EV_AWAY); // not Esc: that goes back a step and would take the keyboard again
}

static OSStatus on_key(EventHandlerCallRef next, EventRef e, void *ctx) {
    (void)next; (void)ctx;
    EventHotKeyID ident;
    if (GetEventParameter(e, kEventParamDirectObject, typeEventHotKeyID, NULL, sizeof ident, NULL, &ident) != noErr) return noErr;
    bool down = GetEventKind(e) == kEventHotKeyPressed;
    if (ident.id == 1 || ident.id == 3) { if (down) key_down_at = GetEventTime(e); else key_up_at = GetEventTime(e); }
    if (ident.id == 1) post(down ? EV_DOWN : EV_UP);
    if (ident.id == 2 && down) post(EV_ESC);
    if (ident.id >= 4 && down) post(EV_SHORTCUT + (int)ident.id - 4);
    if (ident.id == 3) post(down ? EV_DICTATE : EV_UP);
    return noErr;
}

static void wipe_copy(void);
// The icon in the menu bar: the way in when a shortcut is taken, and the way out.
@interface NosBar : NSObject <NSApplicationDelegate>
@end
@implementation NosBar
- (void)open:(id)x { (void)x; post(EV_OPEN); }
- (void)help:(id)x { (void)x; post(EV_HELP); }
- (void)settings:(id)x { (void)x; post(EV_SETTINGS); }
// Opened again from Finder, Spotlight or the Dock.
- (BOOL)applicationShouldHandleReopen:(NSApplication *)a hasVisibleWindows:(BOOL)v { (void)a; (void)v; post(EV_OPEN); return NO; }
- (void)quit:(id)x { (void)x; wipe_copy(); nos_private_close(); nos_stop(); exit(0); }
@end

static void menu_bar(void) {
    static NosBar *bar;
    bar = [NosBar new];
    NSApp.delegate = bar;
    menu_item = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    menu_item.button.image = [NSImage imageWithSystemSymbolName:@"capsule.fill" accessibilityDescription:@"Jarvis"];
    NSMenu *m = [NSMenu new];
    [m addItemWithTitle:@"Open the menu" action:@selector(open:) keyEquivalent:@""];
    [m addItemWithTitle:@"Settings…" action:@selector(settings:) keyEquivalent:@","];
    [m addItemWithTitle:@"Help" action:@selector(help:) keyEquivalent:@""];
    [m addItem:NSMenuItem.separatorItem];
    [m addItemWithTitle:@"Quit Jarvis" action:@selector(quit:) keyEquivalent:@""];
    for (NSMenuItem *i in m.itemArray) i.target = bar;
    menu_item.menu = m;
}

// ---- the settings window

// Draws what the text says and sends back sentences. It knows no setting by itself.
@interface NosDown : NSView
@end
@implementation NosDown
- (BOOL)isFlipped { return YES; }
@end

static void setting_send(NSString *run);

// A button that takes the next keys pressed: "⌃⌥J".
@interface NosKeys : NSButton
@property(copy) NSString *run, *was;
@property bool taking;
@end
@implementation NosKeys
- (BOOL)acceptsFirstResponder { return YES; }
- (void)take:(id)x { (void)x; self.taking = true; self.was = self.title; self.title = @"Press keys…"; [self.window makeFirstResponder:self]; }
- (void)drop { if (self.taking) { self.taking = false; self.title = self.was; } }
- (BOOL)resignFirstResponder { [self drop]; return [super resignFirstResponder]; }
- (BOOL)took:(NSEvent *)e {
    if (!self.taking) return NO;
    if (e.keyCode == kVK_Escape) { [self drop]; return YES; }
    NSMutableString *s = [self.run mutableCopy];
    NSEventModifierFlags f = e.modifierFlags;
    if (f & NSEventModifierFlagControl) [s appendString:@"control "];
    if (f & NSEventModifierFlagOption) [s appendString:@"option "];
    if (f & NSEventModifierFlagShift) [s appendString:@"shift "];
    if (f & NSEventModifierFlagCommand) [s appendString:@"command "];
    NSString *k = [e charactersByApplyingModifiers:0] ?: @"";
    [s appendString:[k isEqual:@" "] ? @"space" : k.uppercaseString];
    [self drop];
    setting_send(s);
    return YES;
}
- (void)keyDown:(NSEvent *)e { if (![self took:e]) [super keyDown:e]; }
- (BOOL)performKeyEquivalent:(NSEvent *)e { return [self took:e] || [super performKeyEquivalent:e]; }
@end

@interface NosSettings : NSWindow <NSToolbarDelegate, NSTextFieldDelegate>
@property NSInteger page;
@property(copy) NSArray<NSArray<NSString *> *> *rows;
@property NSScrollView *scroll;
@property NSTextField *news;
@end
static NosSettings *settings_window;
static NSString *setting_run = @"";
static NSString *const TAB_NAMES[] = {@"General", @"Voice", @"AI", @"Keys", @"Nudges", @"Apps"};
static NSString *const TAB_SIGNS[] = {@"gearshape", @"waveform", @"sparkles", @"command", @"heart", @"square.grid.2x2"};
enum { TAB_COUNT = 6 };

static void setting_send(NSString *run) { setting_run = run ?: @""; post(EV_SET); }

static NSTextField *line_of(NSString *t, CGFloat size, NSColor *c, CGFloat wide) {
    NSTextField *l = [NSTextField wrappingLabelWithString:t];
    l.font = [NSFont systemFontOfSize:size];
    l.textColor = c;
    l.selectable = NO;
    l.preferredMaxLayoutWidth = wide;
    NSSize s = [l.cell cellSizeForBounds:NSMakeRect(0, 0, wide, 10000)];
    l.frame = NSMakeRect(0, 0, wide, ceil(s.height));
    return l;
}

@implementation NosSettings
- (BOOL)performKeyEquivalent:(NSEvent *)e {
    if ((e.modifierFlags & NSEventModifierFlagDeviceIndependentFlagsMask) == NSEventModifierFlagCommand) {
        if ([self.firstResponder isKindOfClass:NosKeys.class] && [(NosKeys *)self.firstResponder took:e]) return YES;
        NSDictionary *does = @{@"v": @"paste:", @"c": @"copy:", @"x": @"cut:", @"a": @"selectAll:", @"z": @"undo:", @"w": @"performClose:"};
        NSString *what = does[e.charactersIgnoringModifiers ?: @""];
        if (what) return [NSApp sendAction:NSSelectorFromString(what) to:nil from:self];
    }
    return [super performKeyEquivalent:e];
}
- (void)cancelOperation:(id)x { (void)x; [self close]; }
- (NSArray *)names { return [NSArray arrayWithObjects:TAB_NAMES count:TAB_COUNT]; }
- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)t { (void)t; return self.names; }
- (NSArray *)toolbarDefaultItemIdentifiers:(NSToolbar *)t { (void)t; return self.names; }
- (NSArray *)toolbarSelectableItemIdentifiers:(NSToolbar *)t { (void)t; return self.names; }
- (NSToolbarItem *)toolbar:(NSToolbar *)t itemForItemIdentifier:(NSString *)name willBeInsertedIntoToolbar:(BOOL)f {
    (void)t; (void)f;
    NSToolbarItem *i = [[NSToolbarItem alloc] initWithItemIdentifier:name];
    i.label = name;
    i.image = [NSImage imageWithSystemSymbolName:TAB_SIGNS[[self.names indexOfObject:name]] accessibilityDescription:name];
    i.target = self;
    i.action = @selector(turn:);
    return i;
}
- (void)turn:(NSToolbarItem *)i { self.news.stringValue = @""; [self go:(NSInteger)[self.names indexOfObject:i.itemIdentifier]]; }
- (void)go:(NSInteger)page {
    self.page = page;
    self.title = TAB_NAMES[page];
    self.toolbar.selectedItemIdentifier = TAB_NAMES[page];
    [self draw];
    [self.scroll.documentView scrollPoint:NSZeroPoint];
}
- (NSArray<NSArray<NSString *> *> *)choices:(NSString *)run {
    NSMutableArray *out = [NSMutableArray new];
    for (NSString *c in [run componentsSeparatedByString:@"|"]) {
        NSRange eq = [c rangeOfString:@"="];
        if (eq.length) [out addObject:@[[c substringToIndex:eq.location], [c substringFromIndex:NSMaxRange(eq)]]];
    }
    return out;
}
- (void)switched:(NSSwitch *)s { NSArray *r = [self.rows[(NSUInteger)s.tag][5] componentsSeparatedByString:@"|"]; setting_send(r[s.state == NSControlStateValueOn ? 0 : 1]); }
- (void)picked:(NSPopUpButton *)p { NSArray *c = [self choices:self.rows[(NSUInteger)p.tag][5]]; NSUInteger i = (NSUInteger)p.indexOfSelectedItem; if (i < c.count) setting_send(c[i][1]); }
- (void)pressed:(NSButton *)b { setting_send(self.rows[(NSUInteger)b.tag][5]); }
- (void)entered:(NSTextField *)f {
    NSString *t = [f.stringValue stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSArray *r = self.rows[(NSUInteger)f.tag];
    if (t.length && ![t isEqual:r[3]]) setting_send([r[5] stringByAppendingString:t]);
}
- (void)draw {
    const CGFloat W = 600, L = 28, right = W - 28;
    NosDown *d = [[NosDown alloc] initWithFrame:NSMakeRect(0, 0, W, 100)];
    CGFloat y = 18;
    for (NSUInteger i = 0; i < self.rows.count; i++) {
        NSArray<NSString *> *r = self.rows[i];
        if (r[0].integerValue != self.page) continue;
        NSString *kind = r[1];
        if ([kind isEqual:@"head"]) {
            NSTextField *h = line_of(r[2], 13, NSColor.labelColor, W - 2 * L);
            h.font = [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];
            [h setFrameOrigin:NSMakePoint(L, y + 12)];
            [d addSubview:h];
            y += h.frame.size.height + 22;
            continue;
        }
        NSControl *c = nil;
        CGFloat wide = 0;
        if ([kind isEqual:@"switch"]) {
            NSSwitch *s = [NSSwitch new];
            s.state = [r[3] isEqual:@"on"] ? NSControlStateValueOn : NSControlStateValueOff;
            s.action = @selector(switched:);
            c = s;
        } else if ([kind isEqual:@"pick"]) {
            NSPopUpButton *p = [NSPopUpButton new];
            for (NSArray *o in [self choices:r[5]]) [p addItemWithTitle:o[0]];
            if (r[3].length) [p selectItemWithTitle:r[3]]; else { [p insertItemWithTitle:@"Not chosen yet" atIndex:0]; [p selectItemAtIndex:0]; }
            p.action = @selector(picked:);
            c = p;
            wide = 170;
        } else if ([kind isEqual:@"field"]) {
            NSTextField *f = [NSTextField textFieldWithString:r[3]];
            if (!r[3].length) f.placeholderString = r[4];
            f.action = @selector(entered:);
            [(NSTextFieldCell *)f.cell setSendsActionOnEndEditing:NO];
            c = f;
            wide = r[3].length ? 200 : 380;
        } else if ([kind isEqual:@"button"]) {
            c = [NSButton buttonWithTitle:r[3] target:nil action:@selector(pressed:)];
        } else if ([kind isEqual:@"keys"]) {
            NosKeys *k = [NosKeys buttonWithTitle:r[3] target:nil action:nil];
            k.run = r[5];
            k.target = k;
            k.action = @selector(take:);
            c = k;
            wide = 130;
        } else if (r[3].length) {
            c = [NSTextField labelWithString:r[3]];
            ((NSTextField *)c).textColor = NSColor.secondaryLabelColor;
        }
        c.tag = (NSInteger)i;
        if (c && ![kind isEqual:@"keys"]) c.target = self;
        c.accessibilityLabel = r[2];
        [c sizeToFit];
        NSSize size = c ? c.frame.size : NSZeroSize;
        if (wide) size.width = wide;
        CGFloat room = right - L - size.width - 18;
        NSTextField *l = line_of(r[2], 13, NSColor.labelColor, room);
        bool example = [kind isEqual:@"field"] && !r[3].length;
        NSTextField *note = r[4].length && !example ? line_of(r[4], 11, NSColor.secondaryLabelColor, room) : nil;
        CGFloat tall = l.frame.size.height + (note ? note.frame.size.height + 2 : 0);
        CGFloat row = MAX(tall, size.height) + 16;
        [l setFrameOrigin:NSMakePoint(L, y + (row - tall) / 2)];
        [d addSubview:l];
        if (note) { [note setFrameOrigin:NSMakePoint(L, y + (row - tall) / 2 + l.frame.size.height + 2)]; [d addSubview:note]; }
        if (c) { c.frame = NSMakeRect(right - size.width, y + (row - size.height) / 2, size.width, size.height); [d addSubview:c]; }
        y += row;
        NSBox *rule = [[NSBox alloc] initWithFrame:NSMakeRect(L, y, right - L, 1)];
        rule.boxType = NSBoxSeparator;
        [d addSubview:rule];
        y += 1;
    }
    [d setFrameSize:NSMakeSize(W, MAX(y + 14, self.scroll.contentSize.height))];
    self.scroll.documentView = d;
}
@end

static void settings_say(NSString *t) { settings_window.news.stringValue = [t stringByReplacingOccurrencesOfString:@"\n" withString:@"  "]; }
void nos_in_settings(uint64_t on) { in_settings = on != 0; if (on) settings_say(@""); }
uint64_t nos_setting_did(uint8_t *out, size_t cap) { NSString *s = setting_run; setting_run = @""; return give(s, out, cap); }

// ---- the tour

// Its page is two files inside the app, with no way out to the internet. It says what was pressed; the rest is decided elsewhere.
@interface NosTour : NSPanel <WKNavigationDelegate, WKScriptMessageHandler>
@property WKWebView *web;
@property NSMutableDictionary *page;
@property BOOL ready;
@property NSMutableArray<NSString *> *said;
@end
static NosTour *tour;
@implementation NosTour
- (BOOL)canBecomeKeyWindow { return YES; }
- (void)userContentController:(WKUserContentController *)c didReceiveScriptMessage:(WKScriptMessage *)m {
    (void)c;
    if (![m.body isKindOfClass:NSString.class] || self.said.count > 200) return;
    [self.said addObject:m.body];
    post(EV_TOUR);
}
- (void)run:(NSString *)js { if (self.ready) [self.web evaluateJavaScript:js completionHandler:nil]; }
- (NSString *)json:(id)x { return [[NSString alloc] initWithData:[NSJSONSerialization dataWithJSONObject:x options:0 error:nil] encoding:NSUTF8StringEncoding]; }
- (void)draw { [self run:[NSString stringWithFormat:@"tour.show(%@)", [self json:self.page]]]; }
- (void)webView:(WKWebView *)w didFinishNavigation:(WKNavigation *)n { (void)w; (void)n; self.ready = YES; [self draw]; }
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)w { (void)w; self.ready = NO; [self load]; }
- (void)webView:(WKWebView *)w decidePolicyForNavigationAction:(WKNavigationAction *)a decisionHandler:(void (^)(WKNavigationActionPolicy))ok { (void)w; ok([a.request.URL.absoluteString isEqual:@"about:blank"] ? WKNavigationActionPolicyAllow : WKNavigationActionPolicyCancel); }
- (void)load {
    NSString *(^file)(NSString *) = ^(NSString *n) { return [NSString stringWithContentsOfFile:[NSBundle.mainBundle.resourcePath stringByAppendingPathComponent:n] encoding:NSUTF8StringEncoding error:nil] ?: @""; };
    [self.web loadHTMLString:[NSString stringWithFormat:@"<!DOCTYPE html><meta charset=utf-8><meta http-equiv=Content-Security-Policy content=\"default-src 'none';style-src 'unsafe-inline';script-src 'unsafe-inline'\">"
        "<style>%@%@ html,body{margin:0;height:100%%;overflow:hidden;background:#222}</style><body><script>%@</script><script>%@</script>", file(@"pets.css"), file(@"tour.css"), file(@"pets.js"), file(@"tour.js")] baseURL:nil];
}
@end

// Pairs of "name", "value". Only "field" changes the practice text of the page that is open; nothing closes the tour.
void nos_tour(const uint8_t *text, size_t n) {
    if (!n) { [tour.said removeAllObjects]; [tour orderOut:nil]; return; }
    NSArray<NSString *> *p = [str(text, n) componentsSeparatedByString:@"\x1f"];
    bool only_field = [p[0] isEqual:@"field"];
    if (test_board) return;
    if (!tour) {
        tour = [[NosTour alloc] initWithContentRect:NSMakeRect(0, 0, 640, 460) styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
        tour.level = NSFloatingWindowLevel;
        tour.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary;
        tour.opaque = NO;
        tour.backgroundColor = NSColor.clearColor;
        tour.hidesOnDeactivate = NO;
        tour.movableByWindowBackground = YES;
        tour.title = @"Jarvis tour";
        tour.said = [NSMutableArray new];
        WKWebViewConfiguration *c = [WKWebViewConfiguration new];
        c.websiteDataStore = WKWebsiteDataStore.nonPersistentDataStore;
        [c.userContentController addScriptMessageHandler:tour name:@"tour"];
        tour.web = [[WKWebView alloc] initWithFrame:NSMakeRect(0, 0, 640, 460) configuration:c];
        tour.web.navigationDelegate = tour;
        NSView *v = [[NSView alloc] initWithFrame:tour.web.frame];
        v.wantsLayer = YES;
        v.layer.cornerRadius = 18;
        v.layer.masksToBounds = YES;
        [v addSubview:tour.web];
        tour.contentView = v;
    }
    NSMutableDictionary *d = only_field ? [tour.page mutableCopy] : [NSMutableDictionary new];
    NSMutableArray *keys = [NSMutableArray new], *cards = [NSMutableArray new];
    for (NSUInteger i = 0; i + 1 < p.count; i += 2) {
        NSString *k = p[i], *v = p[i + 1];
        if ([k isEqual:@"key"]) [keys addObject:v];
        else if ([k isEqual:@"card"]) [cards addObject:[@{@"title": v} mutableCopy]];
        else if ([k isEqual:@"about"]) cards.lastObject[@"text"] = v;
        else if ([k isEqual:@"step"] || [k isEqual:@"total"]) d[k] = @(v.integerValue);
        else if ([k isEqual:@"hold"] || [k isEqual:@"last"] || [k isEqual:@"pick"]) d[k] = @(v.length > 0);
        else d[k] = v;
    }
    if (keys.count) d[@"keys"] = keys;
    if (cards.count) d[@"cards"] = cards;
    tour.page = d;
    if (!tour.web.URL && !tour.ready) [tour load]; else [tour draw];
    if (!tour.visible) {
        NSRect s = (NSScreen.mainScreen ?: NSScreen.screens.firstObject).visibleFrame;
        // Below the middle: the box opens above it.
        [tour setFrameOrigin:NSMakePoint(NSMidX(s) - 320, NSMinY(s) + MAX(20, (s.size.height - 460) * 0.18))];
    }
    [tour makeKeyAndOrderFront:nil];
    [tour makeFirstResponder:tour.web];
}
void nos_tour_done(const uint8_t *text, size_t n) { if (tour) [tour run:[NSString stringWithFormat:@"tour.done(%@[0])", [tour json:@[str(text, n)]]]]; }
uint64_t nos_tour_did(uint8_t *out, size_t cap) {
    if (!tour.said.count) return 0;
    NSString *s = tour.said[0];
    [tour.said removeObjectAtIndex:0];
    return give(s, out, cap);
}
uint64_t nos_on_tour(void) { return test_board || tour.keyWindow ? 1 : 0; }

uint64_t nos_login(uint64_t on) {
    SMAppService *me = SMAppService.mainAppService;
    if (test_board) return 0;
    if (on == 1) [me registerAndReturnError:nil];
    if (on == 0) [me unregisterAndReturnError:nil];
    return me.status == SMAppServiceStatusEnabled ? 1 : 0;
}

void nos_settings(const uint8_t *text, size_t n, uint64_t show) {
    if (!show && !settings_window.visible) return;
    NSMutableArray *rows = [NSMutableArray new];
    for (NSString *l in [str(text, n) componentsSeparatedByString:@"\x1e"]) {
        NSArray *p = [l componentsSeparatedByString:@"\x1f"];
        if (p.count == 6) [rows addObject:p];
    }
    if (!settings_window) {
        NosSettings *w = [[NosSettings alloc] initWithContentRect:NSMakeRect(0, 0, 600, 470)
                                                       styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable backing:NSBackingStoreBuffered defer:NO];
        w.releasedWhenClosed = NO;
        w.scroll = [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 40, 600, 430)];
        w.scroll.hasVerticalScroller = YES;
        w.scroll.drawsBackground = NO;
        w.scroll.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        [w.contentView addSubview:w.scroll];
        w.news = [NSTextField labelWithString:@""];
        w.news.frame = NSMakeRect(28, 11, 544, 18);
        w.news.font = [NSFont systemFontOfSize:12];
        w.news.textColor = NSColor.secondaryLabelColor;
        w.news.lineBreakMode = NSLineBreakByTruncatingTail;
        [w.contentView addSubview:w.news];
        NSToolbar *t = [[NSToolbar alloc] initWithIdentifier:@"settings"];
        t.delegate = w;
        t.displayMode = NSToolbarDisplayModeIconAndLabel;
        w.toolbar = t;
        w.toolbarStyle = NSWindowToolbarStylePreference;
        [w center];
        settings_window = w;
    }
    settings_window.rows = rows;
    if (!show) { NSPoint at = settings_window.scroll.contentView.bounds.origin; [settings_window draw]; [settings_window.scroll.documentView scrollPoint:at]; return; }
    settings_say(@"");
    [settings_window go:(NSInteger)MIN(show - 1, (uint64_t)TAB_COUNT - 1)];
    if (test_board) return;
    [NSApp activateIgnoringOtherApps:YES];
    [settings_window makeKeyAndOrderFront:nil];
    [settings_window makeFirstResponder:nil];
}

uint64_t nos_settings_picture(const uint8_t *path, size_t n, uint64_t page) {
    (void)page;
    if (!settings_window) return 1;
    NSView *v = settings_window.contentView.superview ?: settings_window.contentView;
    [v layoutSubtreeIfNeeded];
    [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.3]];
    NSBitmapImageRep *rep = [v bitmapImageRepForCachingDisplayInRect:v.bounds];
    if (!rep) return 1;
    [v cacheDisplayInRect:v.bounds toBitmapImageRep:rep];
    return [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:str(path, n) atomically:YES] ? 0 : 1;
}

// Until 0.8 this app was called NudgeOS. What it kept moves along once, and a link stays for paths that name the old folder.
// The bundle identifier and two names in the Keychain stay, because permissions and Private hang on them.
static void move_in(void) {
    NSString *in = [home() stringByAppendingString:@"/Library/Application Support/"];
    const char *old = [in stringByAppendingString:@"NudgeOS"].fileSystemRepresentation, *new = [in stringByAppendingString:@"Jarvis"].fileSystemRepresentation;
    struct stat a, b;
    rmdir(new); // only goes when it is empty
    if (lstat(new, &b) == 0 || lstat(old, &a) != 0 || !S_ISDIR(a.st_mode)) return;
    if (rename(old, new) == 0) symlink("Jarvis", old);
}

uint64_t nos_start(void) {
    move_in();
    queue = [NSMutableArray new];
    overheard = [NSMutableArray new];
    speech = dispatch_queue_create("jarvis.speech", DISPATCH_QUEUE_SERIAL);
    [NSApplication sharedApplication];
    // JARVIS_IN_DOCK=1 shows it in the Dock, so screen-testing tools can find it.
    [NSApp setActivationPolicy:getenv("JARVIS_IN_DOCK") ? NSApplicationActivationPolicyRegular : NSApplicationActivationPolicyAccessory];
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
    make_box();
    panel.contentView = view;
        [NSNotificationCenter.defaultCenter addObserverForName:NSWindowDidResignKeyNotification object:panel queue:nil usingBlock:^(NSNotification *n) {
            (void)n;
            if (panel.typing && !picking) left_box();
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

static void sound_in(AVAudioPCMBuffer *b);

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
    if (!err && out.frameLength) sound_in(out);
}

static AVAudioFormat *mono16k(void) {
    return [[AVAudioFormat alloc] initWithCommonFormat:AVAudioPCMFormatFloat32 sampleRate:RATE channels:1 interleaved:NO];
}

// One microphone for three uses: talking with the keys held, listening all the time, and recording.
static bool ears_on;            // listening all the time
static AVAudioFile *tape;       // the recording being made
static NSString *tape_path;
#define EAR_MAX (RATE * 20)
#define PRE (RATE * 3 / 10)
static float ear[EAR_MAX + PRE], before[PRE];
static size_t ear_n, before_n, still;
static float hush = 0.003f;     // how loud this room is when nobody speaks
static float top;              // how loud this voice is
static bool talking;
#define EARLY (RATE / 5)        // 0.2 s of quiet: look at the words already
#define PAUSE (RATE * 6 / 10)   // 0.6 s: that was the end of it
static int hearing;             // pieces waiting for the speech engine

static void ear_drop(void) {
    memset(ear, 0, sizeof ear);
    memset(before, 0, sizeof before);
    ear_n = before_n = still = 0;
    talking = false;
}

static uint64_t turn;           // goes up with every sound of a voice, so an early reading knows it is old
static uint64_t voice_ms;       // when a voice was last heard
static uint64_t read_turn;      // the early reading: for which turn, and its words
static NSString *read_words;
static uint64_t early_turn;     // the turn of the early words waiting to be looked at
static NSString *early_words = @"";

static NSString *to_words(const float *p, size_t n) {
    struct transcribe_run_params rp;
    transcribe_run_params_init(&rp);
    if (!session || transcribe_run(session, p, (int)n, &rp) != TRANSCRIBE_OK) return @"";
    NSString *got = [NSString stringWithUTF8String:transcribe_full_text(session) ?: ""] ?: @"";
    return [got stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

// To words, and the sound is gone. `early` is in the middle of a pause that may be the end: those words are only
// looked at, and used again if nothing more comes. Sound with no voice in it never gets this far.
static void ear_send(bool early) {
    size_t n = ear_n;
    pthread_mutex_lock(&lock);
    uint64_t mine = turn;
    bool busy = hearing > (early ? 0 : 3);
    if (!busy) hearing++;
    pthread_mutex_unlock(&lock);
    float *copy = !busy && n >= RATE * 4 / 10 ? malloc(n * sizeof(float)) : NULL;
    if (copy) memcpy(copy, ear, n * sizeof(float));
    if (!early) ear_drop();
    if (!copy) {
        pthread_mutex_lock(&lock);
        if (!busy) hearing--;
        pthread_mutex_unlock(&lock);
        return;
    }
    dispatch_async(speech, ^{
        pthread_mutex_lock(&lock);
        NSString *got = !early && read_words && read_turn == mine ? read_words : nil;
        bool old = early && turn != mine;
        pthread_mutex_unlock(&lock);
        if (!got && !old) got = to_words(copy, n);
        if (test_board && getenv("JARVIS_TEST_HEARD")) fprintf(stderr, "(heard%s, %.1f s) %s\n", early ? " early" : "", n / (double)RATE, got.UTF8String ?: "");
        memset(copy, 0, n * sizeof(float));
        free(copy);
        pthread_mutex_lock(&lock);
        hearing--;
        bool send = got.length && !old;
        if (early) {
            old = old || turn != mine;
            send = send && !old;
            if (send) { read_words = got; read_turn = mine; early_words = got; early_turn = mine; }
        } else {
            read_words = nil;
            if (send) [overheard addObject:got];
        }
        pthread_mutex_unlock(&lock);
        if (send) post(early ? EV_EARLY : EV_HEARD);
    });
}

// The words so far, while the pause still lasts. Nothing when talk went on.
uint64_t nos_early(uint8_t *out, size_t cap) {
    pthread_mutex_lock(&lock);
    NSString *s = early_turn == turn ? early_words : @"";
    early_words = @"";
    pthread_mutex_unlock(&lock);
    return give(s, out, cap);
}

// They were enough: the same sound does not come again.
static bool taken;
void nos_early_took(void) {
    pthread_mutex_lock(&lock);
    if (early_turn == turn) taken = true;
    pthread_mutex_unlock(&lock);
}

// Pieces of talk that are not words yet.
uint64_t nos_hears(void) {
    pthread_mutex_lock(&lock);
    uint64_t n = (uint64_t)MAX(hearing, 0) + overheard.count;
    pthread_mutex_unlock(&lock);
    return n;
}

uint64_t nos_since_voice(void) { return voice_ms ? nos_now_ms() - voice_ms : 0; }

// Splits the sound at pauses, 20 ms at a time. Only talk is kept, and only until it is words.
static void ear_add(const float *p, size_t n) {
    for (size_t at = 0; at < n; at += 320) {
        size_t k = MIN((size_t)320, n - at);
        // Rumble under 150 Hz (a fan, a car) counts little: a voice is above it.
        static float low_y, low_x;
        static size_t run;
        float sum = 0;
        for (size_t i = 0; i < k; i++) {
            low_y = 0.944f * (low_y + p[at + i] - low_x);
            low_x = p[at + i];
            sum += low_y * low_y;
        }
        float loud = sqrtf(sum / k);
        // While somebody talks, much quieter than they are is a pause: the fan or the next table goes on behind it.
        bool voice = loud > MAX(0.006f, hush * 3) && !(talking && loud < top * 0.2f);
        // Shorter than 60 ms is a click, not a voice. In a pause it takes 100 ms: a key on the keyboard does not end it.
        run = voice ? run + 1 : 0;
        voice = run >= (talking ? 5 : 3);
        top = talking ? MAX(top * 0.997f, loud) : loud;
        // The room: quickly down, slowly up, so a fan that starts is soon part of it.
        hush = loud < hush ? hush * 0.9f + loud * 0.1f : MIN(hush * 1.0015f + 0.000001f, 0.05f);
        if (!talking) {
            if (voice) {
                memcpy(ear, before, before_n * sizeof(float));
                ear_n = before_n;
                before_n = 0;
                talking = true;
                still = 0;
            } else {
                // A little from before the first sound, or "Jarvis" would start with "arvis".
                if (before_n + k > PRE) {
                    size_t cut = before_n + k - PRE;
                    memmove(before, before + cut, (before_n - cut) * sizeof(float));
                    before_n -= cut;
                }
                memcpy(before + before_n, p + at, k * sizeof(float));
                before_n += k;
                continue;
            }
        }
        memcpy(ear + ear_n, p + at, k * sizeof(float));
        ear_n += k;
        pthread_mutex_lock(&lock);
        bool gone = taken; // looked at before new talk clears it, so an accepted reading never comes twice
        if (voice) { turn++; voice_ms = nos_now_ms(); taken = false; }
        pthread_mutex_unlock(&lock);
        size_t was = still;
        still = voice ? 0 : still + k;
        if (gone) { ear_drop(); continue; }
        if (was < EARLY && still >= EARLY) ear_send(true);
        if (still >= PAUSE || ear_n + 320 > EAR_MAX) ear_send(false);
    }
}

static void sound_in(AVAudioPCMBuffer *b) {
    const float *p = b.floatChannelData[0];
    size_t n = b.frameLength;
    add_samples(p, n);
    @synchronized (queue) { if (tape) [tape writeFromBuffer:b error:nil]; }
    pthread_mutex_lock(&lock);
    bool keys = recording, all = ears_on || tape;
    pthread_mutex_unlock(&lock);
    // While the keys are held it is for us already, except that a recording keeps everything.
    if (all && (!keys || tape)) ear_add(p, n); else if (talking || before_n) ear_drop();
}

static void engine_down(void) {
    if (!engine) return;
    [engine.inputNode removeTapOnBus:0];
    [engine stop];
    engine = nil;
    ear_drop();
}

static uint64_t engine_up(void) {
    if (engine) return 0;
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
    [in installTapOnBus:0 bufferSize:1024 format:f block:^(AVAudioPCMBuffer *b, AVAudioTime *t) { (void)t; convert(conv, b); }];
    NSError *err = nil;
    if (![engine startAndReturnError:&err]) {
        [in removeTapOnBus:0];
        engine = nil;
        return 2;
    }
    static bool watched;
    if (!watched) {
        watched = true;
        // Another microphone was plugged in or taken away: start again with the one there is now.
        [NSNotificationCenter.defaultCenter addObserverForName:AVAudioEngineConfigurationChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) {
            if (n.object != engine) return;
            engine_down();
            if (ears_on || tape || recording) engine_up();
        }];
    }
    return 0;
}

static void engine_rest(void) { if (!ears_on && !tape && !recording) engine_down(); }

uint64_t nos_mic_start(void) {
    set_recording(true);
    uint64_t r = engine_up();
    if (r) set_recording(false);
    return r;
}

// Listening all the time, on or off. Asked again and again, so a microphone that was away comes back.
uint64_t nos_ears(uint64_t on) {
    bool was = ears_on;
    pthread_mutex_lock(&lock);
    ears_on = on != 0;
    pthread_mutex_unlock(&lock);
    if (was != ears_on && menu_item)
        menu_item.button.image = [NSImage imageWithSystemSymbolName:ears_on ? @"ear" : @"capsule.fill" accessibilityDescription:ears_on ? @"Jarvis, always listening" : @"Jarvis"];
    // A recording goes on without always listening, and its microphone is brought back as well.
    if (!on && !tape) { engine_rest(); return 0; }
    if (test_board || engine) return 0;
    static uint64_t next;
    if (was && nos_now_ms() < next) return 0;
    next = nos_now_ms() + 10000;
    return engine_up();
}

// The oldest piece of talk that is waiting.
uint64_t nos_overheard(uint8_t *out, size_t cap) {
    pthread_mutex_lock(&lock);
    NSString *s = overheard.count ? overheard.firstObject : @"";
    if (overheard.count) [overheard removeObjectAtIndex:0];
    pthread_mutex_unlock(&lock);
    return give(s, out, cap);
}

void nos_test_heard(const uint8_t *text, size_t n) {
    if (!test_board) return;
    pthread_mutex_lock(&lock);
    [overheard addObject:str(text, n)];
    pthread_mutex_unlock(&lock);
}

// For test runs: this file is what the room sounds like. It comes in at the size a microphone gives.
uint64_t nos_test_room(const uint8_t *path, size_t n, uint64_t live) {
    AVAudioFile *file = [[AVAudioFile alloc] initForReading:[NSURL fileURLWithPath:str(path, n)] error:nil];
    if (!file) return 1;
    AVAudioConverter *conv = [[AVAudioConverter alloc] initFromFormat:file.processingFormat toFormat:mono16k()];
    AVAudioPCMBuffer *b = [[AVAudioPCMBuffer alloc] initWithPCMFormat:file.processingFormat frameCapacity:1024];
    dispatch_block_t play = ^{
        while (file.framePosition < file.length && [file readIntoBuffer:b frameCount:1024 error:nil] && b.frameLength) {
            convert(conv, b);
            if (live) usleep((useconds_t)(b.frameLength * 1e6 / file.processingFormat.sampleRate));
        }
        post(EV_TICK);
    };
    if (live) dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INTERACTIVE, 0), play); else play();
    return 0;
}

// A recording goes into this folder, named by its time. It is written as it comes, so a crash loses nothing. Its path, or nothing.
uint64_t nos_record(const uint8_t *folder, size_t fn, uint8_t *out, size_t cap) {
    if (tape) return 0;
    NSString *dir = str(folder, fn);
    [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions: @0700} error:nil];
    NSDateFormatter *df = [NSDateFormatter new];
    df.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    df.dateFormat = @"yyyy-MM-dd HH.mm.ss";
    NSString *p = [dir stringByAppendingPathComponent:[df stringFromDate:NSDate.date]];
    NSURL *u = [NSURL fileURLWithPath:[p stringByAppendingString:@".caf"]];
    AVAudioFile *t = [[AVAudioFile alloc] initForWriting:u settings:@{AVFormatIDKey: @(kAudioFormatLinearPCM), AVSampleRateKey: @RATE, AVNumberOfChannelsKey: @1, AVLinearPCMBitDepthKey: @16}
                                            commonFormat:AVAudioPCMFormatFloat32 interleaved:NO error:nil];
    if (!t) return 0;
    chmod(u.fileSystemRepresentation, 0600);
    @synchronized (queue) { tape = t; }
    tape_path = p;
    if (!test_board && engine_up()) {
        @synchronized (queue) { tape = nil; }
        [NSFileManager.defaultManager removeItemAtURL:u error:nil];
        return 0;
    }
    return give(p, out, cap);
}

// Ends the recording. The big file becomes a small .m4a; if that fails, the big one stays.
void nos_record_stop(void) {
    if (!tape) return;
    // The microphone first, so nothing comes in, then the last words, then the rest goes.
    if (engine) { [engine.inputNode removeTapOnBus:0]; [engine stop]; engine = nil; }
    @synchronized (queue) { tape = nil; }
    if (ear_n) ear_send(false);
    ear_drop();
    if (ears_on && !test_board) engine_up();
    dispatch_async(speech, ^{ post(EV_TAPED); });
    NSURL *from = [NSURL fileURLWithPath:[tape_path stringByAppendingString:@".caf"]], *to = [NSURL fileURLWithPath:[tape_path stringByAppendingString:@".m4a"]];
    AVAssetExportSession *x = [[AVAssetExportSession alloc] initWithAsset:[AVURLAsset assetWithURL:from] presetName:AVAssetExportPresetAppleM4A];
    x.outputURL = to;
    x.outputFileType = AVFileTypeAppleM4A;
    [x exportAsynchronouslyWithCompletionHandler:^{
        if (x.status != AVAssetExportSessionStatusCompleted) return;
        chmod(to.fileSystemRepresentation, 0600);
        [NSFileManager.defaultManager removeItemAtURL:from error:nil];
    }];
}

// A web page, a file or folder, or an app by name. 0 opened, 1 not found.
static NSString *thing_path(NSString *s, bool *app) {
    *app = false;
    if ([s hasPrefix:@"~/"]) return [home() stringByAppendingString:[s substringFromIndex:1]];
    if ([s hasPrefix:@"/"]) return s;
    for (NSString *d in @[@"/Applications", [home() stringByAppendingString:@"/Applications"], @"/System/Applications", @"/System/Applications/Utilities", @"/Applications/Utilities"])
        for (NSString *f in [NSFileManager.defaultManager contentsOfDirectoryAtPath:d error:nil])
            if ([f.pathExtension isEqual:@"app"] && [f.stringByDeletingPathExtension caseInsensitiveCompare:s] == NSOrderedSame) { *app = true; return [d stringByAppendingPathComponent:f]; }
    return nil;
}

uint64_t nos_open_thing(const uint8_t *what, size_t n) {
    NSString *s = str(what, n);
    NSWorkspace *ws = NSWorkspace.sharedWorkspace;
    if ([s hasPrefix:@"http://"] || [s hasPrefix:@"https://"]) {
        NSURL *u = [NSURL URLWithString:s];
        return u && (test_board || [ws openURL:u]) ? 0 : 1;
    }
    bool app;
    NSString *p = thing_path(s, &app);
    if (!p || ![NSFileManager.defaultManager fileExistsAtPath:p]) return 1;
    return test_board || [ws openURL:[NSURL fileURLWithPath:p]] ? 0 : 1;
}

// A file may be a program (.command), and a folder may be an app, so only plain folders count.
uint64_t nos_is_calm(const uint8_t *what, size_t n) {
    NSString *s = str(what, n);
    if ([s hasPrefix:@"http://"] || [s hasPrefix:@"https://"]) return 1;
    bool app, folder = false;
    NSString *p = thing_path(s, &app);
    if (app || !p) return 1;
    NSURL *real = [NSURL fileURLWithPath:p].URLByResolvingSymlinksInPath;
    return [NSFileManager.defaultManager fileExistsAtPath:real.path isDirectory:&folder] && folder && ![NSWorkspace.sharedWorkspace isFilePackageAtPath:real.path] ? 1 : 0;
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
    // The last sound comes first, then the end.
    if (engine && !ears_on && !tape) { [engine.inputNode removeTapOnBus:0]; [engine stop]; engine = nil; }
    pthread_mutex_lock(&lock);
    recording = false;
    level = 0;
    pthread_mutex_unlock(&lock);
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
    menu.field.stringValue = @""; // it is on its way; what is typed from here on is new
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

uint64_t nos_locked(void) {
    if (test_board) return NSProcessInfo.processInfo.environment[@"JARVIS_TEST_LOCKED"] ? 1 : 0;
    NSDictionary *s = CFBridgingRelease(CGSessionCopyCurrentDictionary());
    return !s || [s[@"CGSSessionScreenIsLocked"] boolValue] ? 1 : 0;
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
    if (test_board) [dirs setArray:@[dirs[0]]]; // a test sees only its own stand-ins, never the real ones of this Mac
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
    if ([n isEqual:@"zsh"]) path = @"/bin/zsh"; // a shortcut the person wrote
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
        char dir[] = "/private/tmp/jarvis-tool.XXXXXX";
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
    if (test_board) { grabbed = NSProcessInfo.processInfo.environment[@"JARVIS_TEST_SELECTED"]; if (!grabbed.length) return 3; *size = give(grabbed, out, cap); return 0; }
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

static NSMutableDictionary<NSString *, NSData *> *own_writes; // what this app wrote last, by file

static NSData *digest(const uint8_t *p, size_t n) {
    uint8_t h[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(p, (CC_LONG)n, h);
    return [NSData dataWithBytes:h length:sizeof h];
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
    pthread_mutex_lock(&lock);
    own_writes = own_writes ?: [NSMutableDictionary dictionary];
    if (ok) own_writes[p] = digest(text, tn);
    pthread_mutex_unlock(&lock);
    return ok ? 0 : 1;
}

uint64_t nos_wrote(const uint8_t *path, size_t pn, const uint8_t *text, size_t n) {
    NSString *p = str(path, pn);
    pthread_mutex_lock(&lock);
    bool same = [own_writes[p] isEqual:digest(text, n)];
    pthread_mutex_unlock(&lock);
    return same;
}

int64_t nos_changed_ms(const uint8_t *path, size_t n) {
    struct stat st;
    if (stat(str(path, n).fileSystemRepresentation, &st) != 0) return 1;
    int64_t t = (int64_t)st.st_mtimespec.tv_sec * 1000 + st.st_mtimespec.tv_nsec / 1000000;
    return MAX(t, 1);
}

// Minutes since 1 January 1970 on this Mac's clock.
int64_t nos_minute(void) {
    time_t now = time(NULL);
    struct tm t;
    localtime_r(&now, &t);
    return ((int64_t)now + t.tm_gmtoff) / 60;
}

int64_t nos_today(void) {
    time_t now = time(NULL);
    struct tm t;
    localtime_r(&now, &t);
    return ((int64_t)now + t.tm_gmtoff) / 86400;
}

// ---- an added file

// The words of a dropped or picked file, read on this Mac: text files, PDFs, and pictures with writing in them.
// The first line is its name. 0 done, 1 nothing picked, 2 no words in it, 3 too big, 4 done but only the first part.
uint64_t nos_attached(uint8_t *out, size_t cap, uint64_t *size) {
    *size = 0;
    NSString *path = dropped;
    dropped = nil;
    if (!path && test_board) path = NSProcessInfo.processInfo.environment[@"JARVIS_TEST_FILE"];
    if (!path && !test_board) {
        NSOpenPanel *p = [NSOpenPanel openPanel];
        p.message = @"Pick a text file, a PDF or a picture. It is read on this Mac.";
        p.level = NSStatusWindowLevel + 1;
        picking = true;
        NSRunningApplication *before = NSWorkspace.sharedWorkspace.frontmostApplication;
        [NSApp activateIgnoringOtherApps:YES];
        path = [p runModal] == NSModalResponseOK ? p.URL.path : nil;
        // Back to the app they came from, so a later ⌘V lands there.
        if (before && before.processIdentifier != getpid()) [before activateWithOptions:0];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 600 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
            picking = false;
            if (panel.typing && !panel.isKeyWindow) [panel makeKeyAndOrderFront:nil];
        });
    }
    if (!path) return 1;
    path = path.stringByResolvingSymlinksInPath;
    NSDictionary *is = [NSFileManager.defaultManager attributesOfItemAtPath:path error:nil];
    if (![is[NSFileType] isEqual:NSFileTypeRegular]) return 2;
    if ([is[NSFileSize] unsignedLongLongValue] > 40 << 20) return 3;
    NSString *kind = path.pathExtension.lowercaseString, *text = nil;
    if ([kind isEqual:@"pdf"]) {
        PDFDocument *d = [[PDFDocument alloc] initWithURL:[NSURL fileURLWithPath:path]];
        NSMutableString *all = [NSMutableString new];
        for (NSUInteger i = 0; i < d.pageCount && all.length < 20000; i++) [all appendFormat:@"%@\n", [d pageAtIndex:i].string ?: @""];
        text = all;
    } else if ([@[@"png", @"jpg", @"jpeg", @"heic", @"tiff", @"gif", @"webp", @"bmp"] containsObject:kind]) {
        VNRecognizeTextRequest *r = [VNRecognizeTextRequest new];
        [[[VNImageRequestHandler alloc] initWithURL:[NSURL fileURLWithPath:path] options:@{}] performRequests:@[r] error:nil];
        NSMutableArray *lines = [NSMutableArray new];
        for (VNRecognizedTextObservation *o in r.results) { NSString *l = [o topCandidates:1].firstObject.string; if (l) [lines addObject:l]; }
        text = [lines componentsJoinedByString:@"\n"];
    } else {
        NSData *d = [NSData dataWithContentsOfFile:path];
        const uint8_t *b = d.bytes;
        bool wide = d.length > 1 && ((b[0] == 0xFF && b[1] == 0xFE) || (b[0] == 0xFE && b[1] == 0xFF));
        text = !d ? nil : wide ? [[NSString alloc] initWithData:d encoding:NSUTF16StringEncoding] : [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];
        if (!text && d && !memchr(d.bytes, 0, d.length)) text = [[NSString alloc] initWithData:d encoding:NSWindowsCP1252StringEncoding];
        if ([text rangeOfString:@"\0"].length) text = nil;
    }
    text = [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!text.length) return 2;
    NSString *name = [[path.lastPathComponent componentsSeparatedByCharactersInSet:NSCharacterSet.controlCharacterSet] componentsJoinedByString:@" "];
    // The most that fits in one question, counted in bytes: Hindi letters take three each.
    bool cut = [text lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > 5000;
    if (cut) {
        static uint8_t part[5000];
        text = [[NSString alloc] initWithBytes:part length:give(text, part, sizeof part) encoding:NSUTF8StringEncoding];
    }
    *size = give([NSString stringWithFormat:@"%@\n%@", name, text], out, cap);
    return cut ? 4 : 0;
}

// ---- one look at the screen

// The words of the last look, until they are taken. The picture itself is never kept or written anywhere.
static NSString *seen_words;
static uint64_t look_turn; // the newest look: an older one that comes late is dropped

// Password managers and the login window are left out of the picture.
static bool never_seen(NSString *app, NSString *name) {
    for (NSString *p in @[@"com.1password.", @"com.agilebits.", @"com.apple.Passwords", @"com.apple.keychainaccess", @"com.bitwarden.", @"com.lastpass.", @"com.dashlane.", @"com.apple.SecurityAgent", @"com.apple.loginwindow"])
        if ([app hasPrefix:p]) return true;
    for (NSString *p in @[@"keepass", @"macpass", @"strongbox", @"proton pass", @"enpass", @"nordpass", @"keeper", @"1password", @"bitwarden", @"lastpass", @"dashlane", @"roboform", @"passwords", @"keychain", @"authenticator"])
        if ([name.lowercaseString containsString:p]) return true;
    return false;
}

// Each line belongs to the window on top at that place, so two apps side by side do not mix.
// `windows`: {name, x, y, w, h} from the front to the back, in parts of the picture, from its top left.
static NSString *words_of(CGImageRef img, NSArray<NSArray *> *windows) {
    VNRecognizeTextRequest *r = [VNRecognizeTextRequest new];
    r.recognitionLevel = VNRequestTextRecognitionLevelAccurate;
    r.usesLanguageCorrection = NO; // names and code stay as they are
    [[[VNImageRequestHandler alloc] initWithCGImage:img options:@{}] performRequests:@[r] error:nil];
    NSMutableArray<NSMutableArray *> *found = [NSMutableArray new];
    for (NSUInteger i = 0; i <= windows.count; i++) [found addObject:[NSMutableArray new]];
    for (VNRecognizedTextObservation *o in r.results) {
        NSString *l = [o topCandidates:1].firstObject.string;
        if (!l.length) continue;
        CGRect b = o.boundingBox;
        double x = CGRectGetMidX(b), y = 1 - CGRectGetMidY(b);
        NSUInteger at = windows.count;
        for (NSUInteger i = 0; i < windows.count; i++) {
            CGRect w = CGRectMake([windows[i][1] doubleValue], [windows[i][2] doubleValue], [windows[i][3] doubleValue], [windows[i][4] doubleValue]);
            if (CGRectContainsPoint(w, CGPointMake(x, y))) { at = i; break; }
        }
        double left = at < windows.count ? (CGRectGetMinX(b) - [windows[at][1] doubleValue]) / MAX([windows[at][3] doubleValue], 0.001) : CGRectGetMinX(b);
        double right = at < windows.count ? (CGRectGetMaxX(b) - [windows[at][1] doubleValue]) / MAX([windows[at][3] doubleValue], 0.001) : CGRectGetMaxX(b);
        [found[at] addObject:@[l, @(1 - CGRectGetMaxY(b)), @(left), @(right)]];
    }
    NSMutableArray *out = [NSMutableArray new];
    for (NSUInteger i = 0; i <= windows.count; i++) {
        NSArray *lines = [found[i] sortedArrayUsingComparator:^NSComparisonResult(NSArray *a, NSArray *b) {
            double d = [a[1] doubleValue] - [b[1] doubleValue];
            // The same row: from left to right.
            return fabs(d) < 0.006 ? [a[2] compare:b[2]] : d < 0 ? NSOrderedAscending : NSOrderedDescending;
        }];
        // A list on the left (channels, folders) goes to the end, so it does not cut the talk in pieces.
        NSMutableArray *main = [NSMutableArray new], *side = [NSMutableArray new];
        for (NSArray *l in lines) [[l[2] doubleValue] < 0.24 && [l[3] doubleValue] < 0.32 ? side : main addObject:l[0]];
        // It is only such a list when the rest starts to the right of it. Else these are short lines of the talk,
        // like a name above a message.
        NSUInteger under = 0;
        for (NSArray *l in lines) if ([l[2] doubleValue] < 0.24 && [l[3] doubleValue] >= 0.32) under++;
        if (side.count < 3 || main.count < 3 || under * 5 > main.count) { side = nil; [main removeAllObjects]; for (NSArray *l in lines) [main addObject:l[0]]; }
        if (!main.count) continue;
        NSString *name = i < windows.count ? windows[i][0] : @"Elsewhere on the screen";
        name = [[name componentsSeparatedByCharactersInSet:NSCharacterSet.controlCharacterSet] componentsJoinedByString:@" "];
        NSString *t = [NSString stringWithFormat:@"%@\n%@", name, [main componentsJoinedByString:@"\n"]];
        if (side) t = [t stringByAppendingFormat:@"\n(list on the left)\n%@", [side componentsJoinedByString:@"\n"]];
        [out addObject:[t stringByReplacingOccurrencesOfString:@"\x1e" withString:@" "]];
    }
    return [out componentsJoinedByString:@"\x1e"];
}

static void saw(NSString *words, uint64_t mine) {
    pthread_mutex_lock(&lock);
    bool now = mine == look_turn;
    if (now) seen_words = words ?: @"";
    pthread_mutex_unlock(&lock);
    if (now) post(EV_LOOKED);
}

uint64_t nos_may_look(uint64_t ask) {
    if (test_board) return NSProcessInfo.processInfo.environment[@"JARVIS_TEST_SCREEN"] ? 1 : 0;
    if (CGPreflightScreenCaptureAccess()) return 1;
    if (ask) {
        // The first time macOS shows its own box. After that only its settings page helps.
        CGRequestScreenCaptureAccess();
        [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"]];
    }
    return 0;
}

uint64_t nos_look(void) {
    pthread_mutex_lock(&lock);
    uint64_t mine = ++look_turn;
    seen_words = nil;
    [queue removeObject:@(EV_LOOKED)];
    pthread_mutex_unlock(&lock);
    if (!nos_may_look(0) || nos_locked()) return 1;
    if (test_board) {
        // A picture in place of the screen, and its windows: name|x|y|w|h, split by ";".
        NSDictionary *e = NSProcessInfo.processInfo.environment;
        NSImage *i = [[NSImage alloc] initWithContentsOfFile:e[@"JARVIS_TEST_SCREEN"]];
        CGImageRef img = [i CGImageForProposedRect:NULL context:nil hints:nil];
        NSMutableArray *w = [NSMutableArray new];
        for (NSString *one in [e[@"JARVIS_TEST_WINDOWS"] componentsSeparatedByString:@";"]) {
            NSArray *p = [one componentsSeparatedByString:@"|"];
            if (p.count == 5) [w addObject:p];
        }
        NSString *words = img ? words_of(img, w) : @"";
        // It comes later, as the real one does.
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 300 * NSEC_PER_MSEC), dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ saw(words, mine); });
        return 0;
    }
    pid_t front = app_at_start ?: NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier;
    [SCShareableContent getShareableContentExcludingDesktopWindows:YES onScreenWindowsOnly:YES completionHandler:^(SCShareableContent *c, NSError *err) {
        if (err || !c.displays.count) { saw(@"", mine); return; }
        // Front to back, as macOS lists them.
        NSArray *order = CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements, kCGNullWindowID));
        NSMutableDictionary *by = [NSMutableDictionary new];
        for (SCWindow *w in c.windows) by[@(w.windowID)] = w;
        NSMutableArray<SCWindow *> *shown = [NSMutableArray new];
        CGRect first = CGRectNull;
        for (NSDictionary *d in order) {
            SCWindow *w = by[d[(id)kCGWindowNumber]];
            if (!w || w.windowLayer != 0 || w.owningApplication.processID == getpid() || w.frame.size.width < 80 || w.frame.size.height < 60) continue;
            [shown addObject:w];
            if (CGRectIsNull(first) && w.owningApplication.processID == front) first = w.frame;
        }
        if (CGRectIsNull(first) && shown.count) first = shown[0].frame;
        // The screen their app is on.
        SCDisplay *at = c.displays[0];
        for (SCDisplay *d in c.displays) if (!CGRectIsNull(first) && CGRectContainsPoint(d.frame, CGPointMake(CGRectGetMidX(first), CGRectGetMidY(first)))) at = d;
        NSMutableArray *hide = [NSMutableArray new];
        for (SCRunningApplication *r in c.applications) if (r.processID == getpid() || never_seen(r.bundleIdentifier, r.applicationName)) [hide addObject:r];
        NSMutableArray *names = [NSMutableArray new];
        for (SCWindow *w in shown) {
            if (never_seen(w.owningApplication.bundleIdentifier, w.owningApplication.applicationName)) continue;
            NSString *n = w.owningApplication.applicationName ?: @"";
            if (w.title.length && ![w.title isEqual:n]) n = [n stringByAppendingFormat:@", %@", w.title];
            [names addObject:@[n, @((w.frame.origin.x - at.frame.origin.x) / at.width), @((w.frame.origin.y - at.frame.origin.y) / at.height), @(w.frame.size.width / at.width), @(w.frame.size.height / at.height)]];
        }
        SCContentFilter *f = [[SCContentFilter alloc] initWithDisplay:at excludingApplications:hide exceptingWindows:@[]];
        SCStreamConfiguration *k = [SCStreamConfiguration new];
        k.width = (size_t)(at.width * f.pointPixelScale);
        k.height = (size_t)(at.height * f.pointPixelScale);
        k.showsCursor = NO;
        [SCScreenshotManager captureImageWithFilter:f configuration:k completionHandler:^(CGImageRef img, NSError *e2) {
            if (!img || e2) { saw(@"", mine); return; }
            CGImageRetain(img);
            dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
                saw(words_of(img, names), mine);
                CGImageRelease(img);
            });
        }];
    }];
    return 0;
}

uint64_t nos_seen(uint8_t *out, size_t cap) {
    pthread_mutex_lock(&lock);
    NSString *s = seen_words ?: @"";
    seen_words = nil;
    pthread_mutex_unlock(&lock);
    return give(s, out, cap);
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
    dispatch_once(&once, ^{ writing = dispatch_queue_create("jarvis.writing", DISPATCH_QUEUE_SERIAL); });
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
    char dir[] = "/private/tmp/jarvis.XXXXXX"; // short on purpose: socket paths stop at 103 letters
    if (!mkdtemp(dir)) return false;            // made readable by this user only
    den = @(dir);
    NSString *rules = [NSString stringWithFormat:
        @"(version 1)(allow default)(deny network*)(allow network* (local unix-socket (subpath \"%@\")))"
        @"(deny file-write*)(allow file-write* (subpath \"%@\") (literal \"/dev/null\") (subpath \"/private/var/folders\"))", den, den];
    helper = [NSTask new];
    helper.executableURL = [NSURL fileURLWithPath:@"/bin/sh"];
    helper.arguments = @[@"-c", @"/usr/bin/sandbox-exec -p \"$1\" \"$2\" -m \"$3\" --host \"$4\" --offline --no-ui --reasoning off -c 8192 -np 1 -ngl 99 </dev/null >/dev/null 2>&1 & p=$!; read _; kill $p; wait $p",
                         @"jarvis-writer", rules, server, model, [den stringByAppendingString:@"/s.sock"]];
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
    return [home() stringByAppendingString:test_board ? @"/Library/Application Support/Jarvis/private-sample.bin" : @"/Library/Application Support/Jarvis/private.bin"];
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

uint64_t nos_clouds(uint8_t *out, size_t cap) {
    NSFileManager *fm = NSFileManager.defaultManager;
    NSMutableArray *rows = [NSMutableArray new];
    void (^add)(NSString *, NSString *, NSString *) = ^(NSString *name, NSString *who, NSString *in) {
        BOOL dir = NO;
        NSString *row = [NSString stringWithFormat:@"%@\t%@\t%@/Jarvis", name, who, in];
        if ([fm fileExistsAtPath:in isDirectory:&dir] && dir && [row componentsSeparatedByString:@"\t"].count == 3 && ![row containsString:@"\n"]) [rows addObject:row];
    };
    NSString *cloud = [home() stringByAppendingString:@"/Library/CloudStorage"];
    for (NSString *n in [[fm contentsOfDirectoryAtPath:cloud error:nil] sortedArrayUsingSelector:@selector(compare:)]) {
        NSString *in = [cloud stringByAppendingPathComponent:n];
        if ([n hasPrefix:@"GoogleDrive-"]) add(@"Google Drive", [n substringFromIndex:12], [in stringByAppendingString:@"/My Drive"]);
        else if ([n hasPrefix:@"Dropbox"]) add(@"Dropbox", @"", in);
        else if ([n hasPrefix:@"OneDrive"]) add(@"OneDrive", @"", in);
    }
    add(@"iCloud Drive", @"your Apple account", [home() stringByAppendingString:@"/Library/Mobile Documents/com~apple~CloudDocs"]);
    return give([rows componentsJoinedByString:@"\n"], out, cap);
}

uint64_t nos_make_folder(const uint8_t *path, size_t n) {
    return [NSFileManager.defaultManager createDirectoryAtPath:str(path, n) withIntermediateDirectories:YES attributes:nil error:nil] ? 0 : 1;
}

uint64_t nos_backup_pick(uint64_t file, uint8_t *out, size_t cap) {
    if (test_board) {
        NSString *dir = NSProcessInfo.processInfo.environment[@"JARVIS_TEST_BACKUP"];
        if (file == 3) return give(NSProcessInfo.processInfo.environment[@"JARVIS_TEST_PICK"] ?: @"", out, cap);
        if (!file || !dir) return give(dir ?: @"", out, cap);
        for (NSString *n in [[NSFileManager.defaultManager contentsOfDirectoryAtPath:dir error:nil] sortedArrayUsingSelector:@selector(compare:)])
            if ([n hasPrefix:file == 2 ? @"Jarvis private " : @"Jarvis 2"]) return give([dir stringByAppendingPathComponent:n], out, cap);
        return 0;
    }
    NSOpenPanel *p = [NSOpenPanel openPanel];
    p.canChooseFiles = file != 0;
    p.canChooseDirectories = file == 0;
    p.canCreateDirectories = file == 0;
    p.message = file == 3 ? @"Pick a model file ending in .gguf. Use only files from people you trust." : file ? @"Pick the Jarvis backup file." : @"Where should the locked backup go? A Google Drive or iCloud Drive folder keeps it safe if this Mac is lost.";
    p.prompt = file == 3 ? @"Use this model" : file ? @"Restore" : @"Back up here";
    [NSApp activateIgnoringOtherApps:YES];
    if ([p runModal] != NSModalResponseOK || !p.URL.path) return 0;
    return give(p.URL.path, out, cap);
}

// kind 0 opens a backup; 1 makes the everyday password and stores its keys; 2 makes one for Private; 3 opens the
// sync of another Mac; 4 makes one for sync, with its keys only in memory.
// 0 done, 1 cancelled, 2 could not.
uint64_t nos_backup_password(uint64_t kind) {
    bool makes = kind && kind != 3;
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
    if (test_board) word = NSProcessInfo.processInfo.environment[@"JARVIS_TEST_PASSWORD"] ?: @"";
    NSString *more = kind == 4 ? @"At least 12 characters. You type the same one on each of your Macs. If another Mac already syncs here, press Cancel and wait until the drive has loaded its file." : kind == 3 ? @"The one you chose on your other Mac. If you used its backup password, type that." : makes ? @"At least 12 characters. Write it down somewhere safe: without it nobody can open the backup, not even you." : @"The recovery password you chose for this backup.";
    while (!word) {
        NSAlert *a = [NSAlert new];
        a.messageText = kind == 1 ? @"Choose a recovery password" : kind == 2 ? @"Choose a recovery password for Private" : kind == 4 ? @"Choose a sync password" : kind == 3 ? @"Sync password" : @"Recovery password";
        a.informativeText = more;
        [a addButtonWithTitle:kind >= 3 ? @"Sync" : kind ? @"Back up" : @"Restore"];
        [a addButtonWithTitle:@"Cancel"];
        NSSecureTextField *one = [[NSSecureTextField alloc] initWithFrame:NSMakeRect(0, makes ? 32 : 0, 260, 24)];
        NSSecureTextField *two = [[NSSecureTextField alloc] initWithFrame:NSMakeRect(0, 0, 260, 24)];
        one.placeholderString = @"Password";
        two.placeholderString = @"Again";
        NSView *v = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 260, makes ? 56 : 24)];
        [v addSubview:one];
        if (makes) { [v addSubview:two]; one.nextKeyView = two; }
        a.accessoryView = v;
        a.window.initialFirstResponder = one;
        [NSApp activateIgnoringOtherApps:YES];
        if ([a runModal] != NSAlertFirstButtonReturn) return 1;
        if (makes && one.stringValue.length < 12) { more = @"That is too short. Use at least 12 characters, such as four words in a row."; continue; }
        if (makes && ![one.stringValue isEqualToString:two.stringValue]) { more = @"The two did not match. Type it twice."; continue; }
        word = one.stringValue;
    }
    if (!word.length) return 1;
    bword = [[word dataUsingEncoding:NSUTF8StringEncoding] mutableCopy];
    if (!makes) return 0;
    if (SecRandomCopyBytes(kSecRandomDefault, sizeof bsalt, bsalt) != errSecSuccess || !bderive()) return 2;
    word_forget();
    return kind == 1 && !bstore() ? 2 : 0;
}

static NSData *locked_text(const uint8_t *salt, const uint8_t *keys, const uint8_t *text, size_t n) {
    NSMutableData *d = [NSMutableData dataWithBytes:BMAGIC length:4];
    uint8_t iv[kCCBlockSizeAES128], seal[SEAL];
    if (SecRandomCopyBytes(kSecRandomDefault, sizeof iv, iv) != errSecSuccess) return nil;
    [d appendBytes:salt length:sizeof bsalt];
    [d appendBytes:iv length:sizeof iv];
    size_t head = d.length, got = 0;
    [d increaseLengthBy:n + kCCBlockSizeAES128];
    if (CCCrypt(kCCEncrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding, keys, 32, iv, text, n, (uint8_t *)d.mutableBytes + head, d.length - head, &got) != kCCSuccess) return nil;
    d.length = head + got;
    CCHmac(kCCHmacAlgSHA256, keys + 32, 32, d.bytes, d.length, seal);
    [d appendBytes:seal length:sizeof seal];
    return d;
}

static bool is_locked_file(NSData *d) { return d.length >= 4 + sizeof bsalt + 2 * kCCBlockSizeAES128 + SEAL && !memcmp(d.bytes, BMAGIC, 4); }

// nil when the key is another one or the file is damaged.
static NSData *opened_text(NSData *d, const uint8_t *keys) {
    if (!is_locked_file(d)) return nil;
    const uint8_t *b = d.bytes;
    size_t head = 4 + sizeof bsalt + kCCBlockSizeAES128, body = d.length - SEAL, got = 0;
    uint8_t seal[SEAL];
    CCHmac(kCCHmacAlgSHA256, keys + 32, 32, b, body, seal);
    NSMutableData *out = [NSMutableData dataWithLength:body - head];
    if (timingsafe_bcmp(seal, b + body, SEAL) || CCCrypt(kCCDecrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding, keys, 32, b + 4 + sizeof bsalt, b + head, body - head, out.mutableBytes, out.length, &got) != kCCSuccess) return nil;
    out.length = got;
    return out;
}

// 0 written, 1 the folder is gone, 2 no key on this Mac, 3 could not write.
uint64_t nos_backup_write(const uint8_t *folder, size_t fn, const uint8_t *day, size_t dn, const uint8_t *text, size_t n, uint64_t private_one) {
    NSString *dir = str(folder, fn);
    BOOL is_dir = NO;
    NSFileManager *fm = NSFileManager.defaultManager;
    if (![fm fileExistsAtPath:dir isDirectory:&is_dir] || !is_dir) return 1;
    if (!private_one && !bload()) return 2;
    NSData *d = locked_text(bsalt, bkeys, text, n);
    if (!d) return 3;
    // The salt names this Mac's own backups, so two Macs can share a folder.
    NSString *mine = [NSString stringWithFormat:@" %02x%02x%02x%02x.jarvisbackup", bsalt[0], bsalt[1], bsalt[2], bsalt[3]];
    NSString *lead = private_one ? @"Jarvis private " : @"Jarvis ";
    NSData *p = [[dir stringByAppendingPathComponent:[NSString stringWithFormat:@"%@%@%@", lead, str(day, dn), mine]] dataUsingEncoding:NSUTF8StringEncoding];
    nos_backup_close();
    if (nos_write_file(p.bytes, p.length, d.bytes, d.length)) return 3;
    if (private_one) return 0;
    // Keeps this Mac's newest 14 and touches nothing else.
    NSMutableArray<NSString *> *old = [NSMutableArray array];
    for (NSString *f in [fm contentsOfDirectoryAtPath:dir error:nil]) if ([f hasPrefix:@"Jarvis 2"] && [f hasSuffix:mine] && f.length == lead.length + 10 + mine.length) [old addObject:f];
    [old sortUsingSelector:@selector(compare:)];
    for (NSUInteger i = 0; i + 14 < old.count; i++) [fm removeItemAtPath:[dir stringByAppendingPathComponent:old[i]] error:nil];
    return 0;
}

// Uses the password typed just before. 0 opened, 1 not a backup or too big, 2 wrong password or damaged.
uint64_t nos_backup_read(const uint8_t *path, size_t pn, uint8_t *out, size_t cap, uint64_t *size) {
    *size = 0;
    NSData *d = [NSData dataWithContentsOfFile:str(path, pn)];
    const uint8_t *b = d.bytes;
    if (!is_locked_file(d) || d.length > cap) { nos_backup_close(); return 1; }
    memcpy(bsalt, b + 4, sizeof bsalt);
    NSData *open = bderive() ? opened_text(d, bkeys) : nil;
    nos_backup_close();
    if (!open) return 2;
    memcpy(out, open.bytes, open.length);
    *size = open.length;
    return 0;
}

// ---- sync: each Mac writes one locked file into the shared folder and reads those of the others
//
// The same lock as the backup. All Macs share one salt, so the keys are the same everywhere: the first Mac makes it, the
// others take it from its file and prove the password on it. The keys stay in the Keychain of each Mac.

static uint8_t skeys[80]; // salt, then keys
static bool shas;
static NSMutableDictionary<NSString *, NSString *> *sseen; // file: when and how big it was at the last look
static NSMutableSet<NSString *> *sshut;                    // files that did not open
static NSMutableArray<NSData *> *scame;
static NSMutableDictionary<NSString *, NSData *> *lcame; // the newest of each Mac, not looked at yet
static NSMutableDictionary<NSString *, NSString *> *lsent; // when it was sent
static NSData *swrote;                                     // the ledger that is in the folder now
static uint64_t sstate, smacs, sshut_n;
static NSDate *slast; // when another Mac last wrote
static bool sbusy;
#define SYNC_END @".jarvissync"

int64_t nos_clock_ms(void) { return (int64_t)(NSDate.date.timeIntervalSince1970 * 1000); }

static NSDictionary *sitem(void) { return @{(id)kSecClass: (id)kSecClassGenericPassword, (id)kSecAttrService: @"NudgeOS Sync", (id)kSecAttrAccount: @"key"}; }
static NSString *stest(void) { return [home() stringByAppendingPathComponent:@".test-sync-key"]; } // the Keychain of test runs

static bool sload(void) {
    if (shas) return true;
    NSData *d = test_board ? [NSData dataWithContentsOfFile:stest()] : nil;
    if (!test_board) {
        NSMutableDictionary *ask = [sitem() mutableCopy];
        ask[(id)kSecReturnData] = @YES;
        CFTypeRef got = NULL;
        if (SecItemCopyMatching((CFDictionaryRef)ask, &got) != errSecSuccess) return false;
        d = CFBridgingRelease(got);
    }
    if (d.length != sizeof skeys) return false;
    memcpy(skeys, d.bytes, sizeof skeys);
    return shas = true;
}

static bool sstore(void) {
    memcpy(skeys, bsalt, sizeof bsalt);
    memcpy(skeys + sizeof bsalt, bkeys, sizeof bkeys);
    NSData *d = [NSData dataWithBytes:skeys length:sizeof skeys];
    shas = true;
    if (test_board) return [d writeToFile:stest() atomically:YES];
    // Changed in place, so a failure never leaves this Mac without any key.
    OSStatus was = SecItemUpdate((CFDictionaryRef)sitem(), (CFDictionaryRef)@{(id)kSecValueData: d});
    if (was == errSecItemNotFound) {
        NSMutableDictionary *add = [sitem() mutableCopy];
        add[(id)kSecValueData] = d;
        add[(id)kSecAttrLabel] = @"NudgeOS Sync";
        was = SecItemAdd((CFDictionaryRef)add, NULL);
    }
    return shas = was == errSecSuccess;
}

// The same on this Mac every time, and it says nothing about the Mac.
static NSString *own_sync_file(void) {
    uuid_t id = {0};
    struct timespec wait = {5, 0};
    gethostuuid(id, &wait);
    NSString *who = test_board ? home() : NSUserName();
    NSMutableData *d = [NSMutableData dataWithBytes:id length:sizeof(uuid_t)];
    [d appendData:[[@"Jarvis sync " stringByAppendingString:who] dataUsingEncoding:NSUTF8StringEncoding]];
    uint8_t h[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(d.bytes, (CC_LONG)d.length, h);
    return [NSString stringWithFormat:@"Jarvis sync %02x%02x%02x%02x%02x%02x" SYNC_END, h[0], h[1], h[2], h[3], h[4], h[5]];
}

static NSString *left_file(NSString *own) { return [own stringByReplacingOccurrencesOfString:@"Jarvis sync " withString:@"Jarvis sync left "]; }

static NSArray<NSString *> *other_sync_files(NSString *dir) {
    NSMutableArray *out = [NSMutableArray array];
    NSString *mine = own_sync_file();
    for (NSString *f in [NSFileManager.defaultManager contentsOfDirectoryAtPath:dir error:nil])
        if ([f hasPrefix:@"Jarvis sync "] && [f hasSuffix:SYNC_END] && ![f isEqual:mine] && ![f isEqual:left_file(mine)]) [out addObject:[dir stringByAppendingPathComponent:f]];
    return out;
}

static NSString *stamp_of(NSString *path) {
    NSDictionary *a = [NSFileManager.defaultManager attributesOfItemAtPath:path error:nil];
    return a ? [NSString stringWithFormat:@"%f %llu", a.fileModificationDate.timeIntervalSince1970, a.fileSize] : nil;
}

// The next look reads and writes everything again.
void nos_sync_fresh(void) {
    pthread_mutex_lock(&lock);
    sseen = nil;
    sshut = nil;
    scame = nil;
    lcame = nil;
    swrote = nil;
    sstate = 0;
    pthread_mutex_unlock(&lock);
}

uint64_t nos_sync_join(const uint8_t *folder, size_t n, uint64_t anew) {
    NSString *dir = str(folder, n);
    __block NSArray<NSData *> *theirs = nil;
    __block bool read = false;
    // The drive may have to fetch the files first, and the window must not freeze meanwhile.
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSMutableArray *all = [NSMutableArray array];
        for (NSString *f in other_sync_files(dir)) {
            NSData *d = [NSData dataWithContentsOfFile:f];
            if (is_locked_file(d)) [all addObject:d];
        }
        pthread_mutex_lock(&lock);
        theirs = all;
        read = true;
        pthread_mutex_unlock(&lock);
    });
    for (int i = 0; ; i++) {
        pthread_mutex_lock(&lock);
        bool done = read;
        pthread_mutex_unlock(&lock);
        if (done) break;
        if (i > 1000) return 6;
        CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.02, false);
        if (test_board) usleep(2000);
    }
    uint64_t did = 0;
    NSMutableArray<NSData *> *kept = [NSMutableArray array];
    if (anew) {
        uint64_t r = nos_backup_password(4);
        if (r) { nos_backup_close(); return r; }
        // What the others wrote is in this Mac's ledger. Those still in use write again, with the new password.
        // Something may be in them that this Mac has not read yet.
        if (sload()) for (NSData *d in theirs) { NSData *open = opened_text(d, skeys + sizeof bsalt); if (open) [kept addObject:open]; }
        for (NSString *f in other_sync_files(dir)) [NSFileManager.defaultManager removeItemAtPath:f error:nil];
        did = 4;
    } else if (theirs.count) {
        if (nos_backup_password(3)) { nos_backup_close(); return 1; }
        bool ok = false;
        for (NSData *d in theirs) {
            memcpy(bsalt, (const uint8_t *)d.bytes + 4, sizeof bsalt);
            if ((ok = bderive() && opened_text(d, bkeys))) break;
        }
        if (!ok) { nos_backup_close(); return 3; }
    } else if (bload()) {
        did = 5;
    } else {
        uint64_t r = nos_backup_password(4);
        if (r) { nos_backup_close(); return r; }
        did = 4;
    }
    bool ok = sstore();
    nos_backup_close();
    nos_sync_fresh();
    if (ok) [NSFileManager.defaultManager removeItemAtPath:left_file([dir stringByAppendingPathComponent:own_sync_file()]) error:nil];
    pthread_mutex_lock(&lock);
    if (kept.count) scame = kept;
    pthread_mutex_unlock(&lock);
    return ok ? did : 2;
}

void nos_sync_forget(const uint8_t *folder, size_t n) {
    nos_live(0);
    if (n) {
        // It stays for a Mac that has not read the last change yet. "left" says that it is no Mac any more.
        NSString *own = [str(folder, n) stringByAppendingPathComponent:own_sync_file()], *left = left_file(own);
        [NSFileManager.defaultManager removeItemAtPath:left error:nil];
        [NSFileManager.defaultManager moveItemAtPath:own toPath:left error:nil];
        [NSFileManager.defaultManager setAttributes:@{NSFileModificationDate: NSDate.date} ofItemAtPath:left error:nil];
    }
    memset_s(skeys, sizeof skeys, 0, sizeof skeys);
    shas = false;
    nos_sync_fresh();
    if (test_board) [NSFileManager.defaultManager removeItemAtPath:stest() error:nil];
    else SecItemDelete((CFDictionaryRef)sitem());
}

static uint64_t sync_work(NSString *dir, NSData *text, bool same, const uint8_t *key, NSMutableDictionary *seen, NSMutableSet *shut, NSMutableArray *came, uint64_t *macs) {
    BOOL is_dir = NO;
    if (![NSFileManager.defaultManager fileExistsAtPath:dir isDirectory:&is_dir] || !is_dir) return 2;
    NSArray *files = other_sync_files(dir);
    NSDate *last = nil;
    for (NSString *f in files) {
        // The drive may keep a copy of its own, such as "… (1)". That is no Mac.
        if (f.lastPathComponent.length == own_sync_file().length) ++*macs;
        NSDate *d = [NSFileManager.defaultManager attributesOfItemAtPath:f error:nil].fileModificationDate;
        if (d && (!last || [d compare:last] == NSOrderedDescending)) last = d;
    }
    pthread_mutex_lock(&lock);
    slast = last;
    pthread_mutex_unlock(&lock);
    for (NSString *f in files) {
        // What was removed is forgotten after 90 days, so what a Mac left behind before that would bring it back.
        if ([f containsString:@"Jarvis sync left "]) {
            NSDate *d = [NSFileManager.defaultManager attributesOfItemAtPath:f error:nil].fileModificationDate;
            if (d && d.timeIntervalSinceNow < -89 * 86400.0) { [NSFileManager.defaultManager removeItemAtPath:f error:nil]; continue; }
        }
        NSString *stamp = stamp_of(f);
        if (!stamp || [seen[f] isEqual:stamp]) continue;
        // The drive may have to fetch it first. That is why this is not on the main thread.
        NSData *d = [NSData dataWithContentsOfFile:f], *open = d.length < 8000000 ? opened_text(d, key + sizeof bsalt) : nil;
        if (open) { [came addObject:open]; [shut removeObject:f]; } else if (![f containsString:@"Jarvis sync left "]) [shut addObject:f];
        // One that is still arriving changes again.
        if (d) seen[f] = stamp;
    }
    [shut intersectSet:[NSSet setWithArray:files]];
    NSString *own = [dir stringByAppendingPathComponent:own_sync_file()];
    if (!same || ![NSFileManager.defaultManager fileExistsAtPath:own]) {
        NSData *d = locked_text(key, key + sizeof bsalt, text.bytes, text.length), *p = [own dataUsingEncoding:NSUTF8StringEncoding];
        if (!d || nos_write_file(p.bytes, p.length, d.bytes, d.length)) return 3;
    }
    return 1;
}

void nos_sync(const uint8_t *folder, size_t fn, const uint8_t *text, size_t n) {
    NSString *dir = str(folder, fn);
    NSData *t = [NSData dataWithBytes:text length:n];
    bool has = sload();
    pthread_mutex_lock(&lock);
    bool busy = sbusy;
    if (!busy && !has) sstate = 4;
    if (!busy && has) sbusy = true;
    NSMutableDictionary *seen = sseen = sseen ?: [NSMutableDictionary dictionary];
    NSMutableSet *shut = sshut = sshut ?: [NSMutableSet set];
    bool same = [swrote isEqual:t];
    pthread_mutex_unlock(&lock);
    if (busy || !has) return;
    NSData *key = [NSData dataWithBytes:skeys length:sizeof skeys];
    void (^work)(void) = ^{
        NSMutableArray *came = [NSMutableArray array];
        uint64_t macs = 0, r = sync_work(dir, t, same, key.bytes, seen, shut, came, &macs);
        pthread_mutex_lock(&lock);
        sbusy = false;
        // Set up anew meanwhile: this look was for the old folder.
        if (seen == sseen) {
            sstate = r;
            if (r == 1) swrote = t;
            smacs = macs;
            sshut_n = shut.count;
            scame = scame ?: [NSMutableArray array];
            [scame addObjectsFromArray:came];
        }
        pthread_mutex_unlock(&lock);
    };
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), work);
    // A test run may end right after this.
    for (int i = 0; test_board && i < 1000; i++) {
        pthread_mutex_lock(&lock);
        busy = sbusy;
        pthread_mutex_unlock(&lock);
        if (!busy) break;
        usleep(5000);
    }
}

uint64_t nos_sync_state(uint64_t *macs, uint64_t *shut) {
    pthread_mutex_lock(&lock);
    uint64_t s = sstate;
    sstate = 0;
    *macs = smacs;
    *shut = sshut_n;
    pthread_mutex_unlock(&lock);
    return s;
}

// ---- live: Macs on the same network tell each other at once, without waiting for the drive
//
// Each Mac announces itself with Bonjour under a random name that only Macs with the same password can tell from others,
// and takes a new one every hour. The connection is TLS with a key made from that password (PSK), so both sides prove it
// before anything is sent. A stranger gets nothing to try passwords on, and an old recording is worth nothing.

static dispatch_queue_t liveq;
static nw_browser_t browser;
static nw_listener_t listener;
static NSMutableDictionary<NSString *, nw_endpoint_t> *peers;
static NSMutableSet<NSString *> *near;  // peers that took the last ledger
static NSMutableDictionary<NSString *, NSData *> *told; // what each peer has got
static NSData *livetext, *livekey;
static NSString *livename, *liveid;
static uint64_t live_n, live_in, live_run;
static bool came;
#define LIVE_MAX 8000000u

static void live_count(void) {
    pthread_mutex_lock(&lock);
    live_n = near.count;
    pthread_mutex_unlock(&lock);
}

static NSString *live_name(NSString *random) {
    uint8_t h[CC_SHA256_DIGEST_LENGTH];
    NSData *d = [[@"jarvis live name " stringByAppendingString:random] dataUsingEncoding:NSUTF8StringEncoding];
    CCHmac(kCCHmacAlgSHA256, (const uint8_t *)livekey.bytes + sizeof bsalt + 32, 32, d.bytes, d.length, h);
    return [NSString stringWithFormat:@"%@-%02x%02x%02x%02x%02x%02x", random, h[0], h[1], h[2], h[3], h[4], h[5]];
}

static bool live_ours(NSString *name) { return name.length == 21 && livekey && [name isEqual:live_name([name substringToIndex:8])]; }

static nw_parameters_t live_how(void) {
    uint8_t h[CC_SHA256_DIGEST_LENGTH];
    CCHmac(kCCHmacAlgSHA256, (const uint8_t *)livekey.bytes + sizeof bsalt + 32, 32, "jarvis live tls", 15, h);
    dispatch_data_t psk = dispatch_data_create(h, sizeof h, nil, DISPATCH_DATA_DESTRUCTOR_DEFAULT), who = dispatch_data_create("jarvis", 6, nil, DISPATCH_DATA_DESTRUCTOR_DEFAULT);
    return nw_parameters_create_secure_tcp(^(nw_protocol_options_t o) {
        sec_protocol_options_t s = nw_tls_copy_sec_protocol_options(o);
        sec_protocol_options_add_pre_shared_key(s, psk, who);
        sec_protocol_options_append_tls_ciphersuite(s, (tls_ciphersuite_t)TLS_PSK_WITH_AES_128_GCM_SHA256);
        sec_protocol_options_set_min_tls_protocol_version(s, tls_protocol_version_TLSv12);
        sec_protocol_options_set_max_tls_protocol_version(s, tls_protocol_version_TLSv12);
    }, NW_PARAMETERS_DEFAULT_CONFIGURATION);
}

static void live_tell(NSString *name, int tries) {
    nw_endpoint_t to = peers[name];
    NSData *text = livetext, *key = livekey;
    if (!to || !text.length || !key || [told[name] isEqual:text]) return;
    // First who it is from, so that only the newest of each Mac has to be kept.
    // The time comes with it, because two that follow each other may arrive the other way round.
    NSMutableData *from = [[[liveid stringByAppendingFormat:@"%016llx", (unsigned long long)nos_clock_ms()] dataUsingEncoding:NSUTF8StringEncoding] mutableCopy];
    [from appendData:text];
    NSData *d = locked_text(key.bytes, (const uint8_t *)key.bytes + sizeof bsalt, from.bytes, from.length);
    if (!d || d.length > LIVE_MAX) return;
    told[name] = text; // not twice at the same time
    uint32_t n = htonl((uint32_t)d.length);
    NSMutableData *all = [NSMutableData dataWithBytes:&n length:4];
    [all appendData:d];
    uint64_t run = live_run;
    nw_connection_t c = nw_connection_create(to, live_how());
    __block bool over = false;
    void (^end)(bool) = ^(bool ok) {
        if (over) return;
        over = true;
        nw_connection_cancel(c);
        if (run != live_run) return;
        if (ok) [near addObject:name]; else { [near removeObject:name]; if ([told[name] isEqual:text]) [told removeObjectForKey:name]; }
        live_count();
        if (!ok && tries > 0) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), liveq, ^{ if (run == live_run) live_tell(name, tries - 1); });
    };
    nw_connection_set_queue(c, liveq);
    nw_connection_set_state_changed_handler(c, ^(nw_connection_state_t s, nw_error_t e) {
        (void)e;
        if (s == nw_connection_state_failed || s == nw_connection_state_waiting) end(false);
        if (s != nw_connection_state_ready) return;
        dispatch_data_t body = dispatch_data_create(all.bytes, all.length, liveq, DISPATCH_DATA_DESTRUCTOR_DEFAULT);
        nw_connection_send(c, body, NW_CONNECTION_FINAL_MESSAGE_CONTEXT, true, ^(nw_error_t bad) {
            if (bad) { end(false); return; }
            // One byte back says that it arrived whole. Only a Mac with the password gets this far.
            nw_connection_receive(c, 1, 1, ^(dispatch_data_t got, nw_content_context_t x, bool last, nw_error_t no) {
                (void)x; (void)last;
                end(got && !no);
            });
        });
    });
    nw_connection_start(c);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 10 * NSEC_PER_SEC), liveq, ^{ end(false); });
}

static void live_take(nw_connection_t c) {
    if (live_in >= 8) { nw_connection_cancel(c); return; }
    live_in++;
    uint64_t run = live_run;
    __block bool over = false, ready = false;
    void (^end)(void) = ^{ if (!over) { over = true; live_in--; nw_connection_cancel(c); } };
    nw_connection_set_queue(c, liveq);
    nw_connection_set_state_changed_handler(c, ^(nw_connection_state_t s, nw_error_t e) { (void)e; if (s == nw_connection_state_ready) ready = true; if (s == nw_connection_state_failed) end(); });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), liveq, ^{ if (!ready) end(); });
    nw_connection_start(c);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 10 * NSEC_PER_SEC), liveq, ^{ end(); });
    nw_connection_receive(c, 4, 4, ^(dispatch_data_t head, nw_content_context_t x, bool last, nw_error_t e) {
        (void)x; (void)last;
        uint32_t n = 0;
        if (!head || e || dispatch_data_get_size(head) != 4) { end(); return; }
        [(NSData *)head getBytes:&n length:4];
        n = ntohl(n);
        if (n < 4 || n > LIVE_MAX) { end(); return; }
        nw_connection_receive(c, n, n, ^(dispatch_data_t body, nw_content_context_t x2, bool last2, nw_error_t e2) {
            (void)x2; (void)last2;
            NSData *d = body && !e2 ? [NSData dataWithData:(NSData *)body] : nil;
            NSData *open = d && livekey && run == live_run ? opened_text(d, (const uint8_t *)livekey.bytes + sizeof bsalt) : nil;
            NSString *from = open.length > 28 ? [[NSString alloc] initWithData:[open subdataWithRange:NSMakeRange(0, 28)] encoding:NSASCIIStringEncoding] : nil;
            NSString *sent = from.length == 28 ? [from substringFromIndex:12] : nil;
            from = sent ? [from substringToIndex:12] : nil;
            // From this Mac itself: somebody led the connection back.
            if (!from || [from isEqual:liveid]) { end(); return; }
            pthread_mutex_lock(&lock);
            lcame = lcame ?: [NSMutableDictionary dictionary];
            bool first = !lcame.count, room = lcame[from] || lcame.count < 32;
            if (first) lsent = [NSMutableDictionary dictionary];
            if (room) {
                if (!lsent[from] || [lsent[from] compare:sent] != NSOrderedDescending) { lcame[from] = [open subdataWithRange:NSMakeRange(28, open.length - 28)]; lsent[from] = sent; }
                came = true;
            }
            pthread_mutex_unlock(&lock);
            if (!room) { end(); return; }
            if (first) post(EV_LIVE);
            nw_connection_send(c, dispatch_data_create("1", 1, liveq, DISPATCH_DATA_DESTRUCTOR_DEFAULT), NW_CONNECTION_FINAL_MESSAGE_CONTEXT, true, ^(nw_error_t no) { (void)no; end(); });
        });
    });
}

static void live_stop(void) {
    live_run++;
    if (browser) nw_browser_cancel(browser);
    if (listener) nw_listener_cancel(listener);
    browser = nil;
    listener = nil;
    peers = [NSMutableDictionary dictionary];
    near = [NSMutableSet set];
    told = [NSMutableDictionary dictionary];
    live_count();
}

static void live_met(NSString *name, nw_endpoint_t e) {
    if (peers.count >= 32) return;
    // Back after a while away: it may have missed something.
    if (!peers[name]) [told removeObjectForKey:name];
    peers[name] = e;
    live_tell(name, 3);
}

static void live_left(NSString *name) {
    [peers removeObjectForKey:name];
    [near removeObject:name];
    live_count();
}

// Test runs stay inside this computer: instead of Bonjour, a folder where each made-up Mac writes its port.
// "network" uses the real one, to try it between two real computers.
static NSString *live_test(void) {
    NSString *dir = test_board ? NSProcessInfo.processInfo.environment[@"JARVIS_TEST_LIVE"] : nil;
    return [dir isEqual:@"network"] ? nil : dir;
}

static void live_look(uint64_t run) {
    if (run != live_run) return;
    NSString *dir = live_test();
    NSArray *all = [NSFileManager.defaultManager contentsOfDirectoryAtPath:dir error:nil];
    for (NSString *n in all) {
        if (!live_ours(n) || [n isEqual:livename] || peers[n]) continue;
        NSString *port = [NSString stringWithContentsOfFile:[dir stringByAppendingPathComponent:n] encoding:NSUTF8StringEncoding error:nil];
        if (port.length) live_met(n, nw_endpoint_create_host("127.0.0.1", port.UTF8String));
    }
    for (NSString *n in peers.allKeys) if (![all containsObject:n]) live_left(n);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 5), liveq, ^{ live_look(run); });
}

static void live_start(void) {
    live_stop();
    if (!livekey) return;
    uint64_t run = live_run;
    // After sleep, or when the network changed, a new start is the simplest thing that always works.
    void (^again)(void) = ^{ dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC), liveq, ^{ if (run == live_run) live_start(); }); };
    livename = live_name([NSString stringWithFormat:@"%08x", arc4random()]);
    NSString *mine = livename;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3600 * NSEC_PER_SEC), liveq, ^{ if (run == live_run) live_start(); });
    nw_parameters_t how = live_how();
    if (live_test()) nw_parameters_set_required_interface_type(how, nw_interface_type_loopback);
    listener = nw_listener_create(how);
    if (!listener) { again(); return; }
    nw_listener_set_queue(listener, liveq);
    if (!live_test()) nw_listener_set_advertise_descriptor(listener, nw_advertise_descriptor_create_bonjour_service(mine.UTF8String, "_jarvis-app._tcp", NULL));
    nw_listener_set_new_connection_handler(listener, ^(nw_connection_t c) { live_take(c); });
    nw_listener_set_state_changed_handler(listener, ^(nw_listener_state_t s, nw_error_t e) { 
        (void)e;
        if (s == nw_listener_state_failed) again();
        if (s == nw_listener_state_ready && live_test() && run == live_run)
            [[NSString stringWithFormat:@"%d", nw_listener_get_port(listener)] writeToFile:[live_test() stringByAppendingPathComponent:mine] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    });
    nw_listener_start(listener);
    if (live_test()) { live_look(run); return; }
    browser = nw_browser_create(nw_browse_descriptor_create_bonjour_service("_jarvis-app._tcp", NULL), nw_parameters_create());
    nw_browser_set_queue(browser, liveq);
    nw_browser_set_state_changed_handler(browser, ^(nw_browser_state_t s, nw_error_t e) { (void)e; if (s == nw_browser_state_failed) again(); });
    nw_browser_set_browse_results_changed_handler(browser, ^(nw_browse_result_t old, nw_browse_result_t new, bool all) {
        (void)all;
        if (run != live_run) return;
        for (int i = 0; i < 2; i++) {
            nw_browse_result_t r = i ? new : old;
            nw_endpoint_t e = r ? nw_browse_result_copy_endpoint(r) : nil;
            const char *n = e && nw_endpoint_get_type(e) == nw_endpoint_type_bonjour_service ? nw_endpoint_get_bonjour_service_name(e) : NULL;
            NSString *name = n ? [NSString stringWithUTF8String:n] : nil;
            if (!name || !live_ours(name) || [name isEqual:mine]) continue;
            if (i) live_met(name, e); else live_left(name);
        }
    });
    nw_browser_start(browser);
}

void nos_live(uint64_t on) {
    if (test_board && !NSProcessInfo.processInfo.environment[@"JARVIS_TEST_LIVE"]) return;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ liveq = dispatch_queue_create("jarvis.live", DISPATCH_QUEUE_SERIAL); });
    NSData *key = on && sload() ? [NSData dataWithBytes:skeys length:sizeof skeys] : nil;
    NSString *file = own_sync_file();
    dispatch_async(liveq, ^{
        if (key == livekey || [key isEqual:livekey]) return;
        livekey = key;
        if (!key) { livetext = nil; live_stop(); return; }
        liveid = [file substringWithRange:NSMakeRange(@"Jarvis sync ".length, 12)];
        live_start();
    });
}

void nos_live_send(const uint8_t *text, size_t n) {
    if (!liveq) return;
    NSData *t = [NSData dataWithBytes:text length:n];
    dispatch_async(liveq, ^{
        if (!livekey) return;
        livetext = t;
        for (NSString *name in peers.allKeys) live_tell(name, 3);
    });
}

uint64_t nos_live_macs(void) {
    pthread_mutex_lock(&lock);
    uint64_t n = live_n;
    pthread_mutex_unlock(&lock);
    return n;
}

// 1 once after something came in directly.
uint64_t nos_came(void) {
    pthread_mutex_lock(&lock);
    bool c = came;
    came = false;
    pthread_mutex_unlock(&lock);
    return c;
}

// Another number when one of these files was written.
uint64_t nos_stamp(const uint8_t *folder, size_t fn, const uint8_t *names, size_t n) {
    NSString *dir = str(folder, fn);
    uint64_t h = 1469598103934665603ull;
    for (NSString *f in [str(names, n) componentsSeparatedByString:@"\n"]) {
        struct stat st = {0};
        stat([dir stringByAppendingPathComponent:f].fileSystemRepresentation, &st);
        uint64_t part[4] = {(uint64_t)st.st_mtimespec.tv_sec, (uint64_t)st.st_mtimespec.tv_nsec, (uint64_t)st.st_size, (uint64_t)st.st_ino};
        for (int i = 0; i < 4; i++) h = (h ^ part[i]) * 1099511628211ull;
    }
    return h;
}

uint64_t nos_sync_age(void) {
    pthread_mutex_lock(&lock);
    NSTimeInterval s = slast ? -slast.timeIntervalSinceNow : 0;
    pthread_mutex_unlock(&lock);
    return s > 0 ? (uint64_t)(s / 60) : 0;
}

uint64_t nos_sync_take(uint8_t *out, size_t cap, uint64_t *size) {
    *size = 0;
    pthread_mutex_lock(&lock);
    NSData *d = scame.firstObject;
    if (d) [scame removeObjectAtIndex:0]; else {
        NSString *from = lcame.allKeys.firstObject;
        if (from) { d = lcame[from]; [lcame removeObjectForKey:from]; }
    }
    pthread_mutex_unlock(&lock);
    if (!d) return 0;
    if (d.length <= cap) {
        memcpy(out, d.bytes, d.length);
        *size = d.length;
    }
    return 1;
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

// A model another app already put on this Mac: kind 0 the exact writing model Jarvis would download, 1 one that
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
        if (!e[@"JARVIS_TEST_REAL"]) { url = e[@"JARVIS_TEST_MODEL"] ?: @"file:///none"; sha = e[@"JARVIS_TEST_SHA"] ?: @""; }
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
#define RELEASES @"https://github.com/ayushlodhi11/jarvis/releases"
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
    NSString *app = NSBundle.mainBundle.bundlePath, *test = test_board ? NSProcessInfo.processInfo.environment[@"JARVIS_TEST_UPDATE"] : nil;
    NSString *(^in)(NSString *) = ^(NSString *n) { return [dir stringByAppendingPathComponent:n]; };
    if (![app.lastPathComponent isEqual:@"Jarvis.app"] || ![fm isWritableFileAtPath:app.stringByDeletingLastPathComponent] || ![fm isWritableFileAtPath:app] || !can_be_replaced()) return 6;
    if (!get([(test ?: RELEASES @"/latest/download") stringByAppendingString:@"/update.txt"], in(@"update.txt"), @"4000")) return 4;
    NSData *all = [NSData dataWithContentsOfFile:in(@"update.txt")];
    NSRange first = [all rangeOfData:[NSData dataWithBytes:"\n" length:1] options:0 range:NSMakeRange(0, all.length)];
    if (first.location == NSNotFound) return 5;
    NSData *sig = [[NSData alloc] initWithBase64EncodedData:[all subdataWithRange:NSMakeRange(0, first.location)] options:0];
    NSData *text = [all subdataWithRange:NSMakeRange(first.location + 1, all.length - first.location - 1)];
    if (!sig || !vouched(text, sig)) return 5;
    NSArray<NSString *> *line = [[[NSString alloc] initWithData:text encoding:NSUTF8StringEncoding] componentsSeparatedByString:@"\n"];
    if (line.count < 4 || ![line[0] isEqual:@"Jarvis update 1"]) return 4;
    NSString *v = line[1];
    if ([v rangeOfString:@"^[0-9]{1,4}\\.[0-9]{1,4}\\.[0-9]{1,4}$" options:NSRegularExpressionSearch].location == NSNotFound) return 4;
    if ([v compare:own_version() options:NSNumericSearch] != NSOrderedDescending) return 2;
    if ([v isEqual:skip]) return 2;
    if (!get(test ? [test stringByAppendingString:@"/Jarvis.zip"] : [NSString stringWithFormat:RELEASES @"/download/v%@/Jarvis.zip", v], in(@"n.zip"), @"200000000")) return 4;
    if (![file_sha(in(@"n.zip")) isEqual:line[2]]) return 5;
    if (run(@"/usr/bin/ditto", @[@"-xk", in(@"n.zip"), in(@"new")]) != 0) return 4;
    NSString *new = in(@"new/Jarvis.app");
    NSDictionary *plist = [NSDictionary dictionaryWithContentsOfFile:[new stringByAppendingPathComponent:@"Contents/Info.plist"]];
    if (![plist[@"CFBundleShortVersionString"] isEqual:v]) return 4;
    if ([plist[@"LSMinimumSystemVersion"] ?: @"0" compare:os_version() options:NSNumericSearch] == NSOrderedDescending) return 2;
    if (run(@"/bin/zsh", @[@"-f", in(@"new/sign-local.sh"), new]) != 0 || !same_app(new)) return 4;
    NSString *next = beside(@".Jarvis.new.app"), *old = beside(@".Jarvis.old.app");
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
        NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent:[@"jarvis-update-" stringByAppendingString:NSUUID.UUID.UUIDString]];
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
    NSString *mark = [home() stringByAppendingString:@"/Library/Application Support/Jarvis/started"];
    unlink(mark.fileSystemRepresentation);
    // The new app writes that file once it has run for a while. Until then the old one stays beside it.
    NSString *script = @"while kill -0 \"$1\" 2>/dev/null; do sleep 0.2; done; /usr/bin/open -g \"$2\"; "
                       @"i=0; while [ $i -lt 45 ]; do sleep 1; i=$((i+1)); [ -e \"$4\" ] && { rm -rf \"$3\"; exit; }; done; "
                       @"/bin/ps -Axo comm= | /usr/bin/grep -qxF \"$2/Contents/MacOS/Jarvis\" && exit; "
                       @"[ -d \"$3\" ] && { rm -rf \"$2\"; mv \"$3\" \"$2\"; /usr/bin/open -g \"$2\"; }";
    t.arguments = @[@"-c", script,
                    @"jarvis-restart", [NSString stringWithFormat:@"%d", getpid()], NSBundle.mainBundle.bundlePath, beside(@".Jarvis.old.app"), mark];
    t.standardInput = NSFileHandle.fileHandleWithNullDevice;
    t.standardOutput = NSFileHandle.fileHandleWithNullDevice;
    t.standardError = NSFileHandle.fileHandleWithNullDevice;
    if (![t launchAndReturnError:nil]) return;
    wipe_copy();
    nos_private_close();
    nos_stop();
    exit(0);
}
