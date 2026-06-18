#import "DHPayOrder.h"

@implementation DHPayOrder

- (NSArray<NSNumber *> *)availableChannelsWithWeChatInstalled:(BOOL)wechatInstalled
                                             alipayInstalled:(BOOL)alipayInstalled {
    NSMutableArray<NSNumber *> *result = [NSMutableArray array];
    if (wechatInstalled && self.wechatCredential.isValid) {
        [result addObject:@(DHPayChannelWeChat)];
    }
    if (alipayInstalled && self.alipayCredential.isValid) {
        [result addObject:@(DHPayChannelAlipay)];
    }
    return [result copy];
}

@end
