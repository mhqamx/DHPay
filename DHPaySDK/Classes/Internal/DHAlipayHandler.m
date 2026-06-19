#import "DHAlipayHandler.h"
#import "DHAlipayCredential.h"
#import "DHPayResult.h"
#import <UIKit/UIKit.h>
#import <AlipaySDK/AlipaySDK.h>

@interface DHAlipayHandler ()
@property (nonatomic, copy, nullable) DHPayCompletion pendingCompletion;
@end

@implementation DHAlipayHandler

- (DHPayChannel)channel { return DHPayChannelAlipay; }

- (BOOL)isAvailable {
    // 支付宝支持 H5 兜底，这里以是否安装支付宝 App 作为收银台可用判断
    NSURL *url = [NSURL URLWithString:@"alipay://"];
    return [[UIApplication sharedApplication] canOpenURL:url];
}

- (NSString *)callbackScheme {
    NSArray *types = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleURLTypes"];
    for (NSDictionary *type in types) {
        NSArray<NSString *> *schemes = type[@"CFBundleURLSchemes"];
        for (NSString *scheme in schemes) {
            if ([scheme hasPrefix:@"ap"] || [scheme containsString:@"alipay"]) {
                return scheme;
            }
        }
    }
    // 兜底取第一个 scheme
    NSArray<NSString *> *first = [types.firstObject objectForKey:@"CFBundleURLSchemes"];
    return first.firstObject ?: @"";
}

- (void)payWithCredential:(id)credential completion:(DHPayCompletion)completion {
    if (![credential isKindOfClass:[DHAlipayCredential class]] ||
        ![(DHAlipayCredential *)credential isValid]) {
        completion([DHPayResult resultWithStatus:DHPayResultStatusFailure
                                         channel:DHPayChannelAlipay
                                         message:@"支付宝支付参数无效"
                                         rawCode:nil]);
        return;
    }
    DHAlipayCredential *c = credential;
    self.pendingCompletion = completion;

    __weak typeof(self) weakSelf = self;
    [[AlipaySDK defaultService] payOrder:c.orderString
                             fromScheme:[self callbackScheme]
                               callback:^(NSDictionary *resultDic) {
        // App 内同步结果回调
        [weakSelf finishWithResultDic:resultDic];
    }];
}

- (BOOL)handleOpenURL:(NSURL *)url {
    if (self.pendingCompletion == nil) return NO;
    __weak typeof(self) weakSelf = self;
    [[AlipaySDK defaultService] processOrderWithPaymentResult:url
                                              standbyCallback:^(NSDictionary *resultDic) {
        [weakSelf finishWithResultDic:resultDic];
    }];
    return YES;
}

- (BOOL)handleUserActivity:(NSUserActivity *)userActivity {
    if (self.pendingCompletion == nil) return NO;
    __weak typeof(self) weakSelf = self;
    [[AlipaySDK defaultService] handleOpenUniversalLink:userActivity
                                        standbyCallback:^(NSDictionary *resultDic) {
        [weakSelf finishWithResultDic:resultDic];
    }];
    return YES;
}

- (void)finishWithResultDic:(NSDictionary *)resultDic {
    DHPayCompletion completion = self.pendingCompletion;
    self.pendingCompletion = nil;
    if (!completion) return;
    NSString *status = [resultDic[@"resultStatus"] description];
    completion([DHPayResult resultFromAlipayResultStatus:status]);
}

@end
