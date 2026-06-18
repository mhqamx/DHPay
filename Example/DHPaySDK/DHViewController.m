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
    DHPayOrder *order = [[DHPayOrder alloc] init];
    order.displayTitle = @"测试商品";
    order.displayAmount = @"¥0.01";
    // 真机测试时替换为商户服务端生成的真实凭据
    order.wechatCredential = [[DHWeChatCredential alloc] initWithPartnerId:@"PARTNER"
        prepayId:@"PREPAY" nonceStr:@"NONCE" timeStamp:@"1700000000"
        package:@"Sign=WXPay" sign:@"SIGN"];
    order.alipayCredential = [[DHAlipayCredential alloc] initWithOrderString:@"ALIPAY_ORDER_STRING"];

    [DHPay payWithOrder:order fromViewController:self completion:^(DHPayResult *result) {
        NSLog(@"OC 支付结果 status=%ld channel=%ld raw=%@",
              (long)result.status, (long)result.channel, result.rawCode);
    }];
}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

@end
