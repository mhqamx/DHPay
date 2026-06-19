#import "DHWeChatPayHandler.h"
#import "DHWeChatCredential.h"
#import "DHPayResult.h"
#import <WechatOpenSDK/WXApi.h>

@interface DHWeChatPayHandler () <WXApiDelegate>
@property (nonatomic, copy, nullable) DHPayCompletion pendingCompletion;
@end

@implementation DHWeChatPayHandler

- (DHPayChannel)channel { return DHPayChannelWeChat; }

- (void)registerAppId:(NSString *)appId universalLink:(NSString *)universalLink {
    [WXApi registerApp:appId universalLink:universalLink];
}

- (BOOL)isAvailable { return [WXApi isWXAppInstalled]; }

- (void)payWithCredential:(id)credential completion:(DHPayCompletion)completion {
    if (![credential isKindOfClass:[DHWeChatCredential class]] ||
        ![(DHWeChatCredential *)credential isValid]) {
        completion([DHPayResult resultWithStatus:DHPayResultStatusFailure
                                         channel:DHPayChannelWeChat
                                         message:@"微信支付参数无效"
                                         rawCode:nil]);
        return;
    }
    if (![self isAvailable]) {
        completion([DHPayResult resultWithStatus:DHPayResultStatusFailure
                                         channel:DHPayChannelWeChat
                                         message:@"未安装微信"
                                         rawCode:nil]);
        return;
    }
    DHWeChatCredential *c = credential;
    self.pendingCompletion = completion;

    PayReq *req = [[PayReq alloc] init];
    req.partnerId = c.partnerId;
    req.prepayId = c.prepayId;
    req.nonceStr = c.nonceStr;
    req.timeStamp = (UInt32)c.timeStamp.longLongValue;
    req.package = c.package;
    req.sign = c.sign;
    [WXApi sendReq:req completion:nil];
}

- (BOOL)handleOpenURL:(NSURL *)url {
    return [WXApi handleOpenURL:url delegate:self];
}

- (BOOL)handleUserActivity:(NSUserActivity *)userActivity {
    return [WXApi handleOpenUniversalLink:userActivity delegate:self];
}

#pragma mark - WXApiDelegate

- (void)onResp:(BaseResp *)resp {
    if (![resp isKindOfClass:[PayResp class]]) return;
    DHPayCompletion completion = self.pendingCompletion;
    self.pendingCompletion = nil;
    if (completion) {
        completion([DHPayResult resultFromWeChatErrCode:resp.errCode]);
    }
}

@end
