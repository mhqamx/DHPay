#import "DHPayCashierViewController.h"

@interface DHPayCashierViewController ()
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *amountLabel;
@property (nonatomic, strong) UILabel *hintLabel;
@property (nonatomic, strong) UIStackView *optionsStack;
@property (nonatomic, strong) UIButton *confirmButton;
@property (nonatomic, assign) DHPayChannel selectedChannel;
@property (nonatomic, assign) BOOL hasSelection;
@property (nonatomic, assign) BOOL didConfirm;
@end

@implementation DHPayCashierViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor secondarySystemBackgroundColor];

    // iOS 15 底部半屏
    if (@available(iOS 15.0, *)) {
        UISheetPresentationController *sheet = self.sheetPresentationController;
        sheet.detents = @[UISheetPresentationControllerDetent.mediumDetent];
        sheet.prefersGrabberVisible = YES;
        sheet.preferredCornerRadius = 24;
    }

    [self buildUI];
}

- (void)buildUI {
    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.text = self.titleText ?: @"收银台";
    self.titleLabel.font = [UIFont systemFontOfSize:18 weight:UIFontWeightSemibold];
    self.titleLabel.textAlignment = NSTextAlignmentLeft;
    self.titleLabel.textColor = [UIColor labelColor];
    self.titleLabel.numberOfLines = 2;

    UIButton *closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [closeButton setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
    closeButton.tintColor = [UIColor secondaryLabelColor];
    closeButton.backgroundColor = [UIColor tertiarySystemFillColor];
    closeButton.layer.cornerRadius = 16;
    closeButton.translatesAutoresizingMaskIntoConstraints = NO;
    [closeButton addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [NSLayoutConstraint activateConstraints:@[
        [closeButton.widthAnchor constraintEqualToConstant:32],
        [closeButton.heightAnchor constraintEqualToConstant:32],
    ]];

    UIStackView *header = [[UIStackView alloc] initWithArrangedSubviews:@[self.titleLabel, closeButton]];
    header.axis = UILayoutConstraintAxisHorizontal;
    header.alignment = UIStackViewAlignmentCenter;
    header.spacing = 12;

    self.amountLabel = [[UILabel alloc] init];
    self.amountLabel.text = self.amountText ?: @"";
    self.amountLabel.font = [UIFont systemFontOfSize:34 weight:UIFontWeightBold];
    self.amountLabel.textAlignment = NSTextAlignmentCenter;
    self.amountLabel.textColor = [UIColor labelColor];
    self.amountLabel.adjustsFontSizeToFitWidth = YES;
    self.amountLabel.minimumScaleFactor = 0.7;

    self.hintLabel = [[UILabel alloc] init];
    self.hintLabel.text = @"选择支付方式";
    self.hintLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
    self.hintLabel.textAlignment = NSTextAlignmentCenter;
    self.hintLabel.textColor = [UIColor secondaryLabelColor];

    UIStackView *amountGroup = [[UIStackView alloc] initWithArrangedSubviews:@[
        self.amountLabel, self.hintLabel
    ]];
    amountGroup.axis = UILayoutConstraintAxisVertical;
    amountGroup.spacing = 6;
    amountGroup.alignment = UIStackViewAlignmentFill;

    self.optionsStack = [[UIStackView alloc] init];
    self.optionsStack.axis = UILayoutConstraintAxisVertical;
    self.optionsStack.spacing = 10;
    [self buildOptions];

    self.confirmButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.confirmButton setTitle:@"确认支付" forState:UIControlStateNormal];
    [self.confirmButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.confirmButton.backgroundColor = [UIColor systemGray4Color];
    self.confirmButton.titleLabel.font = [UIFont boldSystemFontOfSize:17];
    self.confirmButton.layer.cornerRadius = 14;
    self.confirmButton.enabled = NO;
    [self.confirmButton addTarget:self action:@selector(confirmTapped)
                 forControlEvents:UIControlEventTouchUpInside];

    UIStackView *root = [[UIStackView alloc] initWithArrangedSubviews:@[
        header, amountGroup, self.optionsStack, self.confirmButton
    ]];
    root.axis = UILayoutConstraintAxisVertical;
    root.spacing = 22;
    root.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:root];

    [NSLayoutConstraint activateConstraints:@[
        [root.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:20],
        [root.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:20],
        [root.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-20],
        [root.bottomAnchor constraintLessThanOrEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor constant:-20],
        [self.confirmButton.heightAnchor constraintEqualToConstant:52],
    ]];

    NSNumber *firstChannel = self.channels.firstObject;
    if (firstChannel) {
        [self selectChannel:(DHPayChannel)firstChannel.integerValue];
    }
}

- (void)buildOptions {
    for (NSNumber *ch in self.channels) {
        DHPayChannel channel = (DHPayChannel)ch.integerValue;
        UIControl *row = [self optionRowForChannel:channel];
        [self.optionsStack addArrangedSubview:row];
    }
}

- (UIControl *)optionRowForChannel:(DHPayChannel)channel {
    UIControl *row = [[UIControl alloc] init];
    row.tag = channel;
    row.backgroundColor = [UIColor systemBackgroundColor];
    row.layer.borderColor = [UIColor separatorColor].CGColor;
    row.layer.borderWidth = 1;
    row.layer.cornerRadius = 14;
    row.translatesAutoresizingMaskIntoConstraints = NO;
    [row.heightAnchor constraintEqualToConstant:64].active = YES;
    [row addTarget:self action:@selector(optionTapped:) forControlEvents:UIControlEventTouchUpInside];

    UIImageView *iconView = [[UIImageView alloc] initWithImage:[self iconForChannel:channel]];
    iconView.contentMode = UIViewContentModeScaleAspectFit;
    iconView.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [iconView.widthAnchor constraintEqualToConstant:36],
        [iconView.heightAnchor constraintEqualToConstant:36],
    ]];

    UILabel *nameLabel = [[UILabel alloc] init];
    nameLabel.text = [self nameForChannel:channel];
    nameLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    nameLabel.textColor = [UIColor labelColor];

    UILabel *subtitleLabel = [[UILabel alloc] init];
    subtitleLabel.text = [self subtitleForChannel:channel];
    subtitleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    subtitleLabel.textColor = [UIColor secondaryLabelColor];

    UIStackView *textStack = [[UIStackView alloc] initWithArrangedSubviews:@[nameLabel, subtitleLabel]];
    textStack.axis = UILayoutConstraintAxisVertical;
    textStack.spacing = 3;

    UIImageView *checkView = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"checkmark.circle.fill"]];
    checkView.tag = 1001;
    checkView.tintColor = [self tintColorForChannel:channel];
    checkView.alpha = 0;
    checkView.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [checkView.widthAnchor constraintEqualToConstant:22],
        [checkView.heightAnchor constraintEqualToConstant:22],
    ]];

    UIStackView *content = [[UIStackView alloc] initWithArrangedSubviews:@[
        iconView, textStack, checkView
    ]];
    content.axis = UILayoutConstraintAxisHorizontal;
    content.alignment = UIStackViewAlignmentCenter;
    content.spacing = 12;
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [row addSubview:content];

    [NSLayoutConstraint activateConstraints:@[
        [content.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:14],
        [content.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-14],
        [content.topAnchor constraintEqualToAnchor:row.topAnchor constant:10],
        [content.bottomAnchor constraintEqualToAnchor:row.bottomAnchor constant:-10],
    ]];

    return row;
}

- (void)optionTapped:(UIControl *)sender {
    [self selectChannel:(DHPayChannel)sender.tag];
}

- (void)selectChannel:(DHPayChannel)channel {
    self.selectedChannel = channel;
    self.hasSelection = YES;
    for (UIView *v in self.optionsStack.arrangedSubviews) {
        BOOL selected = v.tag == channel;
        v.layer.borderColor = selected
            ? [self tintColorForChannel:(DHPayChannel)v.tag].CGColor
            : [UIColor separatorColor].CGColor;
        v.layer.borderWidth = selected ? 2 : 1;
        v.backgroundColor = selected ? [self selectedBackgroundColorForChannel:(DHPayChannel)v.tag] : [UIColor systemBackgroundColor];
        UIView *checkView = [v viewWithTag:1001];
        checkView.alpha = selected ? 1 : 0;
    }
    self.confirmButton.enabled = YES;
    self.confirmButton.backgroundColor = [self tintColorForChannel:channel];
}

- (void)confirmTapped {
    if (!self.hasSelection) return;
    self.didConfirm = YES;
    DHPayChannel ch = self.selectedChannel;
    [self dismissViewControllerAnimated:YES completion:^{
        if (self.onConfirm) self.onConfirm(ch);
    }];
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    // 下拉关闭或点遮罩关闭（非确认路径）
    if (!self.didConfirm && self.onCancel) {
        self.onCancel();
        self.onCancel = nil;
    }
}

- (NSString *)nameForChannel:(DHPayChannel)channel {
    return channel == DHPayChannelWeChat ? @"微信支付" : @"支付宝";
}

- (NSString *)subtitleForChannel:(DHPayChannel)channel {
    return channel == DHPayChannelWeChat ? @"推荐已安装微信的用户使用" : @"推荐已安装支付宝的用户使用";
}

- (UIColor *)tintColorForChannel:(DHPayChannel)channel {
    return channel == DHPayChannelWeChat
        ? [UIColor colorWithRed:0.09 green:0.72 blue:0.16 alpha:1.0]
        : [UIColor colorWithRed:0.00 green:0.57 blue:0.91 alpha:1.0];
}

- (UIColor *)selectedBackgroundColorForChannel:(DHPayChannel)channel {
    UIColor *tintColor = [self tintColorForChannel:channel];
    return [tintColor colorWithAlphaComponent:0.08];
}

- (UIImage *)iconForChannel:(DHPayChannel)channel {
    NSString *imageName = channel == DHPayChannelWeChat ? @"dhpay_wechat" : @"dhpay_alipay";
    NSBundle *bundle = [self dhpayResourceBundle];
    UIImage *image = [UIImage imageNamed:imageName inBundle:bundle compatibleWithTraitCollection:nil];
    if (!image) {
        image = [UIImage imageNamed:imageName inBundle:[NSBundle bundleForClass:self.class] compatibleWithTraitCollection:nil];
    }
    if (!image) {
        image = [UIImage imageNamed:imageName];
    }
    return image;
}

- (NSBundle *)dhpayResourceBundle {
    NSBundle *classBundle = [NSBundle bundleForClass:self.class];
    NSURL *resourceURL = [classBundle URLForResource:@"DHPaySDK" withExtension:@"bundle"];
    if (!resourceURL) {
        resourceURL = [[NSBundle mainBundle] URLForResource:@"DHPaySDK" withExtension:@"bundle"];
    }
    if (resourceURL) {
        NSBundle *resourceBundle = [NSBundle bundleWithURL:resourceURL];
        if (resourceBundle) {
            return resourceBundle;
        }
    }
    return classBundle;
}

@end
