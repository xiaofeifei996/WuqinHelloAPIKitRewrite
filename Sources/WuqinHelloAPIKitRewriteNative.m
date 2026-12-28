#import "WuqinHelloAPIKitRewriteConfig.h"
#import <objc/runtime.h>

// These are Hello's native, configurable image slots, not the API toolbar.
// SHELLX owns the image handoff. No proxy, protocol injection or image copy.
static Class wuqin_helloapikitrewrite_slotClass(void) {
    for (NSString *name in @[@"TBPJTG", @"NYIBQT"]) {
        Class cls = NSClassFromString(name);
        if (wuqin_helloapikitrewrite_instanceABI(cls, @selector(processImage:), "v@") &&
            wuqin_helloapikitrewrite_instanceABI(cls, @selector(setMySnapperAction_:), "vi") &&
            wuqin_helloapikitrewrite_instanceABI(cls, @selector(mySnapperAction_), "i") &&
            wuqin_helloapikitrewrite_instanceABI(cls, @selector(pluginIdentifier), "@")) return cls;
    }
    return Nil;
}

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
        }
    }
    return ids;
}

static id wuqin_helloapikitrewrite_makeSlot(Class cls, int slot, NSString *key) {
    id<WuqinHelloAPIKitRewriteNativeSlot> item = [[cls alloc] init];
    if (![item isKindOfClass:cls]) return nil;
    [item setMySnapperAction_:slot];
    if ([item mySnapperAction_] != slot || ![key isEqual:[item pluginIdentifier]]) return nil;
    if ([item respondsToSelector:@selector(shouldRegister)] ||
        class_getInstanceMethod(object_getClass(item), @selector(shouldRegister))) {
        if (!wuqin_helloapikitrewrite_matches(item, @selector(shouldRegister), @encode(BOOL)) ||
            ![item shouldRegister]) return nil;
    }
    return item;
}

// Each accepted object stays alive for SHELLX. Never replace an ID we don't own.
// Return YES only when every requested bottom entry is visible in manager.plugins.
BOOL wuqin_helloapikitrewrite_registerEntries(id<WuqinHelloAPIKitRewriteShellManager> manager,
                                              NSArray *bottom) {
    static BOOL busy;
    static NSMutableDictionary<NSString *, id> *registered;
    if (!NSThread.isMainThread || busy) return NO;
    busy = YES;
    @try {
        if (!wuqin_helloapikitrewrite_matches(manager, @selector(plugins), "@") ||
            !wuqin_helloapikitrewrite_matches(manager, @selector(registerPlugin:), "v@")) return NO;
        if (!registered) registered = [NSMutableDictionary dictionary];
        // Choose by structural ABI once. Never switch class on a refusal.
        Class native = wuqin_helloapikitrewrite_slotClass();
        BOOL added = NO;
        NSUInteger total = bottom.count + (native ? 4u : 0u);
        for (NSUInteger i = 0; i < total; ++i) {
            @try {
                int slot = i < bottom.count ? 0 : (int)(i - bottom.count) + 1;
                id<WuqinHelloAPIKitRewriteIdentity> item = slot ? nil : bottom[i];
                NSString *key = slot ? [NSString stringWithFormat:@"cn.zqbb.snapper3.plugin.ai.action.%d", slot]
                                     : [item pluginIdentifier];
                if (!key.length || registered[key]) continue;
                NSSet *ids = wuqin_helloapikitrewrite_ids([manager plugins]);
                if (!ids) return NO;
                if ([ids containsObject:key]) continue;
                if ([key isEqual:WuqinHelloAPIKitRewriteOpenID] &&
                    [ids containsObject:@"com.axs.shellxhellolauncher.open"]) continue;
                if (slot) item = wuqin_helloapikitrewrite_makeSlot(native, slot, key);
                if (!item) continue;
                [manager registerPlugin:item];
                if ([wuqin_helloapikitrewrite_ids([manager plugins]) containsObject:key]) {
                    registered[key] = item;
                    added = YES;
                }
            } @catch (NSException *error) {
                NSLog(@"[WuqinHelloAPIKitRewrite] Skipping one SHELLX item (%@)", error.name);
            }
        }
        if (added && wuqin_helloapikitrewrite_matches(manager, @selector(syncPluginsToSettings), "v"))
            [manager syncPluginsToSettings];
        NSSet<NSString *> *finalIDs = wuqin_helloapikitrewrite_ids([manager plugins]);
        if (!finalIDs) return NO;
        for (id<WuqinHelloAPIKitRewriteIdentity> item in bottom) {
            NSString *key = [item pluginIdentifier];
            if (![finalIDs containsObject:key]) return NO;
        }
        return YES;
    } @catch (NSException *error) {
        NSLog(@"[WuqinHelloAPIKitRewrite] SHELLX metadata unavailable (%@)", error.name);
        return NO;
    } @finally {
        busy = NO;
    }
}
