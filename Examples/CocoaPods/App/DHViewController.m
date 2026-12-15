#import "DHViewController.h"
#import "DHAppDelegate.h"
#import "DHMockOrder.h"
#import <DHPaySDK/DHPaySDK.h>

typedef NS_ENUM(NSInteger, DHDemoMode) {
    DHDemoModeOffline,
    DHDemoModeSigned,
    DHDemoModeJump,
};

@interface DHViewController ()
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UISegmentedControl *mode;
@property (nonatomic, strong) UISegmentedControl *scenario;
@property (nonatomic, strong) UILabel *hint;
@property (nonatomic, strong) UITextView *payload;
@property (nonatomic, strong) UIButton *wechat;
@property (nonatomic, strong) UIButton *alipay;
@property (nonatomic, strong) UILabel *summary;
@property (nonatomic, strong) UILabel *detail;
@property (nonatomic, strong) UILabel *code;
@property (nonatomic, strong) UIImageView *symbol;
@property (nonatomic, strong, nullable) NSUUID *jumpID;
@end

@implementation DHViewController

- (UILabel *)label:(NSString *)text size:(CGFloat)size weight:(UIFontWeight)weight {
    UILabel *label = [[UILabel alloc] init];
    label.numberOfLines = 0;
    label.text = text;
    label.font = [UIFontMetrics.defaultMetrics scaledFontForFont:[UIFont systemFontOfSize:size weight:weight]];
    label.adjustsFontForContentSizeCategory = YES;
    return label;
}

- (UIStackView *)stack:(NSArray<UIView *> *)items spacing:(CGFloat)spacing {
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:items];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = spacing;
    return stack;
}

- (UIStackView *)panel:(NSArray<UIView *> *)items {
    UIStackView *panel = [self stack:items spacing:12];
    panel.layoutMarginsRelativeArrangement = YES;
    panel.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(18, 18, 18, 18);
    panel.backgroundColor = UIColor.secondarySystemGroupedBackgroundColor;
    panel.layer.cornerRadius = 18;
    panel.layer.cornerCurve = kCACornerCurveContinuous;
    return panel;
}

- (UIButton *)buttonForChannel:(DHPayChannel)channel {
    BOOL wx = channel == DHPayChannelWeChat;
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.tag = channel;
    button.accessibilityIdentifier = wx ? @"wechat" : @"alipay";
    UIButtonConfiguration *config = [UIButtonConfiguration plainButtonConfiguration];
    config.baseForegroundColor = UIColor.labelColor;
    // 直接使用 resource 原图，按屏幕倍率换算点数，避免缩略图再放大。大图最多显示 32 点。
    UIImage *source = [UIImage imageNamed:wx ? @"微信.png" : @"支付宝.png"];
    if (source.CGImage) {
        CGFloat scale = MAX(self.traitCollection.displayScale, CGImageGetWidth(source.CGImage) / 32.0);
        UIImage *icon = [UIImage imageWithCGImage:source.CGImage scale:scale orientation:source.imageOrientation];
        config.image = [icon imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
    }
    config.imagePadding = 12;
    config.contentInsets = NSDirectionalEdgeInsetsMake(10, 0, 10, 34);
    config.attributedTitle = [[NSAttributedString alloc] initWithString:wx ? @"微信支付" : @"支付宝"
        attributes:@{NSFontAttributeName: [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline]}];
    button.configuration = config;
    // 原图标的镂空区域在深色模式下也保持白色。
    button.imageView.backgroundColor = UIColor.whiteColor;
    button.imageView.layer.cornerRadius = config.image.size.width / 2;
    button.imageView.clipsToBounds = YES;
    button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeading;
    UIImageView *arrow = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"arrow.up.right"]];
    arrow.translatesAutoresizingMaskIntoConstraints = NO;
    arrow.tintColor = UIColor.secondaryLabelColor;
    [button addSubview:arrow];
    [NSLayoutConstraint activateConstraints:@[
        [arrow.trailingAnchor constraintEqualToAnchor:button.trailingAnchor],
        [arrow.centerYAnchor constraintEqualToAnchor:button.centerYAnchor],
        [button.heightAnchor constraintGreaterThanOrEqualToConstant:56],
    ]];
    [button addTarget:self action:@selector(run:) forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemGroupedBackgroundColor;
    UIScrollView *scroll = [[UIScrollView alloc] init];
    self.scroll = scroll;
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:scroll];

    UILabel *brand = [self label:@"DHPaySDK   /   iOS" size:14 weight:UIFontWeightSemibold];
    brand.textColor = UIColor.systemBlueColor;
    UILabel *title = [self label:@"支付直调测试" size:30 weight:UIFontWeightBold];
    self.mode = [[UISegmentedControl alloc] initWithItems:@[@"离线模拟", @"签名订单", @"假单跳转"]];
    self.mode.accessibilityIdentifier = @"mode";
    self.mode.selectedSegmentIndex = TARGET_OS_SIMULATOR ? DHDemoModeOffline : DHDemoModeJump;
    [self.mode addTarget:self action:@selector(changeMode) forControlEvents:UIControlEventValueChanged];

    self.hint = [self label:@"" size:14 weight:UIFontWeightRegular];
    self.hint.textColor = UIColor.secondaryLabelColor;
    self.scenario = [[UISegmentedControl alloc] initWithItems:@[@"成功", @"取消", @"失败", @"待确认"]];
    self.scenario.accessibilityIdentifier = @"scenario";
    self.scenario.selectedSegmentIndex = 0;
    self.payload = [[UITextView alloc] init];
    self.payload.accessibilityIdentifier = @"payload";
    self.payload.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightRegular];
    self.payload.backgroundColor = UIColor.tertiarySystemFillColor;
    self.payload.layer.cornerRadius = 10;
    self.payload.spellCheckingType = UITextSpellCheckingTypeNo;
    self.payload.autocorrectionType = UITextAutocorrectionTypeNo;
    self.payload.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.payload.smartQuotesType = UITextSmartQuotesTypeNo;
    self.payload.smartDashesType = UITextSmartDashesTypeNo;
    self.payload.textContainerInset = UIEdgeInsetsMake(10, 8, 10, 8);
    NSLayoutConstraint *height = [self.payload.heightAnchor constraintEqualToConstant:106];
    height.priority = UILayoutPriorityDefaultHigh;
    height.active = YES;
    UIStackView *options = [self panel:@[self.hint, self.scenario, self.payload]];

    self.wechat = [self buttonForChannel:DHPayChannelWeChat];
    self.alipay = [self buttonForChannel:DHPayChannelAlipay];
    UIView *separator = [[UIView alloc] init];
    separator.backgroundColor = UIColor.separatorColor;
    [separator.heightAnchor constraintEqualToConstant:0.5].active = YES;
    UIStackView *actions = [self panel:@[self.wechat, separator, self.alipay]];
    actions.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(6, 18, 6, 18);
    actions.spacing = 3;

    self.symbol = [[UIImageView alloc] init];
    self.symbol.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:23];
    [self.symbol setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    self.summary = [self label:@"" size:18 weight:UIFontWeightSemibold];
    UIStackView *row = [self stack:@[self.symbol, self.summary] spacing:10];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentCenter;
    self.code = [self label:@"" size:14 weight:UIFontWeightMedium];
    self.code.accessibilityIdentifier = @"code";
    self.summary.accessibilityIdentifier = @"summary";
    self.code.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightMedium];
    self.detail = [self label:@"" size:14 weight:UIFontWeightRegular];
    self.detail.textColor = UIColor.secondaryLabelColor;
    UIStackView *result = [self panel:@[row, self.code, self.detail]];
    UIStackView *body = [self stack:@[brand, title, self.mode, options,
        [self label:@"发起测试" size:17 weight:UIFontWeightSemibold], actions,
        [self label:@"最近一次回调" size:17 weight:UIFontWeightSemibold], result] spacing:14];
    [body setCustomSpacing:4 afterView:brand];
    [body setCustomSpacing:22 afterView:title];
    [body setCustomSpacing:24 afterView:actions];
    [body setCustomSpacing:24 afterView:options];
    body.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:body];
    UILayoutGuide *guide = self.view.safeAreaLayoutGuide;
    NSLayoutConstraint *width = [body.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-40];
    width.priority = UILayoutPriorityDefaultHigh;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:guide.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor],
        [body.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:24],
        [body.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-28],
        [body.centerXAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.centerXAnchor],
        [scroll.contentLayoutGuide.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor],
        [body.widthAnchor constraintLessThanOrEqualToConstant:540], width
    ]];
    [self changeMode];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(returnedToDemo:)
                                               name:UIApplicationWillEnterForegroundNotification object:nil];
}

- (void)returnedToDemo:(NSNotification *)notification {
    NSUUID *request = self.jumpID;
    if (!request) return;
    // 假单可能只显示错误，不一定回跳。先等渠道结果，手动切回后再释放这一次假单。
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        if (request == self.jumpID) [DHPay stopWaitingForCallback];
    });
}

#if DEBUG && !TARGET_OS_SIMULATOR
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    // 仅调试启动参数可触发一次假单跳转，不接受外部订单内容。
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSString *channel = NSProcessInfo.processInfo.environment[@"DH_DEMO_MOCK_CHANNEL"];
        UIButton *button = [channel isEqualToString:@"wechat"] ? self.wechat :
            ([channel isEqualToString:@"alipay"] ? self.alipay : nil);
        if (!button) return;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            if (self.mode.selectedSegmentIndex == DHDemoModeJump && button.enabled && self.view.window) {
                [self run:button];
            }
        });
    });
}
#endif

- (void)changeMode {
    BOOL live = self.mode.selectedSegmentIndex == DHDemoModeSigned;
    BOOL jump = self.mode.selectedSegmentIndex == DHDemoModeJump;
    [self.view endEditing:YES];
    self.payload.text = @"";
    [self.payload.undoManager removeAllActions];
    self.payload.hidden = !live;
    self.scenario.hidden = live || jump;
    self.hint.text = jump ? @"点击渠道调起真实 App。假订单不会扣款。"
                        : live ? @"粘贴微信 JSON 或支付宝订单串，将发起真实支付。"
                          : @"选择要模拟的回调。仅在本机运行，不会扣款。";
    self.summary.text = @"等待测试";
    self.symbol.image = [UIImage systemImageNamed:@"clock"];
    self.symbol.tintColor = UIColor.secondaryLabelColor;
    self.code.hidden = YES;
    self.detail.text = jump ? @"渠道可能提示订单或签名错误，返回后可继续测试。"
                          : live ? @"支付结果以服务端通知或查单为准。" : @"点击上方渠道，查看状态与渠道返回码。";
}

// 仅 Demo 生成模拟回调，复用 SDK 的渠道码映射，不调用第三方 App。
- (DHPayResult *)simulate:(DHPayChannel)channel {
    NSInteger index = self.scenario.selectedSegmentIndex;
    if (channel == DHPayChannelAlipay) {
        return [DHPayResult resultFromAlipayResultStatus:@[@"9000", @"6001", @"4000", @"8000"][index]];
    }
    if (index == 3) {
        return [DHPayResult resultWithStatus:DHPayResultStatusPending channel:channel
                                     message:@"等待回调超时，请先查单" rawCode:@"TIMEOUT"];
    }
    return [DHPayResult resultFromWeChatErrCode:[@[@0, @(-2), @(-1)][index] intValue]];
}

- (DHWeChatCredential *)wechatCredential:(NSString *)text {
    id json = [NSJSONSerialization JSONObjectWithData:[text dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil];
    NSDictionary *fields = [json isKindOfClass:NSDictionary.class] ? json : @{};
    NSString *(^field)(NSString *) = ^NSString *(NSString *key) {
        id value = fields[key] ?: fields[key.lowercaseString];
        if ([value isKindOfClass:NSNumber.class]) return [value stringValue];
        return [value isKindOfClass:NSString.class] ? value : @"";
    };
    return [[DHWeChatCredential alloc] initWithPartnerId:field(@"partnerId") prepayId:field(@"prepayId")
        nonceStr:field(@"nonceStr") timeStamp:field(@"timeStamp") package:field(@"package") sign:field(@"sign")];
}

- (void)run:(UIButton *)sender {
    [self.view endEditing:YES];
    DHPayChannel channel = sender.tag;
    if (self.mode.selectedSegmentIndex == DHDemoModeOffline) {
        [self showResult:[self simulate:channel]];
        return;
    }

    self.mode.enabled = self.wechat.enabled = self.alipay.enabled = NO;
    self.summary.text = @"等待渠道回调";
    self.symbol.image = [UIImage systemImageNamed:@"hourglass"];
    self.symbol.tintColor = UIColor.systemBlueColor;
    BOOL jump = self.mode.selectedSegmentIndex == DHDemoModeJump;
    self.jumpID = jump ? NSUUID.UUID : nil;
    self.detail.text = jump ? @"假订单仅验证跳转，不产生交易。" : @"请勿重复发起支付。";
    self.code.hidden = YES;
    NSString *payload = self.payload.text;
    self.payload.text = @"";
    [self.payload.undoManager removeAllActions];
    __weak typeof(self) weakSelf = self;
    DHPayCompletion completion = ^(DHPayResult *result) {
        [weakSelf showResult:result];
    };
    if (channel == DHPayChannelWeChat) {
        [DHPay payWithWeChat:jump ? DHMockOrder.wechat : [self wechatCredential:payload] completion:completion];
    } else {
        // 避免误把微信 JSON 发给支付宝，签名订单串原样透传。
        if (![payload containsString:@"sign="] || ![payload containsString:@"app_id="]) payload = @"";
        [DHPay payWithAlipay:jump ? DHMockOrder.alipay : [[DHAlipayCredential alloc] initWithOrderString:payload]
             callbackScheme:[DHAppDelegate schemeForChannel:@"alipay"] completion:completion];
    }
}

- (void)showResult:(DHPayResult *)result {
    BOOL ended = self.jumpID && [result.rawCode isEqualToString:@"WAIT_ENDED"];
    self.jumpID = nil;
    self.mode.enabled = self.wechat.enabled = self.alipay.enabled = YES;
    NSString *kind = @[@"模拟", @"", @"假单"][self.mode.selectedSegmentIndex];
    NSString *channel = result.channel == DHPayChannelWeChat ? @"微信" : @"支付宝";
    NSString *status = @[@"成功", @"失败", @"取消", @"待确认"][result.status];
    self.summary.text = [NSString stringWithFormat:@"%@%@ · %@", channel, kind, status];
    self.symbol.image = [UIImage systemImageNamed:@[@"checkmark.circle.fill", @"xmark.circle.fill",
        @"minus.circle.fill", @"clock.fill"][result.status]];
    self.symbol.tintColor = @[UIColor.systemGreenColor, UIColor.systemRedColor,
        UIColor.secondaryLabelColor, UIColor.systemOrangeColor][result.status];
    self.code.hidden = NO;
    self.code.text = [NSString stringWithFormat:@"rawCode  %@", result.rawCode.length ? result.rawCode : @"—"];
    self.detail.text = result.message ?: (kind.length ? @"测试订单，未发生交易。" : @"请通过服务端确认到账。");
    if (ended) {
        self.summary.text = [channel stringByAppendingString:@"假单 · 已返回"];
        self.detail.text = @"未收到渠道回调，已结束本次假单测试。";
    }
    // 小屏和横屏下主动将结果滚动到可见区域。
    [self.view layoutIfNeeded];
    UIScrollView *scroll = self.scroll;
    UIView *resultPanel = self.detail.superview;
    [scroll scrollRectToVisible:[resultPanel convertRect:resultPanel.bounds toView:scroll] animated:YES];
    UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, self.summary.text);
}

@end
