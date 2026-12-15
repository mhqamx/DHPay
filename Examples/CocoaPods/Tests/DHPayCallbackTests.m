#import <XCTest/XCTest.h>
#import <DHPaySDK/DHPaySDK.h>

@interface DHPayCallbackTests : XCTestCase
@end

@implementation DHPayCallbackTests

- (void)testExposesUniversalLinkCallbackEntryPoint {
    XCTAssertTrue([DHPay respondsToSelector:@selector(handleUserActivity:)]);
}

- (void)testBundlesPrivacyManifest {
    NSBundle *main = NSBundle.mainBundle;
    NSMutableArray<NSString *> *candidates = [NSMutableArray array];
    NSString *rootManifest = [main pathForResource:@"PrivacyInfo" ofType:@"xcprivacy"];
    if (rootManifest.length) [candidates addObject:rootManifest];
    for (NSString *bundleName in @[@"DHPaySDKPrivacy", @"DHPay_DHPayLink"]) {
        NSString *bundlePath = [main pathForResource:bundleName ofType:@"bundle"];
        if (!bundlePath.length) continue;
        NSString *manifestPath = [[NSBundle bundleWithPath:bundlePath] pathForResource:@"PrivacyInfo" ofType:@"xcprivacy"];
        if (manifestPath.length) [candidates addObject:manifestPath];
    }
    NSDictionary *manifest = nil;
    for (NSString *path in candidates) {
        manifest = [NSDictionary dictionaryWithContentsOfFile:path];
        if (manifest) break;
    }
    XCTAssertNotNil(manifest);
    NSArray<NSDictionary *> *apis = manifest[@"NSPrivacyAccessedAPITypes"];
    BOOL hasUserDefaultsReason = NO;
    for (NSDictionary *entry in apis) {
        if ([entry[@"NSPrivacyAccessedAPIType"] isEqualToString:@"NSPrivacyAccessedAPICategoryUserDefaults"] &&
            [entry[@"NSPrivacyAccessedAPITypeReasons"] containsObject:@"CA92.1"]) {
            hasUserDefaultsReason = YES;
        }
    }
    XCTAssertTrue(hasUserDefaultsReason);
}


- (void)testUnrelatedCallbacksAreNotClaimed {
    XCTAssertFalse([DHPay handleOpenURL:[NSURL URLWithString:@"dhpaydemococoapods://safepay"]]);
    XCTAssertFalse([DHPay handleUserActivity:[[NSUserActivity alloc] initWithActivityType:NSUserActivityTypeBrowsingWeb]]);
}

- (void)testInvalidWeChatCredentialReturnsOnMainQueue {
    XCTestExpectation *done = [self expectationWithDescription:@"wechat"];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
        DHWeChatCredential *credential = [[DHWeChatCredential alloc] initWithPartnerId:@"1" prepayId:@""
            nonceStr:@"n" timeStamp:@"123" package:@"Sign=WXPay" sign:@"s"];
        [DHPay payWithWeChat:credential completion:^(DHPayResult *result) {
            XCTAssertTrue(NSThread.isMainThread);
            XCTAssertEqual(result.channel, DHPayChannelWeChat);
            XCTAssertEqualObjects(result.rawCode, @"INVALID_CREDENTIAL");
            [done fulfill];
        }];
    });
    [self waitForExpectationsWithTimeout:2 handler:nil];
}

- (void)testAlipayDoesNotGuessCallbackScheme {
    XCTestExpectation *done = [self expectationWithDescription:@"scheme"];
    [DHPay payWithAlipay:[[DHAlipayCredential alloc] initWithOrderString:@"demo"]
          callbackScheme:@"unregistered" completion:^(DHPayResult *result) {
        XCTAssertEqual(result.channel, DHPayChannelAlipay);
        XCTAssertEqualObjects(result.rawCode, @"NOT_CONFIGURED");
        [done fulfill];
    }];
    [self waitForExpectationsWithTimeout:2 handler:nil];
}

#if TARGET_OS_SIMULATOR
- (void)testAlipayDoesNotFallbackWhenAppIsUnavailable {
    XCTestExpectation *done = [self expectationWithDescription:@"unavailable"];
    [DHPay payWithAlipay:[[DHAlipayCredential alloc] initWithOrderString:@"demo"]
          callbackScheme:@"dhpaydemococoapods" completion:^(DHPayResult *result) {
        XCTAssertEqual(result.channel, DHPayChannelAlipay);
        XCTAssertEqualObjects(result.rawCode, @"APP_UNAVAILABLE");
        [done fulfill];
    }];
    [self waitForExpectationsWithTimeout:2 handler:nil];
}
#endif

@end

#import "../App/DHViewController.h"
#import "../App/DHMockOrder.h"

@interface DHPayDemoTests : XCTestCase
@property (nonatomic, strong) DHViewController *controller;
@end

@implementation DHPayDemoTests

- (void)setUp {
    [super setUp];
    self.controller = [[DHViewController alloc] init];
    [self.controller loadViewIfNeeded];
}

- (id)find:(NSString *)identifier in:(UIView *)view {
    if ([view.accessibilityIdentifier isEqualToString:identifier]) return view;
    for (UIView *child in view.subviews) {
        UIView *match = [self find:identifier in:child];
        if (match) return match;
    }
    return nil;
}

- (void)testChannelButtonsKeepOriginalPixels {
    for (NSString *channel in @[@"wechat", @"alipay"]) {
        UIButton *button = [self find:channel in:self.controller.view];
        UIImage *icon = button.configuration.image;
        NSString *name = [channel isEqualToString:@"wechat"] ? @"微信.png" : @"支付宝.png";
        UIImage *source = [UIImage imageNamed:name];
        XCTAssertNotNil(source);
        XCTAssertNotNil(icon);
        if (!icon.CGImage || !source.CGImage) continue;
        XCTAssertEqual(CGImageGetWidth(icon.CGImage), CGImageGetWidth(source.CGImage));
        XCTAssertEqual(CGImageGetHeight(icon.CGImage), CGImageGetHeight(source.CGImage));
        XCTAssertLessThanOrEqual(icon.size.width * self.controller.traitCollection.displayScale,
                                 CGImageGetWidth(source.CGImage) + 0.01);
        XCTAssertEqual(icon.renderingMode, UIImageRenderingModeAlwaysOriginal);
    }
}

- (void)testOfflineDemoExercisesBothChannelsAndAllScenarios {
    UISegmentedControl *mode = [self find:@"mode" in:self.controller.view];
    mode.selectedSegmentIndex = 0;
    [mode sendActionsForControlEvents:UIControlEventValueChanged];
    UISegmentedControl *scenario = [self find:@"scenario" in:self.controller.view];
    UILabel *summary = [self find:@"summary" in:self.controller.view];
    UILabel *code = [self find:@"code" in:self.controller.view];
    XCTAssertFalse(scenario.hidden);
    for (NSString *channel in @[@"wechat", @"alipay"]) {
        BOOL wx = [channel isEqualToString:@"wechat"];
        UIButton *button = [self find:channel in:self.controller.view];
        NSArray *codes = wx ? @[@"0", @"-2", @"-1", @"TIMEOUT"] : @[@"9000", @"6001", @"4000", @"8000"];
        for (NSInteger i = 0; i < 4; i++) {
            scenario.selectedSegmentIndex = i;
            [button sendActionsForControlEvents:UIControlEventTouchUpInside];
            NSString *expected = [NSString stringWithFormat:@"%@模拟 · %@", wx ? @"微信" : @"支付宝",
                                  [scenario titleForSegmentAtIndex:i]];
            XCTAssertEqualObjects(summary.text, expected);
            XCTAssertEqualObjects(code.text, [@"rawCode  " stringByAppendingString:codes[i]]);
            XCTAssertNil(self.controller.presentedViewController);
        }
    }
}

- (void)testMockOrdersUseNewIdentifiersAndInvalidSignatures {
    DHWeChatCredential *wx = DHMockOrder.wechat;
    XCTAssertTrue(wx.isValid);
    XCTAssertNotEqualObjects(wx.prepayId, DHMockOrder.wechat.prepayId);
    XCTAssertEqualObjects([[NSData alloc] initWithBase64EncodedString:wx.sign options:0],
                          [NSMutableData dataWithLength:256]);
    NSString *order = DHMockOrder.alipay.orderString;
    XCTAssertNotEqualObjects(order, DHMockOrder.alipay.orderString);
    NSURLComponents *components = [[NSURLComponents alloc] init];
    components.percentEncodedQuery = order;
    NSMutableDictionary *params = [NSMutableDictionary dictionary];
    for (NSURLQueryItem *item in components.queryItems) params[item.name] = item.value;
    XCTAssertEqualObjects(params[@"method"], @"alipay.trade.app.pay");
    XCTAssertEqualObjects(params[@"sign_type"], @"RSA2");
    XCTAssertEqualObjects(params[@"sign"], wx.sign);
    NSData *json = [params[@"biz_content"] dataUsingEncoding:NSUTF8StringEncoding];
    NSDictionary *biz = [NSJSONSerialization JSONObjectWithData:json options:0 error:nil];
    XCTAssertTrue([biz[@"out_trade_no"] hasPrefix:@"DHMOCK"]);
    XCTAssertEqualObjects(biz[@"product_code"], @"QUICK_MSECURITY_PAY");
}

#if TARGET_OS_SIMULATOR
- (void)testMockJumpUsesPaySDKWithoutPastedCredentials {
    UISegmentedControl *mode = [self find:@"mode" in:self.controller.view];
    mode.selectedSegmentIndex = 2;
    [mode sendActionsForControlEvents:UIControlEventValueChanged];
    UITextView *payload = [self find:@"payload" in:self.controller.view];
    XCTAssertTrue(payload.hidden);
    UILabel *code = [self find:@"code" in:self.controller.view];
    UIButton *button = [self find:@"alipay" in:self.controller.view];
    XCTestExpectation *finished = [self expectationForPredicate:[NSPredicate predicateWithFormat:@"text == %@",
        @"rawCode  APP_UNAVAILABLE"] evaluatedWithObject:code handler:nil];
    [button sendActionsForControlEvents:UIControlEventTouchUpInside];
    [self waitForExpectations:@[finished] timeout:3];
    XCTAssertTrue(button.enabled);
}
#endif

- (void)testLiveModeRejectsInvalidInputAndClearsPayload {
    UISegmentedControl *mode = [self find:@"mode" in:self.controller.view];
    mode.selectedSegmentIndex = 1;
    [mode sendActionsForControlEvents:UIControlEventValueChanged];
    UITextView *payload = [self find:@"payload" in:self.controller.view];
    XCTAssertFalse(payload.hidden);
    payload.text = @"{\"partnerId\":null}";
    UIButton *button = [self find:@"wechat" in:self.controller.view];
    UILabel *code = [self find:@"code" in:self.controller.view];
    XCTestExpectation *finished = [self expectationForPredicate:[NSPredicate predicateWithFormat:@"text == %@",
        @"rawCode  INVALID_CREDENTIAL"] evaluatedWithObject:code handler:nil];
    [button sendActionsForControlEvents:UIControlEventTouchUpInside];
    XCTAssertEqualObjects(payload.text, @"");
    [self waitForExpectations:@[finished] timeout:2];
    XCTAssertTrue(button.enabled);
    XCTAssertTrue(mode.enabled);
}

@end
