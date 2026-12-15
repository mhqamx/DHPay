#import "DHAppDelegate.h"
#import <DHPaySDK/DHPaySDK.h>

@implementation DHAppDelegate

+ (NSString *)schemeForChannel:(NSString *)name {
    // Demo 从已命名的 URL Type 读取，避免在代码和 plist 维护两份配置。
    for (NSDictionary *type in [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleURLTypes"]) {
        if ([type[@"CFBundleURLName"] isEqualToString:name]) {
            return [type[@"CFBundleURLSchemes"] firstObject] ?: @"";
        }
    }
    return @"";
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    NSString *link = [NSBundle.mainBundle objectForInfoDictionaryKey:@"DHWeChatUniversalLink"];
    // 离线环境保留空链接，不使用占位信息注册第三方 SDK。
    if (link.length) {
        [DHPay registerWeChatAppId:[DHAppDelegate schemeForChannel:@"wechat"] universalLink:link];
    }
    return YES;
}

@end

@interface DHSceneDelegate : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation DHSceneDelegate

- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)contexts {
    for (UIOpenURLContext *context in contexts) {
        if ([DHPay handleOpenURL:context.URL]) return;
    }
}

- (void)scene:(UIScene *)scene continueUserActivity:(NSUserActivity *)userActivity {
    [DHPay handleUserActivity:userActivity];
}

@end
