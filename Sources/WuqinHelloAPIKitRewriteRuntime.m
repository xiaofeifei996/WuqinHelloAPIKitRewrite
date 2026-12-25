#import "WuqinHelloAPIKitRewriteConfig.h"
#import <objc/runtime.h>

static BOOL wuqin_helloapikitrewrite_matchMethod(Method method, const char *signature) {
    if (!method) return NO;
    unsigned total = method_getNumberOfArguments(method);
    if (total < 2 || total > 7) return NO;
    char result[16] = {0}, storage[5][16] = {{0}};
    const char *arguments[5] = {0};
    method_getReturnType(method, result, sizeof(result) - 1);
    for (unsigned i = 0; i < total - 2; ++i) {
        method_getArgumentType(method, i + 2, storage[i], sizeof(storage[i]) - 1);
        arguments[i] = storage[i];
    }
    return wuqin_helloapikitrewrite_types(signature, total - 2, result, arguments);
}

BOOL wuqin_helloapikitrewrite_instanceABI(Class cls, SEL selector, const char *signature) {
    if (!cls || !selector) return NO;
    Method method = class_getInstanceMethod(cls, selector);
    if (!wuqin_helloapikitrewrite_matchMethod(method, signature)) return NO;
    char receiver[4] = {0}, command[4] = {0};
    method_getArgumentType(method, 0, receiver, sizeof(receiver) - 1);
    method_getArgumentType(method, 1, command, sizeof(command) - 1);
    return !strcmp(receiver, "@") && !strcmp(command, ":");
}

BOOL wuqin_helloapikitrewrite_matches(id target, SEL selector, const char *signature) {
    if (!target || !selector) return NO;
    // For a class receiver, object_getClass returns the metaclass.
    Method m = class_getInstanceMethod(object_getClass(target), selector);
    return wuqin_helloapikitrewrite_matchMethod(m, signature) && [target respondsToSelector:selector];
}

id wuqin_helloapikitrewrite_instance(NSString *name) {
    if (!NSThread.isMainThread) return nil;
    Class<WuqinHelloAPIKitRewriteSingleton> cls = (Class<WuqinHelloAPIKitRewriteSingleton>)NSClassFromString(name);
    if (!wuqin_helloapikitrewrite_matches(cls, @selector(sharedInstance), "@")) return nil;
    return [cls sharedInstance];
}

static const char *wuqin_helloapikitrewrite_signature(SEL selector) {
    if (selector == @selector(sendImageToAI:prompt:) || selector == @selector(sendTextToAI:prompt:)) return "v@@";
    if (selector == @selector(showTokenSelectionPopup:)) return "v@";
    if (selector == @selector(performCopyTokenActionWithText:actionIndex:)) return "v@q";
    return NULL;
}

// Probe class metadata, not a live keyboard: never create one just to register a button.
BOOL wuqin_helloapikitrewrite_supports(SEL selector) {
    Class cls = NSClassFromString(@"UIKeyboardImpl");
    const char *signature = wuqin_helloapikitrewrite_signature(selector);
    return signature && cls && wuqin_helloapikitrewrite_matches(cls, @selector(sharedInstance), "@") &&
        wuqin_helloapikitrewrite_matchMethod(class_getInstanceMethod(cls, selector), signature);
}

BOOL wuqin_helloapikitrewrite_canSendImage(void) {
    return wuqin_helloapikitrewrite_supports(@selector(sendImageToAI:prompt:));
}

id<WuqinHelloAPIKitRewriteKeyboard> wuqin_helloapikitrewrite_keyboard(SEL selector) {
    @try {
        if (!NSThread.isMainThread || !wuqin_helloapikitrewrite_supports(selector)) return nil;
        id kb = wuqin_helloapikitrewrite_instance(@"UIKeyboardImpl");
        if (wuqin_helloapikitrewrite_matches(kb, selector, wuqin_helloapikitrewrite_signature(selector))) return kb;
    } @catch (NSException *error) {
        NSLog(@"[WuqinHelloAPIKitRewrite] Keyboard unavailable (%@)", error.name);
    }
    return nil;
}
