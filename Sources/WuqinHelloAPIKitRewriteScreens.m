#import "WuqinHelloAPIKitRewriteConfig.h"

static void wuqin_helloapikitrewrite_confirm(UIImage *image, unsigned index, NSString *size) {
    UIViewController *presenter = wuqin_helloapikitrewrite_presenter();
    if (!presenter) return; // No trusted visible host: no consent, no request.
    NSString *message = [NSString stringWithFormat:@"%@\n将把这张图片发送给 Hello 中配置的 AI 服务。", size];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:WuqinHelloAPIKitRewriteActions[index].title
        message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"发送图片" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        (void)action;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!UIApplication.sharedApplication.isProtectedDataAvailable) return;
            id<WuqinHelloAPIKitRewriteKeyboard> kb = wuqin_helloapikitrewrite_keyboard(@selector(sendImageToAI:prompt:));
            if (!kb) {
                wuqin_helloapikitrewrite_notice(@"当前进程未提供 Hello 图片接口，未发送图片。");
                return;
            }
            @try {
                [kb sendImageToAI:image prompt:WuqinHelloAPIKitRewriteActions[index].prompt];
            } @catch (NSException *error) {
                NSLog(@"[WuqinHelloAPIKitRewrite] Image call stopped (%@)", error.name);
            }
        });
    }]];
    [presenter presentViewController:alert animated:YES completion:nil];
}

static void wuqin_helloapikitrewrite_received(unsigned index, UIImage *image, NSUInteger location) {
    if (!NSThread.isMainThread || !UIApplication.sharedApplication.isProtectedDataAvailable ||
        ![image isKindOfClass:UIImage.class]) return;
    double w = image.size.width * image.scale, h = image.size.height * image.scale;
    BOOL ready = index != WuqinHelloAPIKitRewriteCopySize && wuqin_helloapikitrewrite_canSendImage();
    if (!wuqin_helloapikitrewrite_validImage(index, location, w, h, ready)) return;
    NSString *source = location == WuqinHelloAPIKitRewriteSelection ? @"选区" : @"全屏";
    NSString *size = [NSString stringWithFormat:@"%@ %.0f × %.0f px", source, w, h];
    if (index == WuqinHelloAPIKitRewriteCopySize) {
        UIPasteboard.generalPasteboard.string = size;
        return;
    }
    wuqin_helloapikitrewrite_confirm(image, index, size);
}

void wuqin_helloapikitrewrite_toolbar(void) {
    static unsigned registered;
    if (!NSThread.isMainThread) return;
    // Once all four were accepted, skip both runtime lookups on every tap.
    if (!wuqin_helloapikitrewrite_needed(registered, true)) return;
    @try {
        Class<WuqinHelloAPIKitRewriteToolbar> api = (Class<WuqinHelloAPIKitRewriteToolbar>)
            NSClassFromString(@"HelloKbAIScreenshotButtons");
        if (!wuqin_helloapikitrewrite_matches(api,
                @selector(registerButtonWithIdentifier:title:image:locations:handler:), "B@@@Q?")) return;
        unsigned missing = wuqin_helloapikitrewrite_needed(registered, wuqin_helloapikitrewrite_canSendImage());
        for (unsigned index = 0; index < WuqinHelloAPIKitRewriteImageCount; ++index) {
            if (!(missing & (1u << index))) continue;
            WuqinHelloAPIKitRewriteAction spec = WuqinHelloAPIKitRewriteActions[index];
            UIImage *icon = [UIImage systemImageNamed:spec.symbol] ?: [UIImage systemImageNamed:@"info.circle"];
            if (!icon) continue;
            BOOL accepted = [api registerButtonWithIdentifier:spec.identifier title:spec.title image:icon
                locations:WuqinHelloAPIKitRewriteBoth handler:^(UIImage *image, NSUInteger location) {
                    wuqin_helloapikitrewrite_received(index, image, location);
                }];
            if (accepted) registered |= 1u << index;
        }
    } @catch (NSException *error) {
        NSLog(@"[WuqinHelloAPIKitRewrite] Toolbar registration stopped (%@)", error.name);
    }
}
