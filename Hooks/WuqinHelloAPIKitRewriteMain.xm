#import "WuqinHelloAPIKitRewriteConfig.h"

// Do not hook SpringBoard or poll either dependency. Process startup gets one
// main-queue turn and, if it has not fired already, the launch notification.
__attribute__((constructor))
static void wuqin_helloapikitrewrite_start(void) {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;
        dispatch_async(dispatch_get_main_queue(), ^{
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
                    wuqin_helloapikitrewrite_shell();
                    wuqin_helloapikitrewrite_toolbar();
                }];
            }
            wuqin_helloapikitrewrite_shell();
            wuqin_helloapikitrewrite_toolbar();
        });
    }
}
