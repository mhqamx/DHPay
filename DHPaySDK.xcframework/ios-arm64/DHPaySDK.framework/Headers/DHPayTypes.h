#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, DHPayChannel) {
    DHPayChannelWeChat = 0,
    DHPayChannelAlipay = 1,
};

typedef NS_ENUM(NSInteger, DHPayResultStatus) {
    DHPayResultStatusSuccess = 0,
    DHPayResultStatusFailure = 1,
    DHPayResultStatusCancel  = 2,
    /// 渠道仍在处理、结果未知或客户端等待超时。请先查单，勿直接重付。
    DHPayResultStatusPending = 3,
};

@class DHPayResult;
typedef void (^DHPayCompletion)(DHPayResult * _Nonnull result);
