#import "WuqinHelloAPIKitRewriteConfig.h"
#import "WuqinHelloAPIKitRewritePreferences.h"

const WuqinHelloAPIKitRewriteAction WuqinHelloAPIKitRewriteActions[WuqinHelloAPIKitRewriteImageCount] = {
    [WuqinHelloAPIKitRewriteCopySize] = {
        WuqinHelloAPIKitRewriteSizeID, @"复制像素尺寸", @"ruler", nil
    },
    [WuqinHelloAPIKitRewriteDescribe] = {
        WuqinHelloAPIKitRewriteDescribeID, @"AI 看图", @"sparkles", nil
    },
    [WuqinHelloAPIKitRewriteOCR] = {
        WuqinHelloAPIKitRewriteOCRID, @"AI 图片取字", @"text.viewfinder", WuqinHelloAPIKitRewriteOCRPrompt
    },
    [WuqinHelloAPIKitRewriteTranslate] = {
        WuqinHelloAPIKitRewriteTranslateID, @"AI 图片翻译", @"globe", WuqinHelloAPIKitRewriteImagePrompt
    }
};
