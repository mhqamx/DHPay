//
//  DHViewController.m
//  DHPaySDK
//
//  Created by maxiao on 06/18/2026.
//  Copyright (c) 2026 maxiao. All rights reserved.
//

#import "DHViewController.h"
#import <DHPaySDK/DHPaySDK.h>

@interface DHViewController ()
@end

@implementation DHViewController

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    self.title = @"DHPaySDK Demo";

    UIButton *payButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [payButton setTitle:@"收银台支付（OC）" forState:UIControlStateNormal];
    payButton.titleLabel.font = [UIFont boldSystemFontOfSize:18];
    [payButton addTarget:self action:@selector(payTapped) forControlEvents:UIControlEventTouchUpInside];
    payButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:payButton];

    [NSLayoutConstraint activateConstraints:@[
        [payButton.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [payButton.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],
    ]];
}

- (void)payTapped
{
    NSLog(@"[DHPayDemo] payTapped 被调用");
    DHPayOrder *order = [[DHPayOrder alloc] init];
    order.displayTitle = @"测试商品";
    order.displayAmount = @"¥0.01";
    // 真机测试时替换为商户服务端生成的真实凭据
    order.wechatCredential = [[DHWeChatCredential alloc] initWithPartnerId:@"PARTNER"
        prepayId:@"PREPAY" nonceStr:@"NONCE" timeStamp:@"1700000000"
        package:@"Sign=WXPay" sign:@"SIGN"];
    order.alipayCredential = [[DHAlipayCredential alloc] initWithOrderString:@"ALIPAY_ORDER_STRING"];

    __weak typeof(self) weakSelf = self;
    [DHPay payWithOrder:order fromViewController:self completion:^(DHPayResult *result) {
        NSLog(@"OC 支付结果 status=%ld channel=%ld raw=%@ msg=%@",
              (long)result.status, (long)result.channel, result.rawCode, result.message);
        NSString *statusText = @{ @(DHPayResultStatusSuccess): @"成功",
                                  @(DHPayResultStatusFailure): @"失败",
                                  @(DHPayResultStatusCancel):  @"取消" }[@(result.status)] ?: @"未知";
        NSString *msg = [NSString stringWithFormat:@"status=%@\nrawCode=%@\n%@",
                         statusText, result.rawCode ?: @"-", result.message ?: @""];
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"支付结果"
                                                                      message:msg
                                                               preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
        [weakSelf presentViewController:alert animated:YES completion:nil];
    }];
}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

@end
