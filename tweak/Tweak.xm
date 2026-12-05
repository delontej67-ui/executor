// Tweak.xm - minimal, hidden menu shell
#import <UIKit/UIKit.h>

static UIWindow *gWin;
static UIButton *gDot;
static BOOL gOpen = NO;

static UIViewController *panel(void) {
    UIViewController *vc = [UIViewController new];
    vc.view.backgroundColor = [UIColor colorWithWhite:0.06 alpha:0.96];
    UILabel *l = [UILabel new];
    l.text = @"RobloxSupport";
    l.textColor = UIColor.whiteColor;
    l.font = [UIFont boldSystemFontOfSize:20];
    l.translatesAutoresizingMaskIntoConstraints = NO;
    [vc.view addSubview:l];
    [NSLayoutConstraint activateConstraints:@[
        [l.centerXAnchor constraintEqualToAnchor:vc.view.centerXAnchor],
        [l.centerYAnchor constraintEqualToAnchor:vc.view.centerYAnchor],
    ]];
    return vc;
}

static void buildMenu(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        CGRect b = UIScreen.mainScreen.bounds;
        gWin = [[UIWindow alloc] initWithFrame:b];
        gWin.windowLevel = UIWindowLevelAlert + 1;
        gWin.backgroundColor = UIColor.clearColor;
        gWin.rootViewController = [UIViewController new];
        gWin.hidden = NO;

        gDot = [UIButton buttonWithType:UIButtonTypeCustom];
        gDot.frame = CGRectMake(b.size.width - 56, b.size.height / 2, 34, 34);
        gDot.backgroundColor = [UIColor colorWithWhite:1 alpha:0.14];
        gDot.layer.cornerRadius = 17;
        gDot.layer.borderWidth = 1;
        gDot.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.35].CGColor;
        [gDot addTarget:gDot action:@selector(show) forControlEvents:UIControlEventTouchUpInside];

        UILongPressGestureRecognizer *lp =
            [[UILongPressGestureRecognizer alloc] initWithTarget:gDot action:@selector(show)];
        [gDot addGestureRecognizer:lp];

        UIPanGestureRecognizer *pan =
            [[UIPanGestureRecognizer alloc] initWithTarget:gDot action:@selector(drag:)];
        [gDot addGestureRecognizer:pan];

        [gWin.rootViewController.view addSubview:gDot];
    });
}

static void drag(UIPanGestureRecognizer *g) {
    UIView *v = g.view;
    CGPoint t = [g translationInView:v.superview];
    v.center = CGPointMake(v.center.x + t.x, v.center.y + t.y);
    [g setTranslation:CGPointZero inView:v.superview];
}

static void show(void) {
    if (gOpen) return;
    gOpen = YES;
    UIViewController *vc = panel();
    vc.modalPresentationStyle = UIModalPresentationFormSheet;
    [gWin.rootViewController presentViewController:vc animated:YES completion:nil];
}

__attribute__((constructor))
static void init(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC),
                   dispatch_get_main_queue(), ^{ buildMenu(); });
}
