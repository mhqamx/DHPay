#import <Foundation/Foundation.h>
#import <DHPaySDK/DHPayTypes.h>

NS_ASSUME_NONNULL_BEGIN

NS_SWIFT_SENDABLE
@interface DHPayResult : NSObject

@property (nonatomic, assign, readonly) DHPayResultStatus status;
@property (nonatomic, assign, readonly) DHPayChannel channel;
@property (nonatomic, copy, readonly, nullable) NSString *message;
@property (nonatomic, copy, readonly, nullable) NSString *rawCode;

+ (instancetype)resultWithStatus:(DHPayResultStatus)status
                         channel:(DHPayChannel)channel
                         message:(nullable NSString *)message
                         rawCode:(nullable NSString *)rawCode;

+ (instancetype)resultFromWeChatErrCode:(int)errCode NS_SWIFT_NAME(fromWeChat(errCode:));
+ (instancetype)resultFromAlipayResultStatus:(nullable NSString *)resultStatus NS_SWIFT_NAME(fromAlipay(resultStatus:));

@end

NS_ASSUME_NONNULL_END
