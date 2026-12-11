/* The phone's bar in Apple's own Liquid Glass (iOS 26): UIKit views over the app's picture, in the places the app's bar
   lays out each frame (phone.c, bar_draw_in). They take no touches: the app's bar under them still does (drawn
   invisibly there), so every gesture of it stays. Left: the profile (Back on an inner page); the capsule with Home,
   Library, Downloads and Search and the lens on the place you are in; right: the TV. Not updated for a moment (the
   player, a screen without the bar): it hides itself. Before iOS 26 or built with an older SDK: nothing here, the
   app draws its own bar. */
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

UIWindow *ios_window(void);
extern float sb_layout_w, sb_layout_h;

#if defined(__IPHONE_26_0) && __IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_26_0
#define SB_HAVE_GLASS 1
#endif

static UIView *gRoot; static UIVisualEffectView *gL, *gR, *gPill; static UIView *gLens; static UIImageView *gIc[4], *gLIc, *gRIc; static UIView *gDot, *gUpd;
static CADisplayLink *gLink; static CFTimeInterval gSeen; static int gOn, gTab = -9, gRoot_ = -1, gCast = -1;

@interface SBGlassBarTick : NSObject @end
@implementation SBGlassBarTick
- (void)tick:(CADisplayLink *)l { (void)l; if (gRoot && !gRoot.hidden && CACurrentMediaTime() - gSeen > 0.12) { gOn = 0; [UIView animateWithDuration:0.18 animations:^{ gRoot.alpha = 0; } completion:^(BOOL f) { if (f && !gOn) gRoot.hidden = YES; }]; } }
@end
static SBGlassBarTick *gTick;

static UIImage *sym(NSString *n, CGFloat pt) { UIImageSymbolConfiguration *c = [UIImageSymbolConfiguration configurationWithPointSize:pt weight:UIImageSymbolWeightSemibold]; return [UIImage systemImageNamed:n withConfiguration:c]; }

static UIVisualEffectView *glass_view(void) {
  UIVisualEffect *e = nil;
#ifdef SB_HAVE_GLASS
  if (@available(iOS 26.0, *)) { UIGlassEffect *g = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular]; g.interactive = YES; e = g; }
#endif
  if (!e) e = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark];
  UIVisualEffectView *v = [[UIVisualEffectView alloc] initWithEffect:e]; v.userInteractionEnabled = NO; v.layer.cornerCurve = kCACornerCurveContinuous; return v;
}

static int glass_ok(void) {
#ifdef SB_HAVE_GLASS
  if (@available(iOS 26.0, *)) return 1;
#endif
  return 0;
}

static void build(void) {
  UIWindow *w = ios_window(); if (!w || gRoot) return;
  gRoot = [[UIView alloc] initWithFrame:w.bounds]; gRoot.userInteractionEnabled = NO; gRoot.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; gRoot.hidden = YES; gRoot.alpha = 0;
  gL = glass_view(); gR = glass_view(); gPill = glass_view();
  gLens = [UIView new]; gLens.userInteractionEnabled = NO; gLens.backgroundColor = [UIColor colorWithWhite:1 alpha:0.16]; gLens.layer.cornerCurve = kCACornerCurveContinuous; [gPill.contentView addSubview:gLens];
  NSString *names[4] = { @"house.fill", @"square.stack.fill", @"arrow.down.circle.fill", @"magnifyingglass" };
  for (int i = 0; i < 4; i++) { gIc[i] = [[UIImageView alloc] initWithImage:[sym(names[i], 21) imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]]; gIc[i].contentMode = UIViewContentModeCenter; [gPill.contentView addSubview:gIc[i]]; }
  gLIc = [UIImageView new]; gLIc.contentMode = UIViewContentModeCenter; gLIc.tintColor = UIColor.whiteColor; [gL.contentView addSubview:gLIc];
  gRIc = [UIImageView new]; gRIc.contentMode = UIViewContentModeCenter; [gR.contentView addSubview:gRIc];
  gDot = [UIView new]; gDot.backgroundColor = [UIColor systemBlueColor]; gDot.layer.cornerRadius = 4.5; gDot.hidden = YES;
  gUpd = [UIView new]; gUpd.backgroundColor = [UIColor systemGreenColor]; gUpd.layer.cornerRadius = 4.5; gUpd.hidden = YES;
  for (UIView *v in @[ gL, gPill, gR, gDot, gUpd ]) [gRoot addSubview:v];
  [w addSubview:gRoot];
  gTick = [SBGlassBarTick new]; gLink = [CADisplayLink displayLinkWithTarget:gTick selector:@selector(tick:)]; [gLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}

/* Called by phone.c every frame the bar is laid out: on 0 (the drawn bar shows instead, or no bar) fades it away. */
void pplat_glassbar(int on, float cy, float r, const float *sl, float px, float pw, float lens, int tab, int root, int cast, int dl, int upd) {
  if (on && !glass_ok()) on = 0; /* (no Liquid Glass on this iPhone: the app's own bar) */
  if (!gRoot) { if (!on) return; build(); if (!gRoot) return; }
  UIWindow *w = ios_window(); if (!w) return; if (gRoot.superview != w) [w addSubview:gRoot]; else [w bringSubviewToFront:gRoot];
  if (!on) { if (gOn) { gOn = 0; [UIView animateWithDuration:0.18 animations:^{ gRoot.alpha = 0; } completion:^(BOOL f) { if (f && !gOn) gRoot.hidden = YES; }]; } return; }
  gSeen = CACurrentMediaTime();
  if (!gOn) { gOn = 1; gRoot.hidden = NO; [UIView animateWithDuration:0.2 animations:^{ gRoot.alpha = 1; }]; }
  CGSize s = w.bounds.size; CGFloat kx = s.width / (sb_layout_w > 1 ? sb_layout_w : 1), ky = s.height / (sb_layout_h > 1 ? sb_layout_h : 1);
  [CATransaction begin]; [CATransaction setDisableActions:YES];
  CGFloat R = r * kx, Cy = cy * ky;
  gL.frame = CGRectMake(sl[0] * kx - R, Cy - R, 2 * R, 2 * R); gL.layer.cornerRadius = R;
  gR.frame = CGRectMake(sl[5] * kx - R, Cy - R, 2 * R, 2 * R); gR.layer.cornerRadius = R;
  gPill.frame = CGRectMake(px * kx, Cy - R, pw * kx, 2 * R); gPill.layer.cornerRadius = R;
  CGFloat step = (sl[2] - sl[1]) * kx;
  for (int i = 0; i < 4; i++) { gIc[i].frame = CGRectMake(sl[1 + i] * kx - px * kx - step / 2, 0, step, 2 * R); gIc[i].tintColor = i == tab ? UIColor.whiteColor : [UIColor colorWithWhite:1 alpha:0.62]; }
  if (lens >= 0) { CGFloat lh = 2 * R - 10, lw = fmax(lh, step - 6); gLens.hidden = NO; gLens.frame = CGRectMake(lens * kx - px * kx - lw / 2, 5, lw, lh); gLens.layer.cornerRadius = lh / 2; } else gLens.hidden = YES;
  if (root != gRoot_) { gRoot_ = root; gLIc.image = [sym(root ? @"person.crop.circle.fill" : @"chevron.left", root ? 26 : 21) imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]; }
  gLIc.frame = gL.contentView.bounds;
  if (cast != gCast) { gCast = cast; gRIc.image = [sym(cast == 3 ? @"tv.fill" : @"tv", 20) imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]; gRIc.tintColor = cast == 3 ? [UIColor systemBlueColor] : [UIColor colorWithWhite:1 alpha:cast == 0 ? 0.45 : 0.95]; }
  gRIc.frame = gR.contentView.bounds;
  gDot.hidden = !dl; if (dl) gDot.frame = CGRectMake(sl[3] * kx + 9, Cy - 15, 9, 9);
  gUpd.hidden = !(upd && root); if (!gUpd.hidden) gUpd.frame = CGRectMake(sl[0] * kx + R * 0.55, Cy - R * 0.75, 9, 9);
  [CATransaction commit];
  if (tab != gTab) { gTab = tab; }
}

/* Home's Series / Movies / Categories at the top: one capsule of Apple's glass holding them, the chosen one lit white
   (as iOS's segmented control), where the app's row lays them out each frame (phone.c, cx_draw); its taps stay the app's */
static UIView *cRoot; static UIVisualEffectView *cGlass; static UIView *cSel; static UILabel *cLab[8]; static int cOn; static CFTimeInterval cSeen; static CADisplayLink *cLink;
@interface SBGlassChipsTick : NSObject @end
@implementation SBGlassChipsTick
- (void)tick:(CADisplayLink *)l { (void)l; if (cRoot && !cRoot.hidden && CACurrentMediaTime() - cSeen > 0.12) { cOn = 0; [UIView animateWithDuration:0.18 animations:^{ cRoot.alpha = 0; } completion:^(BOOL f) { if (f && !cOn) cRoot.hidden = YES; }]; } }
@end
static SBGlassChipsTick *cTick;

void pplat_glasschips(int on, int n, const char **labels, const float *xs, const float *ws, float y, float h, float selx, float selw, float alpha) {
  if (on && !glass_ok()) on = 0;
  UIWindow *w = ios_window(); if (!w) return;
  if (!cRoot) { if (!on) return;
    cRoot = [[UIView alloc] initWithFrame:w.bounds]; cRoot.userInteractionEnabled = NO; cRoot.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; cRoot.hidden = YES; cRoot.alpha = 0;
    cGlass = glass_view(); [cRoot addSubview:cGlass];
    cSel = [UIView new]; cSel.backgroundColor = [UIColor colorWithWhite:1 alpha:0.95]; cSel.layer.cornerCurve = kCACornerCurveContinuous; [cGlass.contentView addSubview:cSel];
    for (int i = 0; i < 8; i++) { cLab[i] = [UILabel new]; cLab[i].textAlignment = NSTextAlignmentCenter; [cGlass.contentView addSubview:cLab[i]]; }
    [w addSubview:cRoot]; cTick = [SBGlassChipsTick new]; cLink = [CADisplayLink displayLinkWithTarget:cTick selector:@selector(tick:)]; [cLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes]; }
  if (cRoot.superview != w) [w addSubview:cRoot]; else [w bringSubviewToFront:cRoot];
  if (gRoot && gRoot.superview == w) [w bringSubviewToFront:gRoot];
  if (!on || n <= 0) { if (cOn) { cOn = 0; [UIView animateWithDuration:0.18 animations:^{ cRoot.alpha = 0; } completion:^(BOOL f) { if (f && !cOn) cRoot.hidden = YES; }]; } return; }
  cSeen = CACurrentMediaTime(); if (!cOn) { cOn = 1; cRoot.hidden = NO; }
  CGSize s = w.bounds.size; CGFloat kx = s.width / (sb_layout_w > 1 ? sb_layout_w : 1), ky = s.height / (sb_layout_h > 1 ? sb_layout_h : 1);
  [CATransaction begin]; [CATransaction setDisableActions:YES];
  cRoot.alpha = alpha < 0 ? 0 : alpha > 1 ? 1 : alpha;
  CGFloat pad = 6, x0 = xs[0] * kx - pad, x1 = (xs[n - 1] + ws[n - 1]) * kx + pad, H = h * ky + 2 * pad, Y = y * ky - pad;
  cGlass.frame = CGRectMake(x0, Y, x1 - x0, H); cGlass.layer.cornerRadius = H / 2;
  CGFloat fs = fmin(17, fmax(13, h * ky * 0.42));
  for (int i = 0; i < 8; i++) {
    if (i >= n) { cLab[i].hidden = YES; continue; }
    cLab[i].hidden = NO; NSString *t = [NSString stringWithUTF8String:labels[i] ? labels[i] : ""]; if (![cLab[i].text isEqualToString:t]) cLab[i].text = t;
    cLab[i].frame = CGRectMake(xs[i] * kx - x0, pad, ws[i] * kx, h * ky);
    CGFloat mid = (xs[i] + ws[i] / 2), on2 = selx >= 0 && mid > selx && mid < selx + selw;
    cLab[i].font = [UIFont systemFontOfSize:fs weight:UIFontWeightSemibold]; cLab[i].textColor = on2 ? UIColor.blackColor : UIColor.whiteColor; }
  if (selx >= 0 && selw > 0) { cSel.hidden = NO; cSel.frame = CGRectMake(selx * kx - x0, pad, selw * kx, h * ky); cSel.layer.cornerRadius = h * ky / 2; } else cSel.hidden = YES;
  [CATransaction commit];
}

/* The player's round buttons (Back, AirPlay, the TV, the lock, a panel's close...) in Apple's own glass: one view per
   button, found again by its sign and place each frame; one not asked for a moment hides itself */
typedef struct { UIVisualEffectView *v; UIImageView *ic; char icon[24]; CFTimeInterval used; int lit; } GC;
static GC gc[14]; static UIView *gcRoot; static CADisplayLink *gcLink;
typedef struct { UIVisualEffectView *v; UIImageView *i1, *i2; UILabel *lb; char key[96]; CFTimeInterval used; int lit; } GP;
static GP gp[10];
@interface SBGlassCircTick : NSObject @end
@implementation SBGlassCircTick
- (void)tick:(CADisplayLink *)l { (void)l; CFTimeInterval now = CACurrentMediaTime(); for (int i = 0; i < 14; i++) if (gc[i].v && !gc[i].v.hidden && now - gc[i].used > 0.06) gc[i].v.hidden = YES; for (int i = 0; i < 10; i++) if (gp[i].v && !gp[i].v.hidden && now - gp[i].used > 0.06) gp[i].v.hidden = YES; }
@end
static SBGlassCircTick *gcTick;
static NSString *sf_for(const char *n) {
  static const char *A[][2] = { { "lock", "lock.fill" }, { "ph_airplay", "airplayvideo" }, { "ph_back", "chevron.left" }, { "ph_cast", "tv" }, { "ph_cast_on", "tv.fill" },
    { "ph_check", "checkmark" }, { "ph_down", "arrow.down" }, { "ph_window", "pip.enter" }, { "ph_x", "xmark" }, { "p_play", "play.fill" }, { "p_pause", "pause.fill" } };
  for (unsigned i = 0; i < sizeof A / sizeof A[0]; i++) if (!strcmp(n, A[i][0])) return [NSString stringWithUTF8String:A[i][1]];
  return nil; }

int pplat_glasscircle(float cx, float cy, float r, const char *icon, int lit, float alpha, float press) {
  if (!glass_ok() || !icon) return 0; NSString *sf = sf_for(icon); if (!sf) return 0;
  UIWindow *w = ios_window(); if (!w) return 0;
  if (!gcRoot) { gcRoot = [[UIView alloc] initWithFrame:w.bounds]; gcRoot.userInteractionEnabled = NO; gcRoot.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; [w addSubview:gcRoot];
    gcTick = [SBGlassCircTick new]; gcLink = [CADisplayLink displayLinkWithTarget:gcTick selector:@selector(tick:)]; [gcLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes]; }
  if (gcRoot.superview != w) [w addSubview:gcRoot]; else [w bringSubviewToFront:gcRoot];
  CGSize s = w.bounds.size; CGFloat kx = s.width / (sb_layout_w > 1 ? sb_layout_w : 1), ky = s.height / (sb_layout_h > 1 ? sb_layout_h : 1);
  CGFloat X = cx * kx, Y = cy * ky, R = r * kx; CFTimeInterval now = CACurrentMediaTime();
  int pick = -1; for (int i = 0; i < 14; i++) if (gc[i].v && !strcmp(gc[i].icon, icon) && now - gc[i].used > 0.004 && fabs(gc[i].v.center.x - X) < 60 && fabs(gc[i].v.center.y - Y) < 60) { pick = i; break; }
  if (pick < 0) for (int i = 0; i < 14; i++) if (!gc[i].v || gc[i].v.hidden) { pick = i; break; }
  if (pick < 0) return 0;
  GC *g = &gc[pick];
  if (!g->v) { g->v = glass_view(); g->ic = [UIImageView new]; g->ic.contentMode = UIViewContentModeCenter; g->ic.tintColor = UIColor.whiteColor; [g->v.contentView addSubview:g->ic]; [gcRoot addSubview:g->v]; }
  if (strcmp(g->icon, icon)) { snprintf(g->icon, sizeof g->icon, "%s", icon); g->ic.image = [sym(sf, fmax(15, R * 0.78)) imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]; }
#ifdef SB_HAVE_GLASS
  if (lit != g->lit) { g->lit = lit; if (@available(iOS 26.0, *)) { UIGlassEffect *e = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular]; e.interactive = YES; if (lit) e.tintColor = [UIColor systemBlueColor]; g->v.effect = e; } }
#endif
  [CATransaction begin]; [CATransaction setDisableActions:YES];
  CGFloat k = 1 - 0.08 * press; g->v.bounds = CGRectMake(0, 0, 2 * R, 2 * R); g->v.center = CGPointMake(X, Y); g->v.transform = CGAffineTransformMakeScale(k, k); g->v.layer.cornerRadius = R; g->ic.frame = g->v.contentView.bounds;
  g->v.alpha = alpha < 0 ? 0 : alpha > 1 ? 1 : alpha; g->v.hidden = alpha < 0.01; g->used = now;
  [CATransaction commit];
  return 1;
}

/* The player's pills (Episodes, Next episode, Audio & subtitles, Sources, Speed, the picture's size) in Apple's glass */
static NSString *sf_pill(const char *n) {
  static const char *A[][2] = { { "p_next", "forward.end.fill" }, { "p_eps", "list.bullet.rectangle.portrait" }, { "p_src", "square.stack.3d.up.fill" }, { "p_cc", "captions.bubble.fill" },
    { "p_spk", "speaker.wave.2.fill" }, { "p_asp", "aspectratio" }, { "fit", "aspectratio" }, { "p_ff", "gauge.with.dots.needle.67percent" }, { "p_rw", "gobackward" } };
  for (unsigned i = 0; i < sizeof A / sizeof A[0]; i++) if (!strcmp(n, A[i][0])) return [NSString stringWithUTF8String:A[i][1]];
  return nil; }
int pplat_glasspill(float x, float y, float w, float h, const char *icon, const char *label, int lit, float alpha, float press) {
  if (!glass_ok()) return 0;
  char a[32] = "", b[32] = ""; if (icon) { const char *sl = strchr(icon, '/'); snprintf(a, sizeof a, "%.*s", (int)(sl ? sl - icon : (long)strlen(icon)), icon); if (sl) snprintf(b, sizeof b, "%s", sl + 1); }
  NSString *s1 = a[0] ? sf_pill(a) : nil, *s2 = b[0] ? sf_pill(b) : nil; if ((a[0] && !s1) || (b[0] && !s2)) return 0; /* (a sign it has no system twin: the app draws the pill) */
  UIWindow *wn = ios_window(); if (!wn) return 0;
  if (!gcRoot) { pplat_glasscircle(-999, -999, 1, "ph_x", 0, 0, 0); if (!gcRoot) return 0; }
  CGSize s = wn.bounds.size; CGFloat kx = s.width / (sb_layout_w > 1 ? sb_layout_w : 1), ky = s.height / (sb_layout_h > 1 ? sb_layout_h : 1);
  CGFloat X = x * kx, Y = y * ky, W = w * kx, H = h * ky; CFTimeInterval now = CACurrentMediaTime();
  char key[96]; snprintf(key, sizeof key, "%s|%s", icon ? icon : "", label ? label : "");
  int pick = -1; for (int i = 0; i < 10; i++) if (gp[i].v && !strcmp(gp[i].key, key) && now - gp[i].used > 0.004) { pick = i; break; }
  if (pick < 0) for (int i = 0; i < 10; i++) if (!gp[i].v || gp[i].v.hidden || now - gp[i].used > 0.06) { pick = i; break; }
  if (pick < 0) return 0;
  GP *g = &gp[pick];
  if (!g->v) { g->v = glass_view(); g->i1 = [UIImageView new]; g->i2 = [UIImageView new]; g->lb = [UILabel new]; for (UIView *q in @[ g->i1, g->i2, g->lb ]) [g->v.contentView addSubview:q]; g->i1.contentMode = g->i2.contentMode = UIViewContentModeCenter; [gcRoot addSubview:g->v]; }
  if (strcmp(g->key, key)) { snprintf(g->key, sizeof g->key, "%s", key); CGFloat pt = fmax(14, H * 0.3);
    g->i1.image = s1 ? [sym(s1, pt) imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] : nil; g->i2.image = s2 ? [sym(s2, pt) imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] : nil;
    g->lb.text = label ? [NSString stringWithUTF8String:label] : nil; g->lb.font = [UIFont systemFontOfSize:fmax(13, H * 0.33) weight:UIFontWeightSemibold]; }
#ifdef SB_HAVE_GLASS
  if (lit != g->lit) { g->lit = lit; if (@available(iOS 26.0, *)) { UIGlassEffect *e = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular]; e.interactive = YES; if (lit) e.tintColor = [UIColor systemBlueColor]; g->v.effect = e; } }
#endif
  [CATransaction begin]; [CATransaction setDisableActions:YES];
  CGFloat k = 1 - 0.05 * press; g->v.bounds = CGRectMake(0, 0, W, H); g->v.center = CGPointMake(X + W / 2, Y + H / 2); g->v.transform = CGAffineTransformMakeScale(k, k); g->v.layer.cornerRadius = H / 2;
  CGFloat iw = H * 0.5, cx = 14 * kx; UIColor *c = UIColor.whiteColor; g->i1.tintColor = g->i2.tintColor = c; g->lb.textColor = c;
  if (!label) { CGFloat tot = (s1 ? iw : 0) + (s2 ? iw + 6 : 0); cx = (W - tot) / 2; }
  if (s1) { g->i1.hidden = NO; g->i1.frame = CGRectMake(cx, 0, iw, H); cx += iw + 6; } else g->i1.hidden = YES;
  if (s2) { g->i2.hidden = NO; g->i2.frame = CGRectMake(cx, 0, iw, H); cx += iw + 6; } else g->i2.hidden = YES;
  if (label) { g->lb.hidden = NO; g->lb.frame = CGRectMake(cx, 0, W - cx - 12 * kx, H); } else g->lb.hidden = YES;
  g->v.alpha = alpha < 0 ? 0 : alpha > 1 ? 1 : alpha; g->v.hidden = alpha < 0.01; g->used = now;
  [CATransaction commit];
  return 1;
}
