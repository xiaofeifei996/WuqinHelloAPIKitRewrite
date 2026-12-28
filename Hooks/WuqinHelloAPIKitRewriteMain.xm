#import "WuqinHelloAPIKitRewriteConfig.h"

// SHELLX may initialize its singleton after SpringBoard's bundle-load event.
// Confirm both legacy IDs and use bounded launch retries; never run a timer loop.
static id WuqinHelloAPIKitRewriteShellBundleObserver;
static BOOL WuqinHelloAPIKitRewriteShellReady;
static NSUInteger WuqinHelloAPIKitRewriteShellRetryIndex;
static const NSTimeInterval WuqinHelloAPIKitRewriteShellRetryDelays[] = {1, 2, 5, 12, 30};

static void wuqin_helloapikitrewrite_removeShellObserver(void) {
    id observer = WuqinHelloAPIKitRewriteShellBundleObserver;
    if (!observer) return;
    [NSNotificationCenter.defaultCenter removeObserver:observer];
    WuqinHelloAPIKitRewriteShellBundleObserver = nil;
}

static BOOL wuqin_helloapikitrewrite_registerShellWhenReady(void) {
    if (WuqinHelloAPIKitRewriteShellReady) return YES;
    if (!wuqin_helloapikitrewrite_shell()) return NO;
    WuqinHelloAPIKitRewriteShellReady = YES;
    wuqin_helloapikitrewrite_removeShellObserver();
    wuqin_helloapikitrewrite_toolbar();
    return YES;
}

static void wuqin_helloapikitrewrite_scheduleShellRetry(void) {
    const NSUInteger count = sizeof(WuqinHelloAPIKitRewriteShellRetryDelays) /
        sizeof(WuqinHelloAPIKitRewriteShellRetryDelays[0]);
    if (WuqinHelloAPIKitRewriteShellReady || WuqinHelloAPIKitRewriteShellRetryIndex >= count) return;
    NSTimeInterval delay = WuqinHelloAPIKitRewriteShellRetryDelays[WuqinHelloAPIKitRewriteShellRetryIndex++];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (WuqinHelloAPIKitRewriteShellReady) return;
        if (!wuqin_helloapikitrewrite_registerShellWhenReady())
            wuqin_helloapikitrewrite_scheduleShellRetry();
    });
}

static void wuqin_helloapikitrewrite_observeShellLoad(void) {
    if (WuqinHelloAPIKitRewriteShellBundleObserver) return;
    WuqinHelloAPIKitRewriteShellBundleObserver = [NSNotificationCenter.defaultCenter
        addObserverForName:NSBundleDidLoadNotification object:nil queue:NSOperationQueue.mainQueue
        usingBlock:^(__unused NSNotification *note) {
            if (!wuqin_helloapikitrewrite_registerShellWhenReady())
                wuqin_helloapikitrewrite_scheduleShellRetry();
        }];
}

// Settings only adds a copy command. The screenshot and plugin paths stay in SpringBoard.
__attribute__((constructor))
static void wuqin_helloapikitrewrite_start(void) {
    @autoreleasepool {
        NSString *host = NSBundle.mainBundle.bundleIdentifier;
        if ([host isEqualToString:@"com.apple.Preferences"]) {
            dispatch_async(dispatch_get_main_queue(), ^{ wuqin_helloapikitrewrite_installCommands(); });
            return;
        }
        if (![host isEqualToString:@"com.apple.springboard"]) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            wuqin_helloapikitrewrite_installURL();
            wuqin_helloapikitrewrite_observeShellLoad();
            UIApplication *app = UIApplication.sharedApplication;
            if (!app || app.applicationState != UIApplicationStateActive) {
                NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
                __block __weak id token = nil;
                token = [center addObserverForName:UIApplicationDidFinishLaunchingNotification
                                            object:nil queue:NSOperationQueue.mainQueue
                                        usingBlock:^(NSNotification *note) {
                    (void)note;
                    id observer = token;
                    if (observer) [NSNotificationCenter.defaultCenter removeObserver:observer];
                    if (!wuqin_helloapikitrewrite_registerShellWhenReady())
                        wuqin_helloapikitrewrite_scheduleShellRetry();
                }];
            }
            if (!wuqin_helloapikitrewrite_registerShellWhenReady())
                wuqin_helloapikitrewrite_scheduleShellRetry();
            wuqin_helloapikitrewrite_toolbar();
        });
    }
}
