#import "DHPayResult.h"

@interface DHPayResult ()
@property (nonatomic, assign) DHPayResultStatus status;
@property (nonatomic, assign) DHPayChannel channel;
@property (nonatomic, copy, nullable) NSString *message;
@property (nonatomic, copy, nullable) NSString *rawCode;
@end

@implementation DHPayResult

+ (instancetype)resultWithStatus:(DHPayResultStatus)status
                         channel:(DHPayChannel)channel
                         message:(NSString *)message
                         rawCode:(NSString *)rawCode {
    DHPayResult *r = [[self alloc] init];
    r.status = status;
    r.channel = channel;
    r.message = message;
    r.rawCode = rawCode;
    return r;
}

+ (instancetype)resultFromWeChatErrCode:(int)errCode {
    NSString *raw = [@(errCode) stringValue];
    switch (errCode) {
        case 0:  return [self resultWithStatus:DHPayResultStatusSuccess channel:DHPayChannelWeChat message:nil rawCode:raw];
        case -2: return [self resultWithStatus:DHPayResultStatusCancel  channel:DHPayChannelWeChat message:@"用户取消支付" rawCode:raw];
        default: return [self resultWithStatus:DHPayResultStatusFailure channel:DHPayChannelWeChat message:@"微信支付失败" rawCode:raw];
    }
}

+ (instancetype)resultFromAlipayResultStatus:(NSString *)resultStatus {
    NSString *raw = resultStatus ?: @"";
    if ([resultStatus isEqualToString:@"9000"]) {
        return [self resultWithStatus:DHPayResultStatusSuccess channel:DHPayChannelAlipay message:nil rawCode:raw];
    }
    if ([resultStatus isEqualToString:@"6001"]) {
        return [self resultWithStatus:DHPayResultStatusCancel channel:DHPayChannelAlipay message:@"用户取消支付" rawCode:raw];
    }
    return [self resultWithStatus:DHPayResultStatusFailure channel:DHPayChannelAlipay message:@"支付宝支付失败" rawCode:raw];
}

@end
