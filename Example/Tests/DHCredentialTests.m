#import <XCTest/XCTest.h>
#import <DHPaySDK/DHPaySDK.h>

@interface DHCredentialTests : XCTestCase
@end

@implementation DHCredentialTests

- (void)testWeChatCredentialValid {
    DHWeChatCredential *c = [[DHWeChatCredential alloc] initWithPartnerId:@"1" prepayId:@"p"
        nonceStr:@"n" timeStamp:@"123" package:@"Sign=WXPay" sign:@"s"];
    XCTAssertTrue(c.isValid);
}

- (void)testWeChatCredentialInvalidWhenFieldEmpty {
    DHWeChatCredential *c = [[DHWeChatCredential alloc] initWithPartnerId:@"" prepayId:@"p"
        nonceStr:@"n" timeStamp:@"123" package:@"Sign=WXPay" sign:@"s"];
    XCTAssertFalse(c.isValid);
}

- (void)testAlipayCredentialValid {
    DHAlipayCredential *c = [[DHAlipayCredential alloc] initWithOrderString:@"alipay_sdk=xxx&..."];
    XCTAssertTrue(c.isValid);
}

- (void)testAlipayCredentialInvalidWhenEmpty {
    DHAlipayCredential *c = [[DHAlipayCredential alloc] initWithOrderString:@""];
    XCTAssertFalse(c.isValid);
}

@end
