#import "WuqinHelloAPIKitRewriteConfig.h"
#import <substrate.h>

// Limit routing to the same two SpringBoard methods used by SHELLX. Forward all
// other URLs to the corresponding implementation with its original arguments.
static BOOL (*WuqinHelloAPIKitRewriteSingleBool)(id, SEL, id);
static void (*WuqinHelloAPIKitRewriteSingleVoid)(id, SEL, id);
static BOOL (*WuqinHelloAPIKitRewriteFlagBool)(id, SEL, id, BOOL);
static void (*WuqinHelloAPIKitRewriteFlagVoid)(id, SEL, id, BOOL);

static BOOL wuqin_helloapikitrewrite_route(id url) {
    if (![url isKindOfClass:NSURL.class]) return NO;
    NSString *text = [(NSURL *)url absoluteString];
    if (text.length > sizeof(WuqinHelloAPIKitRewriteCommandURL) - 1) return NO;
    NSData *bytes = [text dataUsingEncoding:NSUTF8StringEncoding allowLossyConversion:NO];
    if (!bytes || !wuqin_helloapikitrewrite_matchesURL(bytes.bytes, bytes.length)) return NO;
    wuqin_helloapikitrewrite_requestScreenshot();
    return YES; // Consumed, not a statement that the screenshot UI opened.
}

static BOOL wuqin_helloapikitrewrite_singleBool(id self, SEL cmd, id url) {
    if (wuqin_helloapikitrewrite_route(url)) return YES;
    return WuqinHelloAPIKitRewriteSingleBool && WuqinHelloAPIKitRewriteSingleBool(self, cmd, url);
}

static void wuqin_helloapikitrewrite_singleVoid(id self, SEL cmd, id url) {
    if (!wuqin_helloapikitrewrite_route(url) && WuqinHelloAPIKitRewriteSingleVoid)
        WuqinHelloAPIKitRewriteSingleVoid(self, cmd, url);
}

static BOOL wuqin_helloapikitrewrite_flagBool(id self, SEL cmd, id url, BOOL publicOnly) {
    if (wuqin_helloapikitrewrite_route(url)) return YES;
    return WuqinHelloAPIKitRewriteFlagBool && WuqinHelloAPIKitRewriteFlagBool(self, cmd, url, publicOnly);
}

static void wuqin_helloapikitrewrite_flagVoid(id self, SEL cmd, id url, BOOL publicOnly) {
    if (!wuqin_helloapikitrewrite_route(url) && WuqinHelloAPIKitRewriteFlagVoid)
        WuqinHelloAPIKitRewriteFlagVoid(self, cmd, url, publicOnly);
}

void wuqin_helloapikitrewrite_installURL(void) {
    if (!NSThread.isMainThread ||
        ![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Class cls = NSClassFromString(@"SpringBoard");
        SEL single = NSSelectorFromString(@"applicationOpenURL:");
        SEL flag = NSSelectorFromString(@"applicationOpenURL:publicURLsOnly:");
        if (wuqin_helloapikitrewrite_instanceABI(cls, single, "B@")) {
            MSHookMessageEx(cls, single, (IMP)wuqin_helloapikitrewrite_singleBool,
                            (IMP *)&WuqinHelloAPIKitRewriteSingleBool);
        } else if (wuqin_helloapikitrewrite_instanceABI(cls, single, "v@")) {
            MSHookMessageEx(cls, single, (IMP)wuqin_helloapikitrewrite_singleVoid,
                            (IMP *)&WuqinHelloAPIKitRewriteSingleVoid);
        }
        if (wuqin_helloapikitrewrite_instanceABI(cls, flag, "B@B")) {
            MSHookMessageEx(cls, flag, (IMP)wuqin_helloapikitrewrite_flagBool,
                            (IMP *)&WuqinHelloAPIKitRewriteFlagBool);
        } else if (wuqin_helloapikitrewrite_instanceABI(cls, flag, "v@B")) {
            MSHookMessageEx(cls, flag, (IMP)wuqin_helloapikitrewrite_flagVoid,
                            (IMP *)&WuqinHelloAPIKitRewriteFlagVoid);
        }
    });
}
