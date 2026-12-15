#import <Foundation/Foundation.h>
#import <DHPaySDK/DHPayResult.h>
#import <DHPaySDK/DHWeChatCredential.h>
#import <DHPaySDK/DHAlipayCredential.h>

NS_ASSUME_NONNULL_BEGIN

/// 只调起指定渠道。支付结果在主线程返回，交易状态以服务端查单为准。
@interface DHPay : NSObject

/// 在主线程启动时注册。返回 NO 时请检查 AppID、URL Types 和 Universal Link。
+ (BOOL)registerWeChatAppId:(NSString *)appId universalLink:(NSString *)universalLink
    NS_SWIFT_NAME(registerWeChat(appId:universalLink:));

+ (void)payWithWeChat:(DHWeChatCredential *)credential
           completion:(DHPayCompletion)completion
    NS_SWIFT_NAME(pay(weChat:completion:));

/// scheme 为宿主在 URL Types 中声明的支付宝回跳标识，不含 ://。
+ (void)payWithAlipay:(DHAlipayCredential *)credential
       callbackScheme:(NSString *)scheme
           completion:(DHPayCompletion)completion
    NS_SWIFT_NAME(pay(alipay:callbackScheme:completion:));

/// 从 AppDelegate 或 SceneDelegate 的主线程回调转发。返回 NO 时继续处理其他业务。
+ (BOOL)handleOpenURL:(NSURL *)url NS_SWIFT_NAME(handleOpenURL(_:));
+ (BOOL)handleUserActivity:(NSUserActivity *)userActivity NS_SWIFT_NAME(handleUserActivity(_:));

/// 主线程主动结束本地等待，当前请求以 Pending / WAIT_ENDED 回调。不会撤销渠道订单。
/// 无等待中的请求时返回 NO。真实订单应查单确认后再发起下一笔。
+ (BOOL)stopWaitingForCallback;

@end

NS_ASSUME_NONNULL_END
