#import <Foundation/Foundation.h>
#import "DHPayTypes.h"
#import "DHWeChatCredential.h"
#import "DHAlipayCredential.h"

NS_ASSUME_NONNULL_BEGIN

@interface DHPayOrder : NSObject

@property (nonatomic, copy, nullable) NSString *displayTitle;
@property (nonatomic, copy, nullable) NSString *displayAmount;
@property (nonatomic, strong, nullable) DHWeChatCredential *wechatCredential;
@property (nonatomic, strong, nullable) DHAlipayCredential *alipayCredential;

/// 返回应在收银台显示的渠道（有有效凭据且对应 App 已安装），顺序：微信、支付宝。
/// 元素为装箱的 DHPayChannel。
- (NSArray<NSNumber *> *)availableChannelsWithWeChatInstalled:(BOOL)wechatInstalled
                                             alipayInstalled:(BOOL)alipayInstalled;

@end

NS_ASSUME_NONNULL_END
