#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "DHPayTypes.h"
#import "DHPayResult.h"
#import "DHPayOrder.h"

NS_ASSUME_NONNULL_BEGIN

@interface DHPay : NSObject

+ (void)registerWeChatAppId:(NSString *)appId universalLink:(NSString *)universalLink
    NS_SWIFT_NAME(registerWeChat(appId:universalLink:));

/// 收银台支付：弹出底部半屏，用户选渠道
+ (void)payWithOrder:(DHPayOrder *)order
   fromViewController:(UIViewController *)vc
           completion:(DHPayCompletion)completion
    NS_SWIFT_NAME(pay(order:from:completion:));

/// 底层透传支付：直接指定渠道，不弹收银台。credential 传对应渠道凭据对象。
+ (void)payWithChannel:(DHPayChannel)channel
            credential:(id)credential
            completion:(DHPayCompletion)completion
    NS_SWIFT_NAME(pay(channel:credential:completion:));

/// 在 AppDelegate openURL / SceneDelegate 中调用
+ (BOOL)handleOpenURL:(NSURL *)url NS_SWIFT_NAME(handleOpenURL(_:));

/// 在 AppDelegate / SceneDelegate 的 Universal Link 回调中调用
+ (BOOL)handleUserActivity:(NSUserActivity *)userActivity NS_SWIFT_NAME(handleUserActivity(_:));

@end

NS_ASSUME_NONNULL_END
