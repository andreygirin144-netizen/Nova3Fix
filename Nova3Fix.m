#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static void N3SwizzleInstanceMethod(Class cls, SEL origSel, SEL swizSel) {
    Method origMethod = class_getInstanceMethod(cls, origSel);
    Method swizMethod = class_getInstanceMethod(cls, swizSel);
    if (origMethod && swizMethod) {
        method_exchangeImplementations(origMethod, swizMethod);
    }
}

static void N3ForceInstanceMethod(Class targetCls, SEL targetSel, Class donorCls, SEL donorSel) {
    if (!targetCls) return;
    Method donorMethod = class_getInstanceMethod(donorCls, donorSel);
    if (!donorMethod) return;
    IMP donorIMP = method_getImplementation(donorMethod);
    if (class_getMethodImplementation(targetCls, targetSel) != donorIMP) {
        class_replaceMethod(targetCls, targetSel, donorIMP, method_getTypeEncoding(donorMethod));
    }
}

static inline void N3RunOnMainSync(dispatch_block_t block) {
    if ([NSThread isMainThread]) {
        block();
    } else {
        dispatch_sync(dispatch_get_main_queue(), block);
    }
}

static UIInterfaceOrientation N3CurrentInterfaceOrientation(UIView *view, UIWindow *fallbackWindow) {
    if (@available(iOS 13.0, *)) {
        UIWindow *window = [view isKindOfClass:[UIWindow class]]
            ? (UIWindow *)view
            : (view.window ?: fallbackWindow);
        UIWindowScene *scene = window.windowScene;
        if (!scene) {
            for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
                if ([s isKindOfClass:[UIWindowScene class]] &&
                    s.activationState == UISceneActivationStateForegroundActive) {
                    scene = (UIWindowScene *)s;
                    break;
                }
            }
        }
        if (scene) {
            return scene.interfaceOrientation;
        }
    }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    return [UIApplication sharedApplication].statusBarOrientation;
#pragma clang diagnostic pop
}

static BOOL N3ShouldFlipTouchForView(UIView *view, UIWindow *touchWindow) {
    if (N3CurrentInterfaceOrientation(view, touchWindow) != UIInterfaceOrientationLandscapeRight) {
        return NO;
    }
    if (!view) {
        return YES;
    }
    if ([NSBundle bundleForClass:[view class]] == [NSBundle mainBundle]) {
        return YES;
    }
    Class eaglLayerClass = NSClassFromString(@"CAEAGLLayer");
    if (eaglLayerClass && [view.layer isKindOfClass:eaglLayerClass]) {
        return YES;
    }
    return NO;
}

static inline CGPoint N3AdjustTouchPoint(CGPoint pt, UIView *view, UIWindow *touchWindow) {
    if (N3ShouldFlipTouchForView(view, touchWindow)) {
        UIView *boundsView = view ?: touchWindow;
        CGRect bounds = boundsView ? boundsView.bounds : [UIScreen mainScreen].bounds;
        pt.x = bounds.size.width - pt.x;
        pt.y = bounds.size.height - pt.y;
    }
    return pt;
}

@interface N3OrientationDonor : NSObject
- (UIInterfaceOrientationMask)application:(UIApplication *)application
    supportedInterfaceOrientationsForWindow:(UIWindow *)window;
@end

@implementation N3OrientationDonor
- (UIInterfaceOrientationMask)application:(UIApplication *)application
    supportedInterfaceOrientationsForWindow:(UIWindow *)window {
    return UIInterfaceOrientationMaskLandscape;
}
@end

@interface UIViewController (Nova3Fix)
- (BOOL)n3_prefersHomeIndicatorAutoHidden;
- (UIRectEdge)n3_preferredScreenEdgesDeferringSystemGestures;
- (UIInterfaceOrientationMask)n3_supportedInterfaceOrientations;
- (BOOL)n3_shouldAutorotate;
@end

static void N3PatchViewControllerClass(Class cls) {
    if (!cls) return;
    N3ForceInstanceMethod(cls, @selector(prefersHomeIndicatorAutoHidden),
                          [UIViewController class], @selector(n3_prefersHomeIndicatorAutoHidden));
    N3ForceInstanceMethod(cls, @selector(preferredScreenEdgesDeferringSystemGestures),
                          [UIViewController class], @selector(n3_preferredScreenEdgesDeferringSystemGestures));
    N3ForceInstanceMethod(cls, @selector(supportedInterfaceOrientations),
                          [UIViewController class], @selector(n3_supportedInterfaceOrientations));
    N3ForceInstanceMethod(cls, @selector(shouldAutorotate),
                          [UIViewController class], @selector(n3_shouldAutorotate));
}

@implementation UIView (Nova3Fix)

- (void)n3_addSubview:(UIView *)view {
    N3RunOnMainSync(^{
        [self n3_addSubview:view];
    });
}

- (void)n3_insertSubview:(UIView *)view atIndex:(NSInteger)index {
    N3RunOnMainSync(^{
        [self n3_insertSubview:view atIndex:index];
    });
}

- (void)n3_insertSubview:(UIView *)view aboveSubview:(UIView *)siblingSubview {
    N3RunOnMainSync(^{
        [self n3_insertSubview:view aboveSubview:siblingSubview];
    });
}

- (void)n3_insertSubview:(UIView *)view belowSubview:(UIView *)siblingSubview {
    N3RunOnMainSync(^{
        [self n3_insertSubview:view belowSubview:siblingSubview];
    });
}

- (void)n3_removeFromSuperview {
    N3RunOnMainSync(^{
        [self n3_removeFromSuperview];
    });
}

- (void)n3_bringSubviewToFront:(UIView *)view {
    N3RunOnMainSync(^{
        [self n3_bringSubviewToFront:view];
    });
}

- (void)n3_sendSubviewToBack:(UIView *)view {
    N3RunOnMainSync(^{
        [self n3_sendSubviewToBack:view];
    });
}

@end

@implementation UIWindow (Nova3Fix)

- (void)n3_setRootViewController:(UIViewController *)rootViewController {
    N3RunOnMainSync(^{
        if (rootViewController) {
            N3PatchViewControllerClass([rootViewController class]);
        }
        [self n3_setRootViewController:rootViewController];
        if (rootViewController) {
            if (@available(iOS 11.0, *)) {
                [rootViewController setNeedsUpdateOfHomeIndicatorAutoHidden];
                [rootViewController setNeedsUpdateOfScreenEdgesDeferringSystemGestures];
            }
            if (@available(iOS 16.0, *)) {
                [rootViewController setNeedsUpdateOfSupportedInterfaceOrientations];
            }
        }
    });
}

- (void)n3_makeKeyAndVisible {
    N3RunOnMainSync(^{
        [self n3_makeKeyAndVisible];
    });
}

@end

@implementation UIViewController (Nova3Fix)

- (void)n3_presentViewController:(UIViewController *)viewControllerToPresent
                        animated:(BOOL)flag
                      completion:(void (^)(void))completion {
    N3RunOnMainSync(^{
        if (viewControllerToPresent &&
            [NSBundle bundleForClass:[viewControllerToPresent class]] == [NSBundle mainBundle]) {
            N3PatchViewControllerClass([viewControllerToPresent class]);
        }
        [self n3_presentViewController:viewControllerToPresent animated:flag completion:completion];
    });
}

- (void)n3_dismissViewControllerAnimated:(BOOL)flag completion:(void (^)(void))completion {
    N3RunOnMainSync(^{
        [self n3_dismissViewControllerAnimated:flag completion:completion];
    });
}

- (BOOL)n3_prefersHomeIndicatorAutoHidden {
    return NO;
}

- (UIRectEdge)n3_preferredScreenEdgesDeferringSystemGestures {
    return UIRectEdgeAll;
}

- (UIInterfaceOrientationMask)n3_supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskLandscape;
}

- (BOOL)n3_shouldAutorotate {
    return YES;
}

@end

@implementation UIApplication (Nova3Fix)

- (void)n3_setDelegate:(id<UIApplicationDelegate>)delegate {
    if (delegate) {
        N3ForceInstanceMethod([delegate class],
                              @selector(application:supportedInterfaceOrientationsForWindow:),
                              [N3OrientationDonor class],
                              @selector(application:supportedInterfaceOrientationsForWindow:));
    }
    [self n3_setDelegate:delegate];
}

- (UIInterfaceOrientationMask)n3_supportedInterfaceOrientationsForWindow:(UIWindow *)window {
    return UIInterfaceOrientationMaskLandscape;
}

@end

@implementation UITouch (Nova3Fix)

- (CGPoint)n3_locationInView:(UIView *)view {
    CGPoint pt = [self n3_locationInView:view];
    return N3AdjustTouchPoint(pt, view, self.window);
}

- (CGPoint)n3_previousLocationInView:(UIView *)view {
    CGPoint pt = [self n3_previousLocationInView:view];
    return N3AdjustTouchPoint(pt, view, self.window);
}

@end

__attribute__((constructor))
static void Nova3FixInit(void) {
    @autoreleasepool {
        N3SwizzleInstanceMethod([UIView class], @selector(addSubview:), @selector(n3_addSubview:));
        N3SwizzleInstanceMethod([UIView class], @selector(insertSubview:atIndex:), @selector(n3_insertSubview:atIndex:));
        N3SwizzleInstanceMethod([UIView class], @selector(insertSubview:aboveSubview:), @selector(n3_insertSubview:aboveSubview:));
        N3SwizzleInstanceMethod([UIView class], @selector(insertSubview:belowSubview:), @selector(n3_insertSubview:belowSubview:));
        N3SwizzleInstanceMethod([UIView class], @selector(removeFromSuperview), @selector(n3_removeFromSuperview));
        N3SwizzleInstanceMethod([UIView class], @selector(bringSubviewToFront:), @selector(n3_bringSubviewToFront:));
        N3SwizzleInstanceMethod([UIView class], @selector(sendSubviewToBack:), @selector(n3_sendSubviewToBack:));

        N3SwizzleInstanceMethod([UIWindow class], @selector(setRootViewController:), @selector(n3_setRootViewController:));
        N3SwizzleInstanceMethod([UIWindow class], @selector(makeKeyAndVisible), @selector(n3_makeKeyAndVisible));

        N3SwizzleInstanceMethod([UIViewController class], @selector(presentViewController:animated:completion:), @selector(n3_presentViewController:animated:completion:));
        N3SwizzleInstanceMethod([UIViewController class], @selector(dismissViewControllerAnimated:completion:), @selector(n3_dismissViewControllerAnimated:completion:));

        N3SwizzleInstanceMethod([UIApplication class], @selector(setDelegate:), @selector(n3_setDelegate:));
        N3SwizzleInstanceMethod([UIApplication class], @selector(supportedInterfaceOrientationsForWindow:), @selector(n3_supportedInterfaceOrientationsForWindow:));

        N3SwizzleInstanceMethod([UITouch class], @selector(locationInView:), @selector(n3_locationInView:));
        N3SwizzleInstanceMethod([UITouch class], @selector(previousLocationInView:), @selector(n3_previousLocationInView:));

        NSLog(@"[Nova3Fix] Loaded with edge protection & touch orientation fix.");
    }
}
