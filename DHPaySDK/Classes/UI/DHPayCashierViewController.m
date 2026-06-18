#import "DHPayCashierViewController.h"

@interface DHPayCashierViewController ()
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *amountLabel;
@property (nonatomic, strong) UIStackView *optionsStack;
@property (nonatomic, strong) UIButton *confirmButton;
@property (nonatomic, assign) DHPayChannel selectedChannel;
@property (nonatomic, assign) BOOL hasSelection;
@property (nonatomic, assign) BOOL didConfirm;
@end

@implementation DHPayCashierViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    // iOS 15 底部半屏
    if (@available(iOS 15.0, *)) {
        UISheetPresentationController *sheet = self.sheetPresentationController;
        sheet.detents = @[UISheetPresentationControllerDetent.mediumDetent];
        sheet.prefersGrabberVisible = YES;
        sheet.preferredCornerRadius = 16;
    }

    [self buildUI];
}

- (void)buildUI {
    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.text = self.titleText ?: @"收银台";
    self.titleLabel.font = [UIFont boldSystemFontOfSize:17];
    self.titleLabel.textAlignment = NSTextAlignmentCenter;

    self.amountLabel = [[UILabel alloc] init];
    self.amountLabel.text = self.amountText ?: @"";
    self.amountLabel.font = [UIFont systemFontOfSize:28 weight:UIFontWeightSemibold];
    self.amountLabel.textAlignment = NSTextAlignmentCenter;

    self.optionsStack = [[UIStackView alloc] init];
    self.optionsStack.axis = UILayoutConstraintAxisVertical;
    self.optionsStack.spacing = 12;
    [self buildOptions];

    self.confirmButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.confirmButton setTitle:@"确认支付" forState:UIControlStateNormal];
    [self.confirmButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.confirmButton.backgroundColor = [UIColor systemBlueColor];
    self.confirmButton.titleLabel.font = [UIFont boldSystemFontOfSize:17];
    self.confirmButton.layer.cornerRadius = 12;
    self.confirmButton.enabled = NO;
    self.confirmButton.alpha = 0.5;
    [self.confirmButton addTarget:self action:@selector(confirmTapped)
                 forControlEvents:UIControlEventTouchUpInside];

    UIStackView *root = [[UIStackView alloc] initWithArrangedSubviews:@[
        self.titleLabel, self.amountLabel, self.optionsStack, self.confirmButton
    ]];
    root.axis = UILayoutConstraintAxisVertical;
    root.spacing = 20;
    root.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:root];

    [NSLayoutConstraint activateConstraints:@[
        [root.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:24],
        [root.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:20],
        [root.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-20],
        [self.confirmButton.heightAnchor constraintEqualToConstant:50],
    ]];
}

- (void)buildOptions {
    for (NSNumber *ch in self.channels) {
        DHPayChannel channel = (DHPayChannel)ch.integerValue;
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        NSString *name = channel == DHPayChannelWeChat ? @"微信支付" : @"支付宝";
        [btn setTitle:name forState:UIControlStateNormal];
        [btn setTitleColor:[UIColor labelColor] forState:UIControlStateNormal];
        btn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        btn.contentEdgeInsets = UIEdgeInsetsMake(0, 16, 0, 0);
        btn.titleLabel.font = [UIFont systemFontOfSize:16];
        btn.layer.borderColor = [UIColor separatorColor].CGColor;
        btn.layer.borderWidth = 1;
        btn.layer.cornerRadius = 10;
        btn.tag = channel;
        [btn.heightAnchor constraintEqualToConstant:52].active = YES;
        [btn addTarget:self action:@selector(optionTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.optionsStack addArrangedSubview:btn];
    }
}

- (void)optionTapped:(UIButton *)sender {
    self.selectedChannel = (DHPayChannel)sender.tag;
    self.hasSelection = YES;
    for (UIView *v in self.optionsStack.arrangedSubviews) {
        v.layer.borderColor = (v.tag == sender.tag)
            ? [UIColor systemBlueColor].CGColor
            : [UIColor separatorColor].CGColor;
        v.layer.borderWidth = (v.tag == sender.tag) ? 2 : 1;
    }
    self.confirmButton.enabled = YES;
    self.confirmButton.alpha = 1.0;
}

- (void)confirmTapped {
    if (!self.hasSelection) return;
    self.didConfirm = YES;
    DHPayChannel ch = self.selectedChannel;
    [self dismissViewControllerAnimated:YES completion:^{
        if (self.onConfirm) self.onConfirm(ch);
    }];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    // 下拉关闭或点遮罩关闭（非确认路径）
    if (!self.didConfirm && self.onCancel) {
        self.onCancel();
        self.onCancel = nil;
    }
}

@end
