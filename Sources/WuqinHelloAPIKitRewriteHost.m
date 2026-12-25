#import "WuqinHelloAPIKitRewriteConfig.h"

// Never create a higher-level window, and never choose a background scene.
UIViewController *wuqin_helloapikitrewrite_presenter(void) {
    if (!NSThread.isMainThread) return nil;
    UIApplication *app = UIApplication.sharedApplication;
    if (!app.isProtectedDataAvailable) return nil;
    for (UIScene *scene in app.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState != UISceneActivationStateForegroundActive) continue;
        UIWindow *window = ((UIWindowScene *)scene).keyWindow;
        if (!window || window.isHidden || window.alpha <= 0) continue;
        UIViewController *host = window.rootViewController;
        while (host.presentedViewController) host = host.presentedViewController;
        if (!host.viewIfLoaded.window || host.isBeingDismissed || host.isBeingPresented ||
            [host isKindOfClass:UIAlertController.class]) continue;
        return host;
    }
    return nil;
}

void wuqin_helloapikitrewrite_notice(NSString *message) {
    UIViewController *host = wuqin_helloapikitrewrite_presenter();
    if (!host) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Hello API 工具箱" message:message
        preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleDefault handler:nil]];
    [host presentViewController:alert animated:YES completion:nil];
}
