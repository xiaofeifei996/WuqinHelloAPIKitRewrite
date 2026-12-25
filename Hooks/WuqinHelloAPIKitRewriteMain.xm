#import "WuqinHelloAPIKitRewriteConfig.h"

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
