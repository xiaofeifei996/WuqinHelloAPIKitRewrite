#import "WuqinHelloAPIKitRewriteConfig.h"
#import <notify.h>

static void wuqin_helloapikitrewrite_open(void) {
    // A late-loaded toolbar can still join this user-initiated request.
    wuqin_helloapikitrewrite_toolbar();
    uint32_t status = notify_post(WuqinHelloAPIKitRewriteOpenTopic);
    if (status != NOTIFY_STATUS_OK) {
        wuqin_helloapikitrewrite_notice(@"系统未接受截图请求。请稍后再试。");
    }
}

// SHELLX 11.3 resolves its no-argument bottom action by selector. The two
// concrete classes are deliberately distinct even if a manager keys on class.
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
    // Let SHELLX dismiss its own UI first. Schedule only from this explicit tap.
    dispatch_async(dispatch_get_main_queue(), ^{
        static double nextTap;
        if (!wuqin_helloapikitrewrite_acceptTap(NSProcessInfo.processInfo.systemUptime, &nextTap)) return;
        BOOL text = [self wuqin_helloapikitrewrite_isText];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 350 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
            if (!UIApplication.sharedApplication.isProtectedDataAvailable) return;
            if (text) wuqin_helloapikitrewrite_text();
            else wuqin_helloapikitrewrite_open();
        });
    });
}
@end

@interface WuqinHelloAPIKitRewriteTextItem : WuqinHelloAPIKitRewriteItem
@end
@implementation WuqinHelloAPIKitRewriteTextItem
- (BOOL)wuqin_helloapikitrewrite_isText { return YES; }
@end

static NSSet<NSString *> *wuqin_helloapikitrewrite_ids(id collection) {
    NSMutableSet<NSString *> *ids = [NSMutableSet set];
    NSArray *items = nil;
    if ([collection isKindOfClass:NSDictionary.class]) {
        items = [collection allValues];
        for (id key in [collection allKeys]) {
            if ([key isKindOfClass:NSString.class]) [ids addObject:key];
        }
    } else if ([collection isKindOfClass:NSArray.class]) items = [collection copy];
    else if ([collection isKindOfClass:NSSet.class]) items = [collection allObjects];
    else return nil;
    for (id<WuqinHelloAPIKitRewriteIdentity> item in items) {
        if ([item isKindOfClass:NSString.class]) {
            [ids addObject:(NSString *)item];
        } else if (wuqin_helloapikitrewrite_matches(item, @selector(pluginIdentifier), "@")) {
            id key = [item pluginIdentifier];
            if ([key isKindOfClass:NSString.class]) [ids addObject:key];
        } // Ignore unrelated metadata in a mixed collection, not the entire menu.
    }
    return ids;
}

void wuqin_helloapikitrewrite_shell(void) {
    if (!NSThread.isMainThread) return;
    static NSMutableDictionary<NSString *, WuqinHelloAPIKitRewriteItem *> *registered;
    @try {
        id<WuqinHelloAPIKitRewriteShellManager> manager = wuqin_helloapikitrewrite_instance(@"SHELLXPluginManager");
        if (!wuqin_helloapikitrewrite_matches(manager, @selector(plugins), "@") ||
            !wuqin_helloapikitrewrite_matches(manager, @selector(registerPlugin:), "v@")) return;
        if (!registered) registered = [NSMutableDictionary dictionary];
        for (WuqinHelloAPIKitRewriteItem *item in @[[WuqinHelloAPIKitRewriteItem new], [WuqinHelloAPIKitRewriteTextItem new]]) {
            NSString *key = item.pluginIdentifier;
            NSSet *ids = wuqin_helloapikitrewrite_ids([manager plugins]);
            if (!ids) return;
            if ([ids containsObject:key] || registered[key]) continue;
            [manager registerPlugin:item];
            if ([wuqin_helloapikitrewrite_ids([manager plugins]) containsObject:key]) registered[key] = item;
        }
    } @catch (NSException *error) {
        NSLog(@"[WuqinHelloAPIKitRewrite] SHELLX registration stopped (%@)", error.name);
    }
}
