#import "WuqinHelloAPIKitRewriteConfig.h"

// SHELLX may be loaded after SpringBoard becomes active. Retry on bundle-load
// events (never a timer loop), then remove the observer after manager readiness.
static id WuqinHelloAPIKitRewriteShellBundleObserver;

static void wuqin_helloapikitrewrite_removeShellObserver(void) {
    id observer = WuqinHelloAPIKitRewriteShellBundleObserver;
    if (!observer) return;
    [NSNotificationCenter.defaultCenter removeObserver:observer];
    WuqinHelloAPIKitRewriteShellBundleObserver = nil;
}

static void wuqin_helloapikitrewrite_registerShellWhenReady(void) {
    if (!wuqin_helloapikitrewrite_shell()) return;
    wuqin_helloapikitrewrite_removeShellObserver();
    wuqin_helloapikitrewrite_toolbar();
}

static void wuqin_helloapikitrewrite_observeShellLoad(void) {
    if (WuqinHelloAPIKitRewriteShellBundleObserver) return;
    WuqinHelloAPIKitRewriteShellBundleObserver = [NSNotificationCenter.defaultCenter
        addObserverForName:NSBundleDidLoadNotification object:nil queue:NSOperationQueue.mainQueue
        usingBlock:^(__unused NSNotification *note) {
            wuqin_helloapikitrewrite_registerShellWhenReady();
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
                    wuqin_helloapikitrewrite_registerShellWhenReady();
                }];
            }
            wuqin_helloapikitrewrite_registerShellWhenReady();
            wuqin_helloapikitrewrite_toolbar();
        });
    }
}
