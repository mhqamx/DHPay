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


- (void)testWeChatRejectsMalformedTimestamp {
    for (NSString *time in @[@"0", @"-1", @"1a", @" 123", @"１２", @"4294967296", @"1700000000000"]) {
        DHWeChatCredential *c = [[DHWeChatCredential alloc] initWithPartnerId:@"1" prepayId:@"p"
            nonceStr:@"n" timeStamp:time package:@"Sign=WXPay" sign:@"s"];
        XCTAssertFalse(c.isValid, @"%@", time);
    }
}

- (void)testWeChatRejectsMissingFieldsAndWrongPackage {
    for (NSString *package in @[@" ", @"WXPay", @"Sign=WXPay "]) {
        DHWeChatCredential *c = [[DHWeChatCredential alloc] initWithPartnerId:@"1" prepayId:@"p"
            nonceStr:@"n" timeStamp:@"123" package:package sign:@"s"];
        XCTAssertFalse(c.isValid);
    }
    NSString *missing = @{}[@"missing"];
    DHWeChatCredential *c = [[DHWeChatCredential alloc] initWithPartnerId:missing prepayId:@"p"
        nonceStr:@"n" timeStamp:@"123" package:@"Sign=WXPay" sign:@"s"];
    XCTAssertFalse(c.isValid);
}

- (void)testAlipayRejectsBlankAndPreservesEncoding {
    XCTAssertFalse([[DHAlipayCredential alloc] initWithOrderString:@"  \n"].isValid);
    NSMutableString *order = [@"sign=a%2Bb%3D&test=+" mutableCopy];
    DHAlipayCredential *c = [[DHAlipayCredential alloc] initWithOrderString:order];
    [order appendString:@"changed"];
    XCTAssertEqualObjects(c.orderString, @"sign=a%2Bb%3D&test=+");
}

@end
