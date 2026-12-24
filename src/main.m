//
//  main.m
//  VoiceClicker v1.6.3 (iOS 27 UIScene Lifecycle + Liquid Glass + Dynamic Island)
//

#import <UIKit/UIKit.h>
#import "VCMainViewController.h"

@interface VCSceneDelegate : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) VCMainViewController *mainVC;
@end

@implementation VCSceneDelegate

- (void)scene:(UIScene *)scene
willConnectToSession:(UISceneSession *)session
      options:(UISceneConnectionOptions *)connectionOptions {
    if (![scene isKindOfClass:[UIWindowScene class]]) {
        return;
    }
    UIWindowScene *windowScene = (UIWindowScene *)scene;
    self.window = [[UIWindow alloc] initWithWindowScene:windowScene];
    self.mainVC = [[VCMainViewController alloc] init];
    self.window.rootViewController = self.mainVC;
    [self.window makeKeyAndVisible];

    for (UIOpenURLContext *ctx in connectionOptions.URLContexts) {
        NSURL *url = ctx.URL;
        if (url && [[url.scheme lowercaseString] isEqualToString:@"voiceclicker"]) {
            [self.mainVC handleDeepLinkURL:url];
        }
    }
}

- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)URLContexts {
    for (UIOpenURLContext *ctx in URLContexts) {
        NSURL *url = ctx.URL;
        if (url && [[url.scheme lowercaseString] isEqualToString:@"voiceclicker"]) {
            [self.mainVC handleDeepLinkURL:url];
        }
    }
}

@end

@interface VCAppDelegate : UIResponder <UIApplicationDelegate>
@end

@implementation VCAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    return YES;
}

- (UISceneConfiguration *)application:(UIApplication *)application
configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession
                              options:(UISceneConnectionOptions *)options {
    UISceneConfiguration *cfg = [[UISceneConfiguration alloc] initWithName:@"Default Configuration"
                                                              sessionRole:connectingSceneSession.role];
    cfg.delegateClass = [VCSceneDelegate class];
    return cfg;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([VCAppDelegate class]));
    }
}
