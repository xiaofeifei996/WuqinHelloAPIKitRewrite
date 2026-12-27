#import "WuqinHelloAPIKitRewriteConfig.h"
#import <objc/runtime.h>
#import <substrate.h>

// SHELLX 11.3 loads its Preferences bundle lazily. While the native controller
// builds its command sheet, insert one copy-only row just before Cancel.
static __weak UIViewController *WuqinHelloAPIKitRewriteCommandOwner;
static void (*WuqinHelloAPIKitRewriteOriginalShow)(id, SEL);
static void (*WuqinHelloAPIKitRewriteOriginalAdd)(id, SEL, UIAlertAction *);
static id WuqinHelloAPIKitRewriteCommandObserver;

static void wuqin_helloapikitrewrite_showCommands(id self, SEL cmd) {
    if (!WuqinHelloAPIKitRewriteOriginalShow) return;
    if (!NSThread.isMainThread || ![self isKindOfClass:UIViewController.class]) {
        WuqinHelloAPIKitRewriteOriginalShow(self, cmd);
        return;
    }
    UIViewController *previous = WuqinHelloAPIKitRewriteCommandOwner;
    WuqinHelloAPIKitRewriteCommandOwner = self;
    @try {
        WuqinHelloAPIKitRewriteOriginalShow(self, cmd);
    } @finally {
        WuqinHelloAPIKitRewriteCommandOwner = previous;
    }
}

static UIAlertAction *wuqin_helloapikitrewrite_command(UIAlertController *sheet, UIViewController *owner,
                                                       NSString *label, NSString *url) {
    if (sheet.preferredStyle != UIAlertControllerStyleActionSheet ||
        ![sheet.title isEqualToString:@"调用指令"] ||
        ![sheet.message isEqualToString:@"点击直接复制对应URL指令。"]) return nil;
    for (UIAlertAction *row in sheet.actions) {
        if ([row.title hasSuffix:url]) return nil;
    }
    __weak UIViewController *weakOwner = owner;
    NSString *title = [label stringByAppendingString:url];
    return [UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault
        handler:^(__unused UIAlertAction *tapped) {
            UIPasteboard.generalPasteboard.string = url;
            UIViewController *presenter = weakOwner;
            if (!presenter || !presenter.viewIfLoaded.window) return;
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"已复制"
                message:url preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:@"嗯嗯" style:UIAlertActionStyleCancel handler:nil]];
            [presenter presentViewController:alert animated:YES completion:nil];
        }];
}

static void wuqin_helloapikitrewrite_addCommand(UIAlertController *sheet, SEL cmd, UIAlertAction *action) {
    if (!WuqinHelloAPIKitRewriteOriginalAdd) return;
    UIViewController *owner = NSThread.isMainThread ? WuqinHelloAPIKitRewriteCommandOwner : nil;
    if (owner && [action isKindOfClass:UIAlertAction.class] && action.style == UIAlertActionStyleCancel) {
        UIAlertAction *hello = wuqin_helloapikitrewrite_command(sheet, owner, @"Hello 截图：",
                                                                 @WuqinHelloAPIKitRewriteCommandURL);
        if (hello) WuqinHelloAPIKitRewriteOriginalAdd(sheet, cmd, hello);
        UIAlertAction *longScreenshot = wuqin_helloapikitrewrite_command(sheet, owner, @"Ntonia 长截图：",
                                                              WuqinHelloAPIKitRewriteCJTURL);
        if (longScreenshot) WuqinHelloAPIKitRewriteOriginalAdd(sheet, cmd, longScreenshot);
    }
    WuqinHelloAPIKitRewriteOriginalAdd(sheet, cmd, action);
}

static void wuqin_helloapikitrewrite_attachCommands(void) {
    Class cls = NSClassFromString(@"SSAreaSettingsController");
    if (!cls) return;
    if (WuqinHelloAPIKitRewriteCommandObserver) {
        [NSNotificationCenter.defaultCenter removeObserver:WuqinHelloAPIKitRewriteCommandObserver];
        WuqinHelloAPIKitRewriteCommandObserver = nil;
    }
    SEL show = NSSelectorFromString(@"showURLSchemes");
    SEL add = @selector(addAction:);
    Class alert = UIAlertController.class;
    if (![cls isSubclassOfClass:UIViewController.class] ||
        !wuqin_helloapikitrewrite_instanceABI(cls, show, "v") ||
        class_getInstanceMethod(cls, show) == class_getInstanceMethod(class_getSuperclass(cls), show) ||
        !wuqin_helloapikitrewrite_instanceABI(alert, add, "v@")) return;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        MSHookMessageEx(cls, show, (IMP)wuqin_helloapikitrewrite_showCommands,
                        (IMP *)&WuqinHelloAPIKitRewriteOriginalShow);
        if (WuqinHelloAPIKitRewriteOriginalShow)
            MSHookMessageEx(alert, add, (IMP)wuqin_helloapikitrewrite_addCommand,
                            (IMP *)&WuqinHelloAPIKitRewriteOriginalAdd);
    });
}

void wuqin_helloapikitrewrite_installCommands(void) {
    if (!NSThread.isMainThread ||
        ![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.Preferences"]) return;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        WuqinHelloAPIKitRewriteCommandObserver = [NSNotificationCenter.defaultCenter
            addObserverForName:NSBundleDidLoadNotification object:nil queue:NSOperationQueue.mainQueue
            usingBlock:^(__unused NSNotification *note) { wuqin_helloapikitrewrite_attachCommands(); }];
        wuqin_helloapikitrewrite_attachCommands();
    });
}
