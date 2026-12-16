#import <DHPaySDK/DHPaySDK.h>

NS_ASSUME_NONNULL_BEGIN

/// 仅 Demo 使用，无有效商户或签名，不向后台下单。
@interface DHMockOrder : NSObject
+ (DHWeChatCredential *)wechat;
+ (DHAlipayCredential *)alipay;
@end

NS_ASSUME_NONNULL_END
