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
    static double nextTap;
    UIApplication *app = UIApplication.sharedApplication;
    if (!app.isProtectedDataAvailable ||
        !wuqin_helloapikitrewrite_acceptTap(NSProcessInfo.processInfo.systemUptime, &nextTap)) return;
    SEL selector = @selector(openURL:options:completionHandler:);
    NSURL *url = [NSURL URLWithString:WuqinHelloAPIKitRewriteCJTURL];
    if (!url || !wuqin_helloapikitrewrite_matches(app, selector, "v@@?")) {
        wuqin_helloapikitrewrite_notice(@"当前系统不支持打开 CJT 指令。");
        return;
    }
    [app openURL:url options:@{} completionHandler:^(BOOL success) {
        if (!success) dispatch_async(dispatch_get_main_queue(), ^{
            wuqin_helloapikitrewrite_notice([NSString stringWithFormat:@"无法打开 %@，请确认已安装对应应用。",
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

// SHELLX 11.3 resolves its no-argument bottom action by selector. The two
// concrete classes are deliberately distinct even if a manager keys on class.
@interface WuqinHelloAPIKitRewriteItem : NSObject <WuqinHelloAPIKitRewriteIdentity>
- (BOOL)wuqin_helloapikitrewrite_isText;
- (BOOL)wuqin_helloapikitrewrite_isCJT;
@end

@implementation WuqinHelloAPIKitRewriteItem
- (BOOL)wuqin_helloapikitrewrite_isText { return NO; }
- (BOOL)wuqin_helloapikitrewrite_isCJT { return NO; }
- (NSString *)pluginIdentifier {
    if ([self wuqin_helloapikitrewrite_isText]) return WuqinHelloAPIKitRewriteTextID;
    if ([self wuqin_helloapikitrewrite_isCJT]) return WuqinHelloAPIKitRewriteCJTID;
    return WuqinHelloAPIKitRewriteOpenID;
}
- (NSString *)tweakIdentifier { return WuqinHelloAPIKitRewriteDomain; }
- (NSString *)name {
    if ([self wuqin_helloapikitrewrite_isText]) return @"Hello 文本";
    if ([self wuqin_helloapikitrewrite_isCJT]) return @"CJT";
    return @"Hello 截图";
}
- (NSString *)info {
    if ([self wuqin_helloapikitrewrite_isText]) return @"输入或粘贴文本，选择翻译、分词或预设";
    if ([self wuqin_helloapikitrewrite_isCJT]) return [@"打开 " stringByAppendingString:WuqinHelloAPIKitRewriteCJTURL];
    return @"请求打开 Hello 截图选区";
}
- (UIImage *)image {
    NSString *symbol = [self wuqin_helloapikitrewrite_isText] ? @"text.quote" :
        ([self wuqin_helloapikitrewrite_isCJT] ? @"arrow.up.forward.app" : @"viewfinder");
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
    else if ([self wuqin_helloapikitrewrite_isCJT]) wuqin_helloapikitrewrite_openCJT();
    else wuqin_helloapikitrewrite_requestScreenshot();
}
@end

@interface WuqinHelloAPIKitRewriteTextItem : WuqinHelloAPIKitRewriteItem
@end
@implementation WuqinHelloAPIKitRewriteTextItem
- (BOOL)wuqin_helloapikitrewrite_isText { return YES; }
@end

@interface WuqinHelloAPIKitRewriteCJTItem : WuqinHelloAPIKitRewriteItem
@end
@implementation WuqinHelloAPIKitRewriteCJTItem
- (BOOL)wuqin_helloapikitrewrite_isCJT { return YES; }
@end

void wuqin_helloapikitrewrite_shell(void) {
    if (!NSThread.isMainThread) return;
    @try {
        id<WuqinHelloAPIKitRewriteShellManager> manager = wuqin_helloapikitrewrite_instance(@"SHELLXPluginManager");
        wuqin_helloapikitrewrite_registerEntries(manager, @[[WuqinHelloAPIKitRewriteItem new],
                                                           [WuqinHelloAPIKitRewriteTextItem new],
                                                           [WuqinHelloAPIKitRewriteCJTItem new]]);
    } @catch (NSException *error) {
        NSLog(@"[WuqinHelloAPIKitRewrite] SHELLX registration stopped (%@)", error.name);
    }
}
