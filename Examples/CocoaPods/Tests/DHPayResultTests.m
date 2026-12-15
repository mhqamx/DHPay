#import <XCTest/XCTest.h>
#import <DHPaySDK/DHPaySDK.h>

@interface DHPayResultTests : XCTestCase
@end

@implementation DHPayResultTests

- (void)testWeChatSuccessMapping {
    DHPayResult *r = [DHPayResult resultFromWeChatErrCode:0];
    XCTAssertEqual(r.status, DHPayResultStatusSuccess);
    XCTAssertEqual(r.channel, DHPayChannelWeChat);
}

- (void)testWeChatCancelMapping {
    DHPayResult *r = [DHPayResult resultFromWeChatErrCode:-2];
    XCTAssertEqual(r.status, DHPayResultStatusCancel);
}

- (void)testWeChatFailureMapping {
    DHPayResult *r = [DHPayResult resultFromWeChatErrCode:-1];
    XCTAssertEqual(r.status, DHPayResultStatusFailure);
    XCTAssertEqualObjects(r.rawCode, @"-1");
}

- (void)testAlipaySuccessMapping {
    DHPayResult *r = [DHPayResult resultFromAlipayResultStatus:@"9000"];
    XCTAssertEqual(r.status, DHPayResultStatusSuccess);
    XCTAssertEqual(r.channel, DHPayChannelAlipay);
}

- (void)testAlipayCancelMapping {
    DHPayResult *r = [DHPayResult resultFromAlipayResultStatus:@"6001"];
    XCTAssertEqual(r.status, DHPayResultStatusCancel);
}

- (void)testAlipayFailureMapping {
    DHPayResult *r = [DHPayResult resultFromAlipayResultStatus:@"4000"];
    XCTAssertEqual(r.status, DHPayResultStatusFailure);
    XCTAssertEqualObjects(r.rawCode, @"4000");
}


- (void)testAlipayPendingAndMissingStatus {
    for (NSString *code in @[@"6004", @"8000", @""]) {
        DHPayResult *result = [DHPayResult resultFromAlipayResultStatus:code];
        XCTAssertEqual(result.status, DHPayResultStatusPending);
        XCTAssertEqualObjects(result.rawCode, code);
    }
    XCTAssertEqual([DHPayResult resultFromAlipayResultStatus:nil].status, DHPayResultStatusPending);
}

@end
