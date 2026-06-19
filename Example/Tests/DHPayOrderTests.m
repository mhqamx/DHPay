#import <XCTest/XCTest.h>
#import <DHPaySDK/DHPaySDK.h>

@interface DHPayOrderTests : XCTestCase
@end

@implementation DHPayOrderTests

- (DHPayOrder *)orderWithBoth {
    DHPayOrder *o = [[DHPayOrder alloc] init];
    o.wechatCredential = [[DHWeChatCredential alloc] initWithPartnerId:@"1" prepayId:@"p"
        nonceStr:@"n" timeStamp:@"123" package:@"Sign=WXPay" sign:@"s"];
    o.alipayCredential = [[DHAlipayCredential alloc] initWithOrderString:@"order"];
    return o;
}

- (void)testBothCredentialsBothInstalled {
    NSArray<NSNumber *> *ch = [self.orderWithBoth availableChannelsWithWeChatInstalled:YES alipayInstalled:YES];
    XCTAssertEqual(ch.count, 2);
    XCTAssertEqualObjects(ch[0], @(DHPayChannelWeChat));
    XCTAssertEqualObjects(ch[1], @(DHPayChannelAlipay));
}

- (void)testWeChatNotInstalledDropsWeChat {
    NSArray<NSNumber *> *ch = [self.orderWithBoth availableChannelsWithWeChatInstalled:NO alipayInstalled:YES];
    XCTAssertEqual(ch.count, 1);
    XCTAssertEqualObjects(ch[0], @(DHPayChannelAlipay));
}

- (void)testMissingCredentialDropsChannel {
    DHPayOrder *o = [[DHPayOrder alloc] init];
    o.alipayCredential = [[DHAlipayCredential alloc] initWithOrderString:@"order"];
    NSArray<NSNumber *> *ch = [o availableChannelsWithWeChatInstalled:YES alipayInstalled:YES];
    XCTAssertEqual(ch.count, 1);
    XCTAssertEqualObjects(ch[0], @(DHPayChannelAlipay));
}

- (void)testInvalidCredentialDropsChannel {
    DHPayOrder *o = [[DHPayOrder alloc] init];
    o.wechatCredential = [[DHWeChatCredential alloc] initWithPartnerId:@"" prepayId:@""
        nonceStr:@"" timeStamp:@"" package:@"" sign:@""];
    NSArray<NSNumber *> *ch = [o availableChannelsWithWeChatInstalled:YES alipayInstalled:YES];
    XCTAssertEqual(ch.count, 0);
}

@end
