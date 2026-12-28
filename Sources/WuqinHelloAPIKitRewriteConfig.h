#pragma once
#import "WuqinHelloAPIKitRewritePrivate.h"
#import "WuqinHelloAPIKitRewriteRules.h"
#import "WuqinHelloAPIKitRewritePaths.h"

typedef struct {
    __unsafe_unretained NSString *identifier;
    __unsafe_unretained NSString *title;
    __unsafe_unretained NSString *symbol;
    __unsafe_unretained NSString *prompt;
} WuqinHelloAPIKitRewriteAction;

FOUNDATION_EXPORT const WuqinHelloAPIKitRewriteAction
    WuqinHelloAPIKitRewriteActions[WuqinHelloAPIKitRewriteImageCount];
FOUNDATION_EXPORT BOOL wuqin_helloapikitrewrite_matches(id target, SEL selector, const char *signature);
FOUNDATION_EXPORT BOOL wuqin_helloapikitrewrite_instanceABI(Class cls, SEL selector, const char *signature);
FOUNDATION_EXPORT void wuqin_helloapikitrewrite_registerEntries(id<WuqinHelloAPIKitRewriteShellManager> manager,
                                                               NSArray *bottom);
FOUNDATION_EXPORT void wuqin_helloapikitrewrite_installCommands(void);
FOUNDATION_EXPORT void wuqin_helloapikitrewrite_installURL(void);
FOUNDATION_EXPORT void wuqin_helloapikitrewrite_requestScreenshot(void);
FOUNDATION_EXPORT void wuqin_helloapikitrewrite_openCJT(void);
FOUNDATION_EXPORT id wuqin_helloapikitrewrite_instance(NSString *name);
FOUNDATION_EXPORT BOOL wuqin_helloapikitrewrite_supports(SEL selector);
FOUNDATION_EXPORT BOOL wuqin_helloapikitrewrite_canSendImage(void);
FOUNDATION_EXPORT id<WuqinHelloAPIKitRewriteKeyboard> wuqin_helloapikitrewrite_keyboard(SEL selector);
FOUNDATION_EXPORT UIViewController *wuqin_helloapikitrewrite_presenter(void);
FOUNDATION_EXPORT void wuqin_helloapikitrewrite_notice(NSString *message);
FOUNDATION_EXPORT void wuqin_helloapikitrewrite_text(void);
FOUNDATION_EXPORT void wuqin_helloapikitrewrite_toolbar(void);
FOUNDATION_EXPORT BOOL wuqin_helloapikitrewrite_shell(void);
