#import "WuqinHelloAPIKitRewriteConfig.h"
#import <notify.h>

// Shared on the main thread. The cooldown rejects duplicates; it never sleeps.
static bool wuqin_helloapikitrewrite_beginAction(void) {
    static double nextTap;
    return UIApplication.sharedApplication.isProtectedDataAvailable &&
        wuqin_helloapikitrewrite_acceptTap(NSProcessInfo.processInfo.systemUptime, &nextTap);
}

static void wuqin_helloapikitrewrite_screenshotOnMain(void) {
    if (!wuqin_helloapikitrewrite_beginAction()) return;
    uint32_t status = notify_post(WuqinHelloAPIKitRewriteOpenTopic);
    if (status != NOTIFY_STATUS_OK) {
        dispatch_async(dispatch_get_main_queue(), ^{
            wuqin_helloapikitrewrite_notice(@"系统未接受截图请求。请稍后再试。");
        });
    }
    // Startup registers the buttons. Never hold the post for a late provider.
    wuqin_helloapikitrewrite_toolbar();
}

// Both the URL handler and the SHELLX button use this path without a timer.
void wuqin_helloapikitrewrite_requestScreenshot(void) {
    if (NSThread.isMainThread) {
        wuqin_helloapikitrewrite_screenshotOnMain();
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{ wuqin_helloapikitrewrite_screenshotOnMain(); });
    }
}

// Open the requested app route with UIKit's verified public URL API.
// Keep its debounce separate from the screenshot/text actions.
void wuqin_helloapikitrewrite_openCJT(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ wuqin_helloapikitrewrite_openCJT(); });
        return;
    }
    UIApplication *app = UIApplication.sharedApplication;
    if (!app.isProtectedDataAvailable) return;
    SEL selector = @selector(openURL:options:completionHandler:);
    NSURL *url = [NSURL URLWithString:WuqinHelloAPIKitRewriteCJTURL];
    if (!url || !wuqin_helloapikitrewrite_matches(app, selector, "v@@?")) {
        wuqin_helloapikitrewrite_notice(@"当前系统不支持打开 Ntonia 长截图指令。");
        return;
    }
    [app openURL:url options:@{} completionHandler:^(BOOL success) {
        if (!success) dispatch_async(dispatch_get_main_queue(), ^{
            wuqin_helloapikitrewrite_notice([NSString stringWithFormat:@"无法打开 Ntonia 长截图指令 %@，请确认已安装对应应用。",
                                                WuqinHelloAPIKitRewriteCJTURL]);
        });
    }];
}

// Only the text panel needs time for the SHELLX menu to dismiss.
static void wuqin_helloapikitrewrite_scheduleText(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!wuqin_helloapikitrewrite_beginAction()) return;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 350 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
            if (!UIApplication.sharedApplication.isProtectedDataAvailable) return;
            wuqin_helloapikitrewrite_text();
        });
    });
}

// Keep the original screenshot and text item implementations unchanged.
// Some SHELLX releases resolve settings and bottom actions from concrete classes.
@interface WuqinHelloAPIKitRewriteItem : NSObject <WuqinHelloAPIKitRewriteIdentity>
- (BOOL)wuqin_helloapikitrewrite_isText;
@end

@implementation WuqinHelloAPIKitRewriteItem
- (BOOL)wuqin_helloapikitrewrite_isText { return NO; }
- (NSString *)pluginIdentifier {
    return [self wuqin_helloapikitrewrite_isText] ? WuqinHelloAPIKitRewriteTextID : WuqinHelloAPIKitRewriteOpenID;
}
- (NSString *)tweakIdentifier { return WuqinHelloAPIKitRewriteDomain; }
- (NSString *)name { return [self wuqin_helloapikitrewrite_isText] ? @"Hello 文本" : @"Hello 截图"; }
- (NSString *)info {
    return [self wuqin_helloapikitrewrite_isText] ? @"输入或粘贴文本，选择翻译、分词或预设" : @"请求打开 Hello 截图选区";
}
- (UIImage *)image {
    NSString *symbol = [self wuqin_helloapikitrewrite_isText] ? @"text.quote" : @"viewfinder";
    return [UIImage systemImageNamed:symbol] ?: [UIImage systemImageNamed:@"circle"];
}
- (UIImage *)imageForMenuAndSettings { return self.image; }
- (NSString *)developer { return @"wuqin"; }
- (NSString *)email { return @""; }
- (NSString *)twitter { return @""; }
- (NSString *)website { return @""; }
- (BOOL)showInSettings { return YES; }
- (BOOL)shouldRegister { return YES; }
- (BOOL)disabledInitially { return NO; }
- (BOOL)removeSnapAfterProcessing { return YES; }
- (BOOL)isBottomPlugin { return YES; }
- (void)bottomPluginActionTapped {
    if ([self wuqin_helloapikitrewrite_isText]) wuqin_helloapikitrewrite_scheduleText();
    else wuqin_helloapikitrewrite_requestScreenshot();
}
@end

@interface WuqinHelloAPIKitRewriteTextItem : WuqinHelloAPIKitRewriteItem
@end
@implementation WuqinHelloAPIKitRewriteTextItem
- (BOOL)wuqin_helloapikitrewrite_isText { return YES; }
@end

// CJT has its own concrete class and registration call. Keep it isolated from
// the previously working screenshot/text classes and their registration batch.
@interface WuqinHelloAPIKitRewriteCJTItem : NSObject <WuqinHelloAPIKitRewriteIdentity>
@end
@implementation WuqinHelloAPIKitRewriteCJTItem
- (NSString *)pluginIdentifier { return WuqinHelloAPIKitRewriteCJTID; }
- (NSString *)tweakIdentifier { return WuqinHelloAPIKitRewriteDomain; }
- (NSString *)name { return @"Ntonia 长截图"; }
- (NSString *)info { return [@"打开 Ntonia 长截图：" stringByAppendingString:WuqinHelloAPIKitRewriteCJTURL]; }
- (UIImage *)image {
    return [UIImage systemImageNamed:@"arrow.up.forward.app"] ?: [UIImage systemImageNamed:@"circle"];
}
- (UIImage *)imageForMenuAndSettings { return self.image; }
- (NSString *)developer { return @"wuqin"; }
- (NSString *)email { return @""; }
- (NSString *)twitter { return @""; }
- (NSString *)website { return @""; }
- (BOOL)showInSettings { return YES; }
- (BOOL)shouldRegister { return YES; }
- (BOOL)disabledInitially { return NO; }
- (BOOL)removeSnapAfterProcessing { return YES; }
- (BOOL)isBottomPlugin { return YES; }
- (void)bottomPluginActionTapped { wuqin_helloapikitrewrite_openCJT(); }
@end

BOOL wuqin_helloapikitrewrite_shell(void) {
    if (!NSThread.isMainThread) return NO;
    @try {
        id<WuqinHelloAPIKitRewriteShellManager> manager = wuqin_helloapikitrewrite_instance(@"SHELLXPluginManager");
        if (!manager || !wuqin_helloapikitrewrite_matches(manager, @selector(plugins), "@") ||
            !wuqin_helloapikitrewrite_matches(manager, @selector(registerPlugin:), "v@")) return NO;
        // Keep this previous-release batch and its class identities intact.
        wuqin_helloapikitrewrite_registerEntries(manager, @[[WuqinHelloAPIKitRewriteItem new],
                                                           [WuqinHelloAPIKitRewriteTextItem new]]);
        // Register the optional CJT item on a later main-queue turn so it cannot
        // interrupt or change the already-working legacy menu registration.
        dispatch_async(dispatch_get_main_queue(), ^{
            @try {
                wuqin_helloapikitrewrite_registerEntries(manager, @[[WuqinHelloAPIKitRewriteCJTItem new]]);
            } @catch (NSException *error) {
                NSLog(@"[WuqinHelloAPIKitRewrite] CJT registration stopped (%@)", error.name);
            }
        });
        return YES;
    } @catch (NSException *error) {
        NSLog(@"[WuqinHelloAPIKitRewrite] SHELLX registration stopped (%@)", error.name);
        return NO;
    }
}
