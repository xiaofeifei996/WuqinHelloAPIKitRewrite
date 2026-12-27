#import "WuqinHelloAPIKitRewriteConfig.h"
#import <objc/runtime.h>
#include <stdio.h>
#include <stdlib.h>

static NSString *mode;
static Class selected;
static id items;
static NSArray *bottom;
static NSMutableSet *pending;
static unsigned syncs;
static BOOL reentered, refused, threw;

// A production @catch must never swallow a failed check.
#define CHECK(expr) do { if (!(expr)) { \
    NSLog(@"FAIL native/%@:%d: %s (pending: %@)", mode, __LINE__, #expr, pending); \
    exit(1); \
} } while (0)

@interface WuqinHelloAPIKitRewriteTestEntry : NSObject <WuqinHelloAPIKitRewriteIdentity>
@property(nonatomic, copy) NSString *pluginIdentifier;
@end
@implementation WuqinHelloAPIKitRewriteTestEntry @end

static id wuqin_helloapikitrewrite_testEntry(NSString *key) {
    WuqinHelloAPIKitRewriteTestEntry *entry = [WuqinHelloAPIKitRewriteTestEntry new];
    entry.pluginIdentifier = key;
    return entry;
}

static NSString *wuqin_helloapikitrewrite_testID(int slot) {
    return [NSString stringWithFormat:@"cn.zqbb.snapper3.plugin.ai.action.%d", slot];
}

@interface WuqinHelloAPIKitRewriteTestAction : NSObject { int _slot; }
@end
@implementation WuqinHelloAPIKitRewriteTestAction
- (void)setMySnapperAction_:(int)value { CHECK(value >= 1 && value <= 4); _slot = value; }
- (int)mySnapperAction_ { return _slot == 2 && [mode isEqual:@"mismatch"] ? 0 : _slot; }
- (NSString *)pluginIdentifier {
    if (_slot == 3 && [mode isEqual:@"mismatch"]) return @"wrong.id";
    return wuqin_helloapikitrewrite_testID(_slot);
}
- (void)processImage:(UIImage *)image { (void)image; CHECK(NO); }
@end

@interface WuqinHelloAPIKitRewriteTestGuarded : WuqinHelloAPIKitRewriteTestAction @end
@implementation WuqinHelloAPIKitRewriteTestGuarded
// Let Clang emit the target's actual BOOL encoding (including c on Intel).
- (BOOL)shouldRegister {
    if (![mode isEqual:@"gate"]) return YES;
    if (_slot == 2) { refused = YES; return NO; }
    if (_slot == 3) { threw = YES; [NSException raise:@"GateError" format:@"fixture"]; }
    return YES;
}
@end

static Class wuqin_helloapikitrewrite_testAlias(const char *name, Class base, SEL bad, const char *types) {
    Class cls = objc_allocateClassPair(base, name, 0);
    CHECK(cls);
    if (bad) CHECK(class_addMethod(cls, bad, [base instanceMethodForSelector:bad], types));
    objc_registerClassPair(cls);
    return cls;
}

@interface WuqinHelloAPIKitRewriteTestManager : NSObject <WuqinHelloAPIKitRewriteShellManager> @end
@implementation WuqinHelloAPIKitRewriteTestManager
- (id)plugins { return [items copy]; }
- (void)registerPlugin:(id)plugin {
    NSString *key = [plugin pluginIdentifier];
    CHECK([bottom indexOfObjectIdenticalTo:plugin] != NSNotFound || object_getClass(plugin) == selected);
    if ([mode isEqual:@"host"] || [mode isEqual:@"refused"]) {
        if ([key isEqual:wuqin_helloapikitrewrite_testID(2)]) { refused = YES; return; }
        if ([mode isEqual:@"host"] && [key isEqual:wuqin_helloapikitrewrite_testID(3)]) {
            threw = YES;
            [NSException raise:@"HostError" format:@"fixture"];
        }
    }
    CHECK([pending containsObject:key]); // unexpected, occupied or already submitted
    [pending removeObject:key];
    if (!reentered && [mode isEqual:@"reenter"]) {
        reentered = YES;
        wuqin_helloapikitrewrite_registerEntries(self, bottom); // before publication
    }
    if ([items isKindOfClass:NSDictionary.class]) [items setObject:plugin forKey:key];
    else [items addObject:plugin];
}
@end

@interface WuqinHelloAPIKitRewriteTestSyncManager : WuqinHelloAPIKitRewriteTestManager @end
@implementation WuqinHelloAPIKitRewriteTestSyncManager
- (void)syncPluginsToSettings { CHECK(!pending.count); ++syncs; }
@end

int main(int argc, char **argv) {
    @autoreleasepool {
        CHECK(argc == 2);
        mode = @(argv[1]);
        NSString *open = WuqinHelloAPIKitRewriteOpenID, *text = WuqinHelloAPIKitRewriteTextID;
        NSString *a = wuqin_helloapikitrewrite_testID(1), *b = wuqin_helloapikitrewrite_testID(2);
        NSString *c = wuqin_helloapikitrewrite_testID(3), *d = wuqin_helloapikitrewrite_testID(4);
        NSString *cjt = WuqinHelloAPIKitRewriteCJTID;
        bottom = @[wuqin_helloapikitrewrite_testEntry(open), wuqin_helloapikitrewrite_testEntry(text),
                   wuqin_helloapikitrewrite_testEntry(cjt)];
        NSArray *want = @[open, text, cjt, a, b, c, d];
        items = [NSMutableArray array];
        WuqinHelloAPIKitRewriteTestManager *manager = [WuqinHelloAPIKitRewriteTestSyncManager new];
        Class plain = WuqinHelloAPIKitRewriteTestAction.class, guarded = WuqinHelloAPIKitRewriteTestGuarded.class;
        if ([mode isEqual:@"absent"]) {
            want = @[open, text, cjt];
        } else if ([mode isEqual:@"new-only"]) {
            manager = [WuqinHelloAPIKitRewriteTestManager new]; // neither optional method
            selected = wuqin_helloapikitrewrite_testAlias("NYIBQT", plain, NULL, NULL);
            items = [NSMutableSet setWithArray:@[text, cjt, wuqin_helloapikitrewrite_testEntry(c), @42]];
            want = @[open, a, b, d];
        } else if ([mode isEqual:@"fallback"]) {
            wuqin_helloapikitrewrite_testAlias("TBPJTG", plain, @selector(setMySnapperAction_:), "v@:q");
            selected = wuqin_helloapikitrewrite_testAlias("NYIBQT", guarded, NULL, NULL);
        } else if ([mode isEqual:@"bad-abi"]) {
            wuqin_helloapikitrewrite_testAlias("TBPJTG", plain, @selector(processImage:), "i@:@");
            wuqin_helloapikitrewrite_testAlias("NYIBQT", plain, @selector(mySnapperAction_), "q@:");
            want = @[open, text, cjt];
        } else if ([mode isEqual:@"bad-gate"]) {
            wuqin_helloapikitrewrite_testAlias("TBPJTG", plain, @selector(pluginIdentifier), "i@:");
            wuqin_helloapikitrewrite_testAlias("NYIBQT", guarded, @selector(shouldRegister), "i@:");
            want = @[open, text, cjt];
        } else {
            selected = wuqin_helloapikitrewrite_testAlias("TBPJTG", guarded, NULL, NULL);
            wuqin_helloapikitrewrite_testAlias("NYIBQT", plain, NULL, NULL);
            if ([mode isEqual:@"unknown-array"]) {
                items = @42;
                wuqin_helloapikitrewrite_registerEntries(manager, bottom);
                CHECK(!syncs); // pending is nil: any submission above also fails
                items = [@[open, wuqin_helloapikitrewrite_testEntry(b), NSNull.null] mutableCopy];
                want = @[text, cjt, a, c, d];
            } else if ([mode isEqual:@"dict"]) {
                items = [@{a: @42, @"x": wuqin_helloapikitrewrite_testEntry(b), @7: text} mutableCopy];
                want = @[open, cjt, c, d];
            } else if ([mode isEqual:@"refused"]) {
                items = [@[open, text, cjt, a, c, d] mutableCopy];
                want = @[];
            } else if ([@[@"gate", @"mismatch", @"host"] containsObject:mode]) {
                want = @[open, text, cjt, a, d];
            } else CHECK([mode isEqual:@"reenter"]);
        }

        pending = [NSMutableSet setWithArray:want];
        unsigned expectedSyncs = want.count && [manager respondsToSelector:@selector(syncPluginsToSettings)];
        for (int launch = 0; launch < 2; ++launch) {
            wuqin_helloapikitrewrite_registerEntries(manager, bottom);
            CHECK(!pending.count && syncs == expectedSyncs);
        }
        if ([mode isEqual:@"reenter"]) CHECK(reentered);
        if ([mode isEqual:@"refused"]) CHECK(refused);
        if ([mode isEqual:@"gate"] || [mode isEqual:@"host"]) CHECK(refused && threw);
        printf("PASS native/%s (BOOL=%s)\n", argv[1], @encode(BOOL));
    }
    return 0;
}
