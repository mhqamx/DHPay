#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, DHPayChannel) {
    DHPayChannelWeChat = 0,
    DHPayChannelAlipay = 1,
};

typedef NS_ENUM(NSInteger, DHPayResultStatus) {
    DHPayResultStatusSuccess = 0,
    DHPayResultStatusFailure = 1,
    DHPayResultStatusCancel  = 2,
};

@class DHPayResult;
typedef void (^DHPayCompletion)(DHPayResult * _Nonnull result);
