#pragma once
#import <Foundation/Foundation.h>
#if __has_include(<UIKit/UIKit.h>)
#import <UIKit/UIKit.h>
#else
// Foundation-only macOS fixtures never instantiate either UIKit class.
@class UIViewController, UIImage;
#endif

// Only the class objects are looked up by name; no third-party link dependency.
@protocol WuqinHelloAPIKitRewriteSingleton <NSObject>
+ (id)sharedInstance;
@end

@protocol WuqinHelloAPIKitRewriteShellManager <NSObject>
- (id)plugins;
- (void)registerPlugin:(id)plugin;
@optional
- (void)syncPluginsToSettings;
@end

@protocol WuqinHelloAPIKitRewriteIdentity <NSObject>
- (NSString *)pluginIdentifier;
@end

// SHELLX hands images directly to the installed Hello object for each slot.
@protocol WuqinHelloAPIKitRewriteNativeSlot <WuqinHelloAPIKitRewriteIdentity>
- (void)setMySnapperAction_:(int)slot;
- (int)mySnapperAction_;
- (void)processImage:(UIImage *)image;
@optional
- (BOOL)shouldRegister;
@end

// Signatures from HelloKbAI-API at 0cc74dadd9fb721a703dd606befd4ff3bb8c079f.
// The NS_OPTIONS declared by the host has NSUInteger storage.
@protocol WuqinHelloAPIKitRewriteToolbar <NSObject>
+ (BOOL)registerButtonWithIdentifier:(NSString *)identifier
                               title:(NSString *)title
                               image:(UIImage *)image
                           locations:(NSUInteger)locations
                             handler:(void (^)(UIImage *image, NSUInteger location))handler;
@end

@protocol WuqinHelloAPIKitRewriteKeyboard <NSObject>
- (void)sendImageToAI:(UIImage *)image prompt:(NSString *)prompt;
- (void)sendTextToAI:(NSString *)text prompt:(NSString *)prompt;
- (void)showTokenSelectionPopup:(NSString *)text;
- (void)performCopyTokenActionWithText:(NSString *)text actionIndex:(NSInteger)index;
@end
