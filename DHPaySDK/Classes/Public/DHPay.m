#import "DHPay.h"
#import "DHPayChannelHandler.h"
#import "DHWeChatPayHandler.h"
#import "DHAlipayHandler.h"
#import "DHPayCashierViewController.h"

@interface DHPayManager : NSObject
@property (nonatomic, strong) DHWeChatPayHandler *wechatHandler;
@property (nonatomic, strong) DHAlipayHandler *alipayHandler;
@property (nonatomic, strong, nullable) id<DHPayChannelHandler> activeHandler;
@end

@implementation DHPayManager

+ (instancetype)shared {
    static DHPayManager *m;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        m = [[DHPayManager alloc] init];
        m.wechatHandler = [[DHWeChatPayHandler alloc] init];
        m.alipayHandler = [[DHAlipayHandler alloc] init];
    });
    return m;
}

- (id<DHPayChannelHandler>)handlerForChannel:(DHPayChannel)channel {
    return channel == DHPayChannelWeChat ? self.wechatHandler : self.alipayHandler;
}

@end


@interface DHPay ()

+ (void)dh_payWithChannel:(DHPayChannel)channel
               credential:(id)credential
               completion:(DHPayCompletion)completion;

@end

@implementation DHPay

+ (void)registerWeChatAppId:(NSString *)appId universalLink:(NSString *)universalLink {
    [[DHPayManager shared].wechatHandler registerAppId:appId universalLink:universalLink];
}

+ (void)payWithOrder:(DHPayOrder *)order
   fromViewController:(UIViewController *)vc
           completion:(DHPayCompletion)completion {
    DHPayManager *mgr = [DHPayManager shared];
    BOOL wechatInstalled = [mgr.wechatHandler isAvailable];
    BOOL alipayInstalled = [mgr.alipayHandler isAvailable];
    NSArray<NSNumber *> *channels = [order availableChannelsWithWeChatInstalled:wechatInstalled
                                                              alipayInstalled:alipayInstalled];
    NSLog(@"[DHPay] payWithOrder: wechatInstalled=%d alipayInstalled=%d wechatValid=%d alipayValid=%d channels.count=%lu",
          wechatInstalled, alipayInstalled, order.wechatCredential.isValid, order.alipayCredential.isValid,
          (unsigned long)channels.count);
    if (channels.count == 0) {
        completion([DHPayResult resultWithStatus:DHPayResultStatusFailure
                                         channel:DHPayChannelWeChat
                                         message:@"无可用支付渠道（未安装对应 App 或凭据缺失）"
                                         rawCode:nil]);
        return;
    }

    DHPayCashierViewController *cashier = [[DHPayCashierViewController alloc] init];
    cashier.titleText = order.displayTitle;
    cashier.amountText = order.displayAmount;
    cashier.channels = channels;
    cashier.modalPresentationStyle = UIModalPresentationPageSheet;

    __block BOOL paid = NO;
    cashier.onConfirm = ^(DHPayChannel channel) {
        paid = YES;
        id credential = (channel == DHPayChannelWeChat) ? order.wechatCredential : order.alipayCredential;
        [self dh_payWithChannel:channel credential:credential completion:completion];
    };
    cashier.onCancel = ^{
        if (!paid) {
            completion([DHPayResult resultWithStatus:DHPayResultStatusCancel
                                             channel:[channels.firstObject integerValue]
                                             message:@"用户关闭收银台"
                                             rawCode:nil]);
        }
    };
    NSLog(@"[DHPay] 准备弹出收银台 present from vc=%@", vc);
    [vc presentViewController:cashier animated:YES completion:^{
        NSLog(@"[DHPay] 收银台已 present");
    }];
}

+ (void)dh_payWithChannel:(DHPayChannel)channel
               credential:(id)credential
               completion:(DHPayCompletion)completion {
    DHPayManager *mgr = [DHPayManager shared];
    id<DHPayChannelHandler> handler = [mgr handlerForChannel:channel];
    mgr.activeHandler = handler;
    [handler payWithCredential:credential completion:^(DHPayResult *result) {
        mgr.activeHandler = nil;
        if (completion) completion(result);
    }];
}

+ (BOOL)handleOpenURL:(NSURL *)url {
    DHPayManager *mgr = [DHPayManager shared];
    if (mgr.activeHandler && [mgr.activeHandler handleOpenURL:url]) {
        return YES;
    }
    // 无活跃 handler 时，尝试两个 handler（兜底）
    if ([mgr.wechatHandler handleOpenURL:url]) return YES;
    if ([mgr.alipayHandler handleOpenURL:url]) return YES;
    return NO;
}

+ (BOOL)handleUserActivity:(NSUserActivity *)userActivity {
    DHPayManager *mgr = [DHPayManager shared];
    if (mgr.activeHandler && [mgr.activeHandler handleUserActivity:userActivity]) {
        return YES;
    }
    if ([mgr.wechatHandler handleUserActivity:userActivity]) return YES;
    if ([mgr.alipayHandler handleUserActivity:userActivity]) return YES;
    return NO;
}

@end
