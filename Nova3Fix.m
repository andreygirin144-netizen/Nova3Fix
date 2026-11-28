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

static inline void N3RunOnMainSync(dispatch_block_t block) {
    if ([NSThread isMainThread]) {
        block();
    } else {
        dispatch_sync(dispatch_get_main_queue(), block);
    }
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

@end

@implementation UIWindow (Nova3Fix)

- (void)n3_setRootViewController:(UIViewController *)rootViewController {
    N3RunOnMainSync(^{
        [self n3_setRootViewController:rootViewController];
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
        [self n3_presentViewController:viewControllerToPresent animated:flag completion:completion];
    });
}

- (void)n3_dismissViewControllerAnimated:(BOOL)flag completion:(void (^)(void))completion {
    N3RunOnMainSync(^{
        [self n3_dismissViewControllerAnimated:flag completion:completion];
    });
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

        N3SwizzleInstanceMethod([UIWindow class], @selector(setRootViewController:), @selector(n3_setRootViewController:));
        N3SwizzleInstanceMethod([UIWindow class], @selector(makeKeyAndVisible), @selector(n3_makeKeyAndVisible));

        N3SwizzleInstanceMethod([UIViewController class], @selector(presentViewController:animated:completion:), @selector(n3_presentViewController:animated:completion:));
        N3SwizzleInstanceMethod([UIViewController class], @selector(dismissViewControllerAnimated:completion:), @selector(n3_dismissViewControllerAnimated:completion:));

        NSLog(@"[Nova3Fix] Loaded successfully.");
    }
}
