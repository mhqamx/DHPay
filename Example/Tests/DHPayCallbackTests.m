#import <XCTest/XCTest.h>
#import <DHPaySDK/DHPaySDK.h>

@interface DHPayCallbackTests : XCTestCase
@end

@implementation DHPayCallbackTests

- (void)testExposesUniversalLinkCallbackEntryPoint {
    XCTAssertTrue([DHPay respondsToSelector:@selector(handleUserActivity:)]);
}

@end
