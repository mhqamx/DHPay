# DHPaySDK Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把微信支付、支付宝官方 SDK 封装成一个带底部半屏收银台、OC/Swift 双向兼容的 iOS SDK，对外提供「统一收银台入口 + 底层透传」两套 API。

**Architecture:** 门面（`DHPay`）+ 渠道适配器（`DHPayChannelHandler` 协议 + 微信/支付宝两个实现）+ 底部半屏收银台 UI（`DHPayCashierViewController`，基于 iOS 15 `UISheetPresentationController`）。SDK 不碰后端，支付凭据由接入方服务端生成后直接传入。纯逻辑（结果码映射、凭据校验、收银台渠道计算）走 TDD；渠道 handler / UI / 真机拉起走手动验证。

**Tech Stack:** Objective-C，UIKit，CocoaPods 分发，依赖 `WechatOpenSDK-XCFramework`、`AlipaySDK-iOS`，最低 iOS 15.0，XCTest 做纯逻辑单测。

---

## 环境前置（执行者先确认）

执行前确认本机具备（缺失则先安装，不要跳过）：

```bash
xcodebuild -version      # 需要 Xcode（建议 15+）
pod --version            # 需要 CocoaPods，缺则 sudo gem install cocoapods
xcrun simctl list devices available | grep -i iphone   # 至少一个可用 iPhone 模拟器
```

记下一个可用模拟器名（如 `iPhone 16`），后续 `xcodebuild test` 的 `-destination` 用它；下文统一写 `name=iPhone 16`，按本机实际替换。

---

## 文件结构

`pod lib create` 生成标准模板后，最终结构如下：

```
DHPaySDK/
├── DHPaySDK.podspec                      # 库声明 + 依赖 + deployment_target 15.0
├── DHPaySDK/
│   └── Classes/
│       ├── DHPaySDK.h                    # umbrella，对外只导出 Public/*
│       ├── Public/
│       │   ├── DHPayTypes.h              # DHPayChannel / DHPayResultStatus / DHPayCompletion
│       │   ├── DHPayResult.h / .m        # 统一结果对象 + 结果码映射工厂
│       │   ├── DHWeChatCredential.h / .m # 微信凭据 + 校验
│       │   ├── DHAlipayCredential.h / .m # 支付宝凭据 + 校验
│       │   ├── DHPayOrder.h / .m         # 订单容器 + 可用渠道计算
│       │   └── DHPay.h / .m              # 门面
│       ├── Internal/
│       │   ├── DHPayChannelHandler.h     # 渠道适配协议
│       │   ├── DHWeChatPayHandler.h / .m # 封装 WXApi
│       │   └── DHAlipayHandler.h / .m    # 封装 AlipaySDK
│       └── UI/
│           └── DHPayCashierViewController.h / .m  # 底部半屏收银台
├── Example/
│   ├── Podfile
│   ├── DHPaySDK/
│   │   ├── DHViewController.m            # OC 调用示例
│   │   ├── DHSwiftExample.swift          # Swift 调用示例
│   │   └── AppDelegate.m                 # registerWeChat + handleOpenURL 接入
│   └── Tests/
│       ├── DHPayResultTests.m
│       ├── DHCredentialTests.m
│       └── DHPayOrderTests.m
└── README.md
```

设计原则：对外类全部进 `Public/` 并由 umbrella 导出；协议与 handler 进 `Internal/`，不进 umbrella（接入方看不到）；UI 单独目录。每个文件单一职责。

---

## Task 1: 工程骨架

**Files:**
- Create: 整个 `pod lib create` 模板
- Modify: `DHPaySDK.podspec`

- [ ] **Step 1: 用模板生成工程**

在 `/Users/maxiao/Desktop/DHPaySDK` 下，先把已存在的 `docs/` 与 `.git` 临时保留（pod lib create 会创建到子目录，避免冲突）。在临时目录生成再合并：

```bash
cd /tmp && rm -rf DHPaySDK && pod lib create DHPaySDK
```

交互式回答：
- What platform? → `iOS`
- What language? → `ObjC`
- Would you like to include a demo application? → `Yes`
- Which testing frameworks? → `None`（只用 XCTest，不引 Quick/Nimble）
- Would you like to do view based testing? → `No`
- What is your class prefix? → `DH`

- [ ] **Step 2: 合并模板进当前仓库**

把生成内容复制进项目（保留现有 docs 与 git 历史）：

```bash
cd /tmp/DHPaySDK && rsync -a --exclude='.git' ./ /Users/maxiao/Desktop/DHPaySDK/
cd /Users/maxiao/Desktop/DHPaySDK
```

- [ ] **Step 3: 改写 podspec**

把 `DHPaySDK.podspec` 的关键字段改为（其余 author/summary 等保持模板默认即可）：

```ruby
s.ios.deployment_target = '15.0'
s.source_files = 'DHPaySDK/Classes/**/*'
s.public_header_files = 'DHPaySDK/Classes/Public/**/*.h', 'DHPaySDK/Classes/DHPaySDK.h'
s.requires_arc = true
s.frameworks = 'UIKit', 'Foundation'

s.dependency 'WechatOpenSDK-XCFramework'
s.dependency 'AlipaySDK-iOS'
```

同时把 `Example/Podfile` 里的 platform 改为：`platform :ios, '15.0'`。

- [ ] **Step 4: 建立目录结构**

```bash
cd /Users/maxiao/Desktop/DHPaySDK/DHPaySDK/Classes
rm -f DHPaySDK.m ReplaceMe.m 2>/dev/null
mkdir -p Public Internal UI
```

- [ ] **Step 5: 写 umbrella header**

`DHPaySDK/Classes/DHPaySDK.h`：

```objc
#import <Foundation/Foundation.h>

FOUNDATION_EXPORT double DHPaySDKVersionNumber;
FOUNDATION_EXPORT const unsigned char DHPaySDKVersionString[];

#import "DHPayTypes.h"
#import "DHPayResult.h"
#import "DHWeChatCredential.h"
#import "DHAlipayCredential.h"
#import "DHPayOrder.h"
#import "DHPay.h"
```

注：此时被导入的头文件尚未创建，先放占位空头文件让工程能编译——为每个 Public 头建立最小空壳：

```bash
cd /Users/maxiao/Desktop/DHPaySDK/DHPaySDK/Classes/Public
for f in DHPayTypes DHPayResult DHWeChatCredential DHAlipayCredential DHPayOrder DHPay; do
  printf '#import <Foundation/Foundation.h>\n' > "$f.h"
done
```

- [ ] **Step 6: 安装依赖并验证编译**

```bash
cd /Users/maxiao/Desktop/DHPaySDK/Example && pod install
xcodebuild build -workspace DHPaySDK.xcworkspace -scheme DHPaySDK-Example \
  -destination 'platform=iOS Simulator,name=iPhone 16' | tail -5
```

Expected: `** BUILD SUCCEEDED **`。若 pod 找不到，先 `pod repo update`。

- [ ] **Step 7: Commit**

```bash
cd /Users/maxiao/Desktop/DHPaySDK
printf 'Pods/\n*.xcuserstate\nxcuserdata/\n.DS_Store\n' >> .gitignore
git add -A
git commit -m "chore: DHPaySDK 工程骨架与依赖"
```

---

## Task 2: 公共类型 + DHPayResult（TDD）

**Files:**
- Create: `DHPaySDK/Classes/Public/DHPayTypes.h`
- Create: `DHPaySDK/Classes/Public/DHPayResult.h` / `.m`
- Test: `Example/Tests/DHPayResultTests.m`

- [ ] **Step 1: 写公共类型头**

覆盖 `DHPayTypes.h`：

```objc
#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, DHPayChannel) {
    DHPayChannelWeChat = 0,
    DHPayChannelAlipay = 1,
};

typedef NS_ENUM(NSInteger, DHPayResultStatus) {
    DHPayResultStatusSuccess = 0,
    DHPayResultStatusFailure = 1,
    DHPayResultStatusCancel  = 2,
};

@class DHPayResult;
typedef void (^DHPayCompletion)(DHPayResult * _Nonnull result);
```

- [ ] **Step 2: 写失败测试**

`Example/Tests/DHPayResultTests.m`：

```objc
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

@end
```

- [ ] **Step 3: 运行测试，确认失败**

```bash
cd /Users/maxiao/Desktop/DHPaySDK/Example
xcodebuild test -workspace DHPaySDK.xcworkspace -scheme DHPaySDK-Example \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:Tests/DHPayResultTests | tail -20
```

Expected: 编译失败 / FAIL（`DHPayResult` 未定义）。

- [ ] **Step 4: 写 DHPayResult 头**

`DHPayResult.h`：

```objc
#import <Foundation/Foundation.h>
#import "DHPayTypes.h"

NS_ASSUME_NONNULL_BEGIN

@interface DHPayResult : NSObject

@property (nonatomic, assign, readonly) DHPayResultStatus status;
@property (nonatomic, assign, readonly) DHPayChannel channel;
@property (nonatomic, copy, readonly, nullable) NSString *message;
@property (nonatomic, copy, readonly, nullable) NSString *rawCode;

+ (instancetype)resultWithStatus:(DHPayResultStatus)status
                         channel:(DHPayChannel)channel
                         message:(nullable NSString *)message
                         rawCode:(nullable NSString *)rawCode;

+ (instancetype)resultFromWeChatErrCode:(int)errCode NS_SWIFT_NAME(fromWeChat(errCode:));
+ (instancetype)resultFromAlipayResultStatus:(nullable NSString *)resultStatus NS_SWIFT_NAME(fromAlipay(resultStatus:));

@end

NS_ASSUME_NONNULL_END
```

- [ ] **Step 5: 写 DHPayResult 实现**

`DHPayResult.m`：

```objc
#import "DHPayResult.h"

@interface DHPayResult ()
@property (nonatomic, assign) DHPayResultStatus status;
@property (nonatomic, assign) DHPayChannel channel;
@property (nonatomic, copy, nullable) NSString *message;
@property (nonatomic, copy, nullable) NSString *rawCode;
@end

@implementation DHPayResult

+ (instancetype)resultWithStatus:(DHPayResultStatus)status
                         channel:(DHPayChannel)channel
                         message:(NSString *)message
                         rawCode:(NSString *)rawCode {
    DHPayResult *r = [[self alloc] init];
    r.status = status;
    r.channel = channel;
    r.message = message;
    r.rawCode = rawCode;
    return r;
}

+ (instancetype)resultFromWeChatErrCode:(int)errCode {
    NSString *raw = [@(errCode) stringValue];
    switch (errCode) {
        case 0:  return [self resultWithStatus:DHPayResultStatusSuccess channel:DHPayChannelWeChat message:nil rawCode:raw];
        case -2: return [self resultWithStatus:DHPayResultStatusCancel  channel:DHPayChannelWeChat message:@"用户取消支付" rawCode:raw];
        default: return [self resultWithStatus:DHPayResultStatusFailure channel:DHPayChannelWeChat message:@"微信支付失败" rawCode:raw];
    }
}

+ (instancetype)resultFromAlipayResultStatus:(NSString *)resultStatus {
    NSString *raw = resultStatus ?: @"";
    if ([resultStatus isEqualToString:@"9000"]) {
        return [self resultWithStatus:DHPayResultStatusSuccess channel:DHPayChannelAlipay message:nil rawCode:raw];
    }
    if ([resultStatus isEqualToString:@"6001"]) {
        return [self resultWithStatus:DHPayResultStatusCancel channel:DHPayChannelAlipay message:@"用户取消支付" rawCode:raw];
    }
    return [self resultWithStatus:DHPayResultStatusFailure channel:DHPayChannelAlipay message:@"支付宝支付失败" rawCode:raw];
}

@end
```

- [ ] **Step 6: 运行测试，确认通过**

```bash
cd /Users/maxiao/Desktop/DHPaySDK/Example
xcodebuild test -workspace DHPaySDK.xcworkspace -scheme DHPaySDK-Example \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:Tests/DHPayResultTests | tail -20
```

Expected: `** TEST SUCCEEDED **`，6 个用例全过。

- [ ] **Step 7: Commit**

```bash
cd /Users/maxiao/Desktop/DHPaySDK
git add -A && git commit -m "feat: DHPayResult 与结果码映射"
```

---

## Task 3: 凭据模型（TDD）

**Files:**
- Create: `DHPaySDK/Classes/Public/DHWeChatCredential.h` / `.m`
- Create: `DHPaySDK/Classes/Public/DHAlipayCredential.h` / `.m`
- Test: `Example/Tests/DHCredentialTests.m`

- [ ] **Step 1: 写失败测试**

`Example/Tests/DHCredentialTests.m`：

```objc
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
```

- [ ] **Step 2: 运行测试，确认失败**

```bash
cd /Users/maxiao/Desktop/DHPaySDK/Example
xcodebuild test -workspace DHPaySDK.xcworkspace -scheme DHPaySDK-Example \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:Tests/DHCredentialTests | tail -20
```

Expected: 编译失败（凭据类未定义）。

- [ ] **Step 3: 写微信凭据**

`DHWeChatCredential.h`：

```objc
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface DHWeChatCredential : NSObject

@property (nonatomic, copy, readonly) NSString *partnerId;
@property (nonatomic, copy, readonly) NSString *prepayId;
@property (nonatomic, copy, readonly) NSString *nonceStr;
@property (nonatomic, copy, readonly) NSString *timeStamp;
@property (nonatomic, copy, readonly) NSString *package;
@property (nonatomic, copy, readonly) NSString *sign;

- (instancetype)initWithPartnerId:(NSString *)partnerId
                         prepayId:(NSString *)prepayId
                         nonceStr:(NSString *)nonceStr
                        timeStamp:(NSString *)timeStamp
                          package:(NSString *)package
                             sign:(NSString *)sign NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@property (nonatomic, assign, readonly) BOOL isValid;

@end

NS_ASSUME_NONNULL_END
```

`DHWeChatCredential.m`：

```objc
#import "DHWeChatCredential.h"

@implementation DHWeChatCredential

- (instancetype)initWithPartnerId:(NSString *)partnerId
                         prepayId:(NSString *)prepayId
                         nonceStr:(NSString *)nonceStr
                        timeStamp:(NSString *)timeStamp
                          package:(NSString *)package
                             sign:(NSString *)sign {
    if (self = [super init]) {
        _partnerId = [partnerId copy];
        _prepayId = [prepayId copy];
        _nonceStr = [nonceStr copy];
        _timeStamp = [timeStamp copy];
        _package = [package copy];
        _sign = [sign copy];
    }
    return self;
}

- (BOOL)isValid {
    NSArray<NSString *> *fields = @[_partnerId, _prepayId, _nonceStr, _timeStamp, _package, _sign];
    for (NSString *f in fields) {
        if (f.length == 0) return NO;
    }
    return YES;
}

@end
```

- [ ] **Step 4: 写支付宝凭据**

`DHAlipayCredential.h`：

```objc
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface DHAlipayCredential : NSObject

@property (nonatomic, copy, readonly) NSString *orderString;

- (instancetype)initWithOrderString:(NSString *)orderString NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@property (nonatomic, assign, readonly) BOOL isValid;

@end

NS_ASSUME_NONNULL_END
```

`DHAlipayCredential.m`：

```objc
#import "DHAlipayCredential.h"

@implementation DHAlipayCredential

- (instancetype)initWithOrderString:(NSString *)orderString {
    if (self = [super init]) {
        _orderString = [orderString copy];
    }
    return self;
}

- (BOOL)isValid {
    return _orderString.length > 0;
}

@end
```

- [ ] **Step 5: 运行测试，确认通过**

```bash
cd /Users/maxiao/Desktop/DHPaySDK/Example
xcodebuild test -workspace DHPaySDK.xcworkspace -scheme DHPaySDK-Example \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:Tests/DHCredentialTests | tail -20
```

Expected: `** TEST SUCCEEDED **`，4 个用例全过。

- [ ] **Step 6: Commit**

```bash
cd /Users/maxiao/Desktop/DHPaySDK
git add -A && git commit -m "feat: 微信/支付宝凭据模型与校验"
```

---

## Task 4: DHPayOrder + 可用渠道计算（TDD）

**Files:**
- Create: `DHPaySDK/Classes/Public/DHPayOrder.h` / `.m`
- Test: `Example/Tests/DHPayOrderTests.m`

设计：可用渠道计算抽成纯函数，安装状态由参数注入（不直接查 WXApi），便于单测。

- [ ] **Step 1: 写失败测试**

`Example/Tests/DHPayOrderTests.m`：

```objc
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
```

- [ ] **Step 2: 运行测试，确认失败**

```bash
cd /Users/maxiao/Desktop/DHPaySDK/Example
xcodebuild test -workspace DHPaySDK.xcworkspace -scheme DHPaySDK-Example \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:Tests/DHPayOrderTests | tail -20
```

Expected: 编译失败（`DHPayOrder` 未定义）。

- [ ] **Step 3: 写 DHPayOrder 头**

`DHPayOrder.h`：

```objc
#import <Foundation/Foundation.h>
#import "DHPayTypes.h"
#import "DHWeChatCredential.h"
#import "DHAlipayCredential.h"

NS_ASSUME_NONNULL_BEGIN

@interface DHPayOrder : NSObject

@property (nonatomic, copy, nullable) NSString *displayTitle;
@property (nonatomic, copy, nullable) NSString *displayAmount;
@property (nonatomic, strong, nullable) DHWeChatCredential *wechatCredential;
@property (nonatomic, strong, nullable) DHAlipayCredential *alipayCredential;

/// 返回应在收银台显示的渠道（有有效凭据且对应 App 已安装），顺序：微信、支付宝。
/// 元素为装箱的 DHPayChannel。
- (NSArray<NSNumber *> *)availableChannelsWithWeChatInstalled:(BOOL)wechatInstalled
                                             alipayInstalled:(BOOL)alipayInstalled;

@end

NS_ASSUME_NONNULL_END
```

- [ ] **Step 4: 写 DHPayOrder 实现**

`DHPayOrder.m`：

```objc
#import "DHPayOrder.h"

@implementation DHPayOrder

- (NSArray<NSNumber *> *)availableChannelsWithWeChatInstalled:(BOOL)wechatInstalled
                                             alipayInstalled:(BOOL)alipayInstalled {
    NSMutableArray<NSNumber *> *result = [NSMutableArray array];
    if (wechatInstalled && self.wechatCredential.isValid) {
        [result addObject:@(DHPayChannelWeChat)];
    }
    if (alipayInstalled && self.alipayCredential.isValid) {
        [result addObject:@(DHPayChannelAlipay)];
    }
    return [result copy];
}

@end
```

- [ ] **Step 5: 运行测试，确认通过**

```bash
cd /Users/maxiao/Desktop/DHPaySDK/Example
xcodebuild test -workspace DHPaySDK.xcworkspace -scheme DHPaySDK-Example \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:Tests/DHPayOrderTests | tail -20
```

Expected: `** TEST SUCCEEDED **`，4 个用例全过。

- [ ] **Step 6: 全量回归 + Commit**

```bash
cd /Users/maxiao/Desktop/DHPaySDK/Example
xcodebuild test -workspace DHPaySDK.xcworkspace -scheme DHPaySDK-Example \
  -destination 'platform=iOS Simulator,name=iPhone 16' | tail -5
cd /Users/maxiao/Desktop/DHPaySDK
git add -A && git commit -m "feat: DHPayOrder 与可用渠道计算"
```

---

## Task 5: 渠道协议 + 微信 handler

依赖 `WXApi`，难以单测，采用「编译通过 + 后续 Demo 真机验证」。

**Files:**
- Create: `DHPaySDK/Classes/Internal/DHPayChannelHandler.h`
- Create: `DHPaySDK/Classes/Internal/DHWeChatPayHandler.h` / `.m`

- [ ] **Step 1: 写渠道协议**

`DHPayChannelHandler.h`：

```objc
#import <Foundation/Foundation.h>
#import "DHPayTypes.h"

NS_ASSUME_NONNULL_BEGIN

@protocol DHPayChannelHandler <NSObject>
- (DHPayChannel)channel;
- (BOOL)isAvailable;
/// credential 为对应渠道的凭据对象（DHWeChatCredential / DHAlipayCredential）。
- (void)payWithCredential:(id)credential completion:(DHPayCompletion)completion;
- (BOOL)handleOpenURL:(NSURL *)url;
@end

NS_ASSUME_NONNULL_END
```

- [ ] **Step 2: 写微信 handler 头**

`DHWeChatPayHandler.h`：

```objc
#import <Foundation/Foundation.h>
#import "DHPayChannelHandler.h"

NS_ASSUME_NONNULL_BEGIN

@interface DHWeChatPayHandler : NSObject <DHPayChannelHandler>
- (void)registerAppId:(NSString *)appId universalLink:(NSString *)universalLink;
@end

NS_ASSUME_NONNULL_END
```

- [ ] **Step 3: 写微信 handler 实现**

`DHWeChatPayHandler.m`（封装 WXApi，实现 WXApiDelegate.onResp 收支付结果）：

```objc
#import "DHWeChatPayHandler.h"
#import "DHWeChatCredential.h"
#import "DHPayResult.h"
#import "WXApi.h"

@interface DHWeChatPayHandler () <WXApiDelegate>
@property (nonatomic, copy, nullable) DHPayCompletion pendingCompletion;
@end

@implementation DHWeChatPayHandler

- (DHPayChannel)channel { return DHPayChannelWeChat; }

- (void)registerAppId:(NSString *)appId universalLink:(NSString *)universalLink {
    [WXApi registerApp:appId universalLink:universalLink];
}

- (BOOL)isAvailable { return [WXApi isWXAppInstalled]; }

- (void)payWithCredential:(id)credential completion:(DHPayCompletion)completion {
    if (![credential isKindOfClass:[DHWeChatCredential class]] ||
        ![(DHWeChatCredential *)credential isValid]) {
        completion([DHPayResult resultWithStatus:DHPayResultStatusFailure
                                         channel:DHPayChannelWeChat
                                         message:@"微信支付参数无效"
                                         rawCode:nil]);
        return;
    }
    if (![self isAvailable]) {
        completion([DHPayResult resultWithStatus:DHPayResultStatusFailure
                                         channel:DHPayChannelWeChat
                                         message:@"未安装微信"
                                         rawCode:nil]);
        return;
    }
    DHWeChatCredential *c = credential;
    self.pendingCompletion = completion;

    PayReq *req = [[PayReq alloc] init];
    req.partnerId = c.partnerId;
    req.prepayId = c.prepayId;
    req.nonceStr = c.nonceStr;
    req.timeStamp = (UInt32)c.timeStamp.longLongValue;
    req.package = c.package;
    req.sign = c.sign;
    [WXApi sendReq:req completion:nil];
}

- (BOOL)handleOpenURL:(NSURL *)url {
    return [WXApi handleOpenURL:url delegate:self];
}

#pragma mark - WXApiDelegate

- (void)onResp:(BaseResp *)resp {
    if (![resp isKindOfClass:[PayResp class]]) return;
    DHPayCompletion completion = self.pendingCompletion;
    self.pendingCompletion = nil;
    if (completion) {
        completion([DHPayResult resultFromWeChatErrCode:resp.errCode]);
    }
}

@end
```

- [ ] **Step 4: 验证编译**

```bash
cd /Users/maxiao/Desktop/DHPaySDK/Example
xcodebuild build -workspace DHPaySDK.xcworkspace -scheme DHPaySDK-Example \
  -destination 'platform=iOS Simulator,name=iPhone 16' | tail -5
```

Expected: `** BUILD SUCCEEDED **`。若报 `WXApi.h` 找不到，确认 podspec 已依赖 `WechatOpenSDK-XCFramework` 并重跑 `pod install`。

- [ ] **Step 5: Commit**

```bash
cd /Users/maxiao/Desktop/DHPaySDK
git add -A && git commit -m "feat: 渠道协议与微信支付 handler"
```

---

## Task 6: 支付宝 handler

**Files:**
- Create: `DHPaySDK/Classes/Internal/DHAlipayHandler.h` / `.m`

- [ ] **Step 1: 写支付宝 handler 头**

`DHAlipayHandler.h`：

```objc
#import <Foundation/Foundation.h>
#import "DHPayChannelHandler.h"

NS_ASSUME_NONNULL_BEGIN

@interface DHAlipayHandler : NSObject <DHPayChannelHandler>
@end

NS_ASSUME_NONNULL_END
```

- [ ] **Step 2: 写支付宝 handler 实现**

`DHAlipayHandler.m`。回跳 scheme 从主 bundle 的 URL Types 自动读取，避免额外配置 API。支付宝 App 内支付走 callback；从支付宝跳回走 `processOrderWithPaymentResult:`（在 handleOpenURL 调）。

```objc
#import "DHAlipayHandler.h"
#import "DHAlipayCredential.h"
#import "DHPayResult.h"
#import <AlipaySDK/AlipaySDK.h>

@interface DHAlipayHandler ()
@property (nonatomic, copy, nullable) DHPayCompletion pendingCompletion;
@end

@implementation DHAlipayHandler

- (DHPayChannel)channel { return DHPayChannelAlipay; }

- (BOOL)isAvailable {
    // 支付宝支持 H5 兜底，这里以是否安装支付宝 App 作为收银台可用判断
    NSURL *url = [NSURL URLWithString:@"alipay://"];
    return [[UIApplication sharedApplication] canOpenURL:url];
}

- (NSString *)callbackScheme {
    NSArray *types = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleURLTypes"];
    for (NSDictionary *type in types) {
        NSArray<NSString *> *schemes = type[@"CFBundleURLSchemes"];
        for (NSString *scheme in schemes) {
            if ([scheme hasPrefix:@"ap"] || [scheme containsString:@"alipay"]) {
                return scheme;
            }
        }
    }
    // 兜底取第一个 scheme
    NSArray<NSString *> *first = [types.firstObject objectForKey:@"CFBundleURLSchemes"];
    return first.firstObject ?: @"";
}

- (void)payWithCredential:(id)credential completion:(DHPayCompletion)completion {
    if (![credential isKindOfClass:[DHAlipayCredential class]] ||
        ![(DHAlipayCredential *)credential isValid]) {
        completion([DHPayResult resultWithStatus:DHPayResultStatusFailure
                                         channel:DHPayChannelAlipay
                                         message:@"支付宝支付参数无效"
                                         rawCode:nil]);
        return;
    }
    DHAlipayCredential *c = credential;
    self.pendingCompletion = completion;

    __weak typeof(self) weakSelf = self;
    [[AlipaySDK defaultService] payOrder:c.orderString
                             fromScheme:[self callbackScheme]
                               callback:^(NSDictionary *resultDic) {
        // App 内同步结果回调
        [weakSelf finishWithResultDic:resultDic];
    }];
}

- (BOOL)handleOpenURL:(NSURL *)url {
    if (self.pendingCompletion == nil) return NO;
    __weak typeof(self) weakSelf = self;
    [[AlipaySDK defaultService] processOrderWithPaymentResult:url
                                              standbyCallback:^(NSDictionary *resultDic) {
        [weakSelf finishWithResultDic:resultDic];
    }];
    return YES;
}

- (void)finishWithResultDic:(NSDictionary *)resultDic {
    DHPayCompletion completion = self.pendingCompletion;
    self.pendingCompletion = nil;
    if (!completion) return;
    NSString *status = [resultDic[@"resultStatus"] description];
    completion([DHPayResult resultFromAlipayResultStatus:status]);
}

@end
```

> 注：`#import <UIKit/UIKit.h>` 已经由 umbrella/预编译头引入；若编译报 `UIApplication` 未声明，在文件顶部补 `#import <UIKit/UIKit.h>`。

- [ ] **Step 3: 验证编译**

```bash
cd /Users/maxiao/Desktop/DHPaySDK/Example
xcodebuild build -workspace DHPaySDK.xcworkspace -scheme DHPaySDK-Example \
  -destination 'platform=iOS Simulator,name=iPhone 16' | tail -5
```

Expected: `** BUILD SUCCEEDED **`。

- [ ] **Step 4: Commit**

```bash
cd /Users/maxiao/Desktop/DHPaySDK
git add -A && git commit -m "feat: 支付宝支付 handler"
```

---

## Task 7: 底部半屏收银台 UI

用 iOS 15 `UISheetPresentationController` 的 `.medium()` detent 实现底部半屏。

**Files:**
- Create: `DHPaySDK/Classes/UI/DHPayCashierViewController.h` / `.m`

- [ ] **Step 1: 写收银台头**

`DHPayCashierViewController.h`：

```objc
#import <UIKit/UIKit.h>
#import "DHPayTypes.h"

NS_ASSUME_NONNULL_BEGIN

@interface DHPayCashierViewController : UIViewController

@property (nonatomic, copy, nullable) NSString *titleText;
@property (nonatomic, copy, nullable) NSString *amountText;
/// 装箱的 DHPayChannel 列表，决定显示哪些渠道
@property (nonatomic, copy) NSArray<NSNumber *> *channels;
/// 用户点「确认支付」后回调选中的渠道
@property (nonatomic, copy, nullable) void (^onConfirm)(DHPayChannel channel);
/// 用户关闭收银台（未支付）回调
@property (nonatomic, copy, nullable) void (^onCancel)(void);

@end

NS_ASSUME_NONNULL_END
```

- [ ] **Step 2: 写收银台实现**

`DHPayCashierViewController.m`：

```objc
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
```

- [ ] **Step 3: 验证编译**

```bash
cd /Users/maxiao/Desktop/DHPaySDK/Example
xcodebuild build -workspace DHPaySDK.xcworkspace -scheme DHPaySDK-Example \
  -destination 'platform=iOS Simulator,name=iPhone 16' | tail -5
```

Expected: `** BUILD SUCCEEDED **`。

- [ ] **Step 4: Commit**

```bash
cd /Users/maxiao/Desktop/DHPaySDK
git add -A && git commit -m "feat: 底部半屏收银台 UI"
```

---

## Task 8: DHPay 门面

串联收银台、handler、回调。

**Files:**
- Create: `DHPaySDK/Classes/Public/DHPay.h` / `.m`

- [ ] **Step 1: 写门面头**

覆盖 `DHPay.h`：

```objc
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "DHPayTypes.h"
#import "DHPayResult.h"
#import "DHPayOrder.h"

NS_ASSUME_NONNULL_BEGIN

@interface DHPay : NSObject

+ (void)registerWeChatAppId:(NSString *)appId universalLink:(NSString *)universalLink
    NS_SWIFT_NAME(registerWeChat(appId:universalLink:));

/// 收银台支付：弹出底部半屏，用户选渠道
+ (void)payWithOrder:(DHPayOrder *)order
   fromViewController:(UIViewController *)vc
           completion:(DHPayCompletion)completion
    NS_SWIFT_NAME(pay(order:from:completion:));

/// 底层透传支付：直接指定渠道，不弹收银台。credential 传对应渠道凭据对象。
+ (void)payWithChannel:(DHPayChannel)channel
            credential:(id)credential
            completion:(DHPayCompletion)completion
    NS_SWIFT_NAME(pay(channel:credential:completion:));

/// 在 AppDelegate openURL / SceneDelegate 中调用
+ (BOOL)handleOpenURL:(NSURL *)url NS_SWIFT_NAME(handleOpenURL(_:));

@end

NS_ASSUME_NONNULL_END
```

- [ ] **Step 2: 写门面实现**

`DHPay.m`：

```objc
#import "DHPay.h"
#import "DHPayChannelHandler.h"
#import "DHWeChatPayHandler.h"
#import "DHAlipayHandler.h"
#import "DHPayCashierViewController.h"

@interface DHPayManager : NSObject
@property (nonatomic, strong) DHWeChatPayHandler *wechatHandler;
@property (nonatomic, strong) DHAlipayHandler *alipayHandler;
@property (nonatomic, strong, nullable) id<DHPayChannelHandler> activeHandler;
@end

@implementation DHPayManager

+ (instancetype)shared {
    static DHPayManager *m;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        m = [[DHPayManager alloc] init];
        m.wechatHandler = [[DHWeChatPayHandler alloc] init];
        m.alipayHandler = [[DHAlipayHandler alloc] init];
    });
    return m;
}

- (id<DHPayChannelHandler>)handlerForChannel:(DHPayChannel)channel {
    return channel == DHPayChannelWeChat ? self.wechatHandler : self.alipayHandler;
}

@end


@implementation DHPay

+ (void)registerWeChatAppId:(NSString *)appId universalLink:(NSString *)universalLink {
    [[DHPayManager shared].wechatHandler registerAppId:appId universalLink:universalLink];
}

+ (void)payWithOrder:(DHPayOrder *)order
   fromViewController:(UIViewController *)vc
           completion:(DHPayCompletion)completion {
    DHPayManager *mgr = [DHPayManager shared];
    BOOL wechatInstalled = [mgr.wechatHandler isAvailable];
    BOOL alipayInstalled = [mgr.alipayHandler isAvailable];
    NSArray<NSNumber *> *channels = [order availableChannelsWithWeChatInstalled:wechatInstalled
                                                              alipayInstalled:alipayInstalled];
    if (channels.count == 0) {
        completion([DHPayResult resultWithStatus:DHPayResultStatusFailure
                                         channel:DHPayChannelWeChat
                                         message:@"无可用支付渠道（未安装对应 App 或凭据缺失）"
                                         rawCode:nil]);
        return;
    }

    DHPayCashierViewController *cashier = [[DHPayCashierViewController alloc] init];
    cashier.titleText = order.displayTitle;
    cashier.amountText = order.displayAmount;
    cashier.channels = channels;
    cashier.modalPresentationStyle = UIModalPresentationPageSheet;

    __block BOOL paid = NO;
    cashier.onConfirm = ^(DHPayChannel channel) {
        paid = YES;
        id credential = (channel == DHPayChannelWeChat) ? order.wechatCredential : order.alipayCredential;
        [self payWithChannel:channel credential:credential completion:completion];
    };
    cashier.onCancel = ^{
        if (!paid) {
            completion([DHPayResult resultWithStatus:DHPayResultStatusCancel
                                             channel:[channels.firstObject integerValue]
                                             message:@"用户关闭收银台"
                                             rawCode:nil]);
        }
    };
    [vc presentViewController:cashier animated:YES completion:nil];
}

+ (void)payWithChannel:(DHPayChannel)channel
            credential:(id)credential
            completion:(DHPayCompletion)completion {
    DHPayManager *mgr = [DHPayManager shared];
    id<DHPayChannelHandler> handler = [mgr handlerForChannel:channel];
    mgr.activeHandler = handler;
    [handler payWithCredential:credential completion:^(DHPayResult *result) {
        mgr.activeHandler = nil;
        if (completion) completion(result);
    }];
}

+ (BOOL)handleOpenURL:(NSURL *)url {
    DHPayManager *mgr = [DHPayManager shared];
    if (mgr.activeHandler && [mgr.activeHandler handleOpenURL:url]) {
        return YES;
    }
    // 无活跃 handler 时，尝试两个 handler（兜底）
    if ([mgr.wechatHandler handleOpenURL:url]) return YES;
    if ([mgr.alipayHandler handleOpenURL:url]) return YES;
    return NO;
}

@end
```

- [ ] **Step 3: 验证编译 + 全量测试回归**

```bash
cd /Users/maxiao/Desktop/DHPaySDK/Example
xcodebuild test -workspace DHPaySDK.xcworkspace -scheme DHPaySDK-Example \
  -destination 'platform=iOS Simulator,name=iPhone 16' | tail -8
```

Expected: `** TEST SUCCEEDED **`，全部纯逻辑用例通过，工程编译成功。

- [ ] **Step 4: Commit**

```bash
cd /Users/maxiao/Desktop/DHPaySDK
git add -A && git commit -m "feat: DHPay 门面串联收银台与渠道分发"
```

---

## Task 9: Demo（OC + Swift）+ README

**Files:**
- Modify: `Example/DHPaySDK/AppDelegate.m`
- Modify: `Example/DHPaySDK/DHViewController.m`
- Create: `Example/DHPaySDK/DHSwiftExample.swift`
- Create: `README.md`

- [ ] **Step 1: AppDelegate 接入回调**

在 `Example/DHPaySDK/AppDelegate.m` 中 `#import <DHPaySDK/DHPaySDK.h>`，在 `didFinishLaunching` 注册微信（用占位 appid，真机测试时替换），并实现 openURL 转发：

```objc
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [DHPay registerWeChatAppId:@"wxYOUR_APPID" universalLink:@"https://your.domain/app/"];
    return YES;
}

- (BOOL)application:(UIApplication *)app openURL:(NSURL *)url
            options:(NSDictionary<UIApplicationOpenURLOptionsKey,id> *)options {
    return [DHPay handleOpenURL:url];
}

// 微信 Universal Link 回调
- (BOOL)application:(UIApplication *)application
continueUserActivity:(NSUserActivity *)userActivity
 restorationHandler:(void (^)(NSArray<id<UIUserActivityRestoring>> *))restorationHandler {
    return [DHPay handleOpenURL:userActivity.webpageURL];
}
```

- [ ] **Step 2: OC 调用示例**

在 `Example/DHPaySDK/DHViewController.m` 的某个按钮事件中：

```objc
#import <DHPaySDK/DHPaySDK.h>

- (void)payTapped {
    DHPayOrder *order = [[DHPayOrder alloc] init];
    order.displayTitle = @"测试商品";
    order.displayAmount = @"¥0.01";
    order.wechatCredential = [[DHWeChatCredential alloc] initWithPartnerId:@"PARTNER"
        prepayId:@"PREPAY" nonceStr:@"NONCE" timeStamp:@"1700000000"
        package:@"Sign=WXPay" sign:@"SIGN"];
    order.alipayCredential = [[DHAlipayCredential alloc] initWithOrderString:@"ALIPAY_ORDER_STRING"];

    [DHPay payWithOrder:order fromViewController:self completion:^(DHPayResult *result) {
        NSLog(@"OC 支付结果 status=%ld channel=%ld raw=%@",
              (long)result.status, (long)result.channel, result.rawCode);
    }];
}
```

- [ ] **Step 3: Swift 调用示例**

创建 `Example/DHPaySDK/DHSwiftExample.swift`（首次添加 Swift 文件时 Xcode 会提示创建 bridging header，选「创建」；CocoaPods 模块化后 `import DHPaySDK` 即可，无需桥接头也能用）：

```swift
import UIKit
import DHPaySDK

@objc class DHSwiftExample: NSObject {
    @objc func pay(from vc: UIViewController) {
        let order = DHPayOrder()
        order.displayTitle = "测试商品"
        order.displayAmount = "¥0.01"
        order.wechatCredential = DHWeChatCredential(
            partnerId: "PARTNER", prepayId: "PREPAY", nonceStr: "NONCE",
            timeStamp: "1700000000", package: "Sign=WXPay", sign: "SIGN")
        order.alipayCredential = DHAlipayCredential(orderString: "ALIPAY_ORDER_STRING")

        DHPay.pay(order: order, from: vc) { result in
            print("Swift 支付结果 status=\(result.status.rawValue) channel=\(result.channel.rawValue) raw=\(result.rawCode ?? "")")
        }

        // 底层透传示例
        DHPay.pay(channel: .alipay,
                  credential: DHAlipayCredential(orderString: "ALIPAY_ORDER_STRING")) { _ in }
    }
}
```

- [ ] **Step 4: 验证编译（OC + Swift 双向兼容的实测）**

```bash
cd /Users/maxiao/Desktop/DHPaySDK/Example
xcodebuild build -workspace DHPaySDK.xcworkspace -scheme DHPaySDK-Example \
  -destination 'platform=iOS Simulator,name=iPhone 16' | tail -5
```

Expected: `** BUILD SUCCEEDED **`，证明同一 SDK 被 OC 与 Swift 同时调用、均编译通过。

- [ ] **Step 5: 写 README**

`README.md`：

```markdown
# DHPaySDK

封装微信支付、支付宝官方 SDK 的 iOS 收银台 SDK。最低 iOS 15.0，OC/Swift 通用。

## 安装

\`\`\`ruby
pod 'DHPaySDK'
\`\`\`

## 配置（Info.plist）

- `LSApplicationQueriesSchemes` 添加：`weixin`、`weixinULAPI`、`alipay`、`alipays`
- URL Types 添加：微信 AppID（如 `wxXXXX`）、你的支付宝回跳 scheme（如 `ap2021XXXX` 或自定义）
- 微信需配置 Universal Links 关联域名

## 使用

App 启动时注册微信，并转发回调（见 Example/AppDelegate）。

收银台支付：

\`\`\`swift
let order = DHPayOrder()
order.displayTitle = "商品名"
order.displayAmount = "¥0.01"
order.wechatCredential = DHWeChatCredential(partnerId:..., prepayId:..., nonceStr:..., timeStamp:..., package:"Sign=WXPay", sign:...)
order.alipayCredential = DHAlipayCredential(orderString: "服务端签好的订单串")
DHPay.pay(order: order, from: self) { result in /* ... */ }
\`\`\`

凭据由**接入方服务端**调用微信/支付宝下单接口生成，SDK 不请求任何后端。

## 重要

客户端返回的结果仅供 UI 跳转参考，**最终支付结果以你服务端的异步通知/查单为准**。
```

- [ ] **Step 6: Commit**

```bash
cd /Users/maxiao/Desktop/DHPaySDK
git add -A && git commit -m "docs: Demo 示例(OC+Swift) 与 README"
```

---

## Task 10: 手动测试清单

**Files:**
- Create: `docs/manual-test-checklist.md`

- [ ] **Step 1: 写清单**

`docs/manual-test-checklist.md`：

```markdown
# DHPaySDK 手动测试清单

前置：真机（模拟器无微信/支付宝 App），Example 中替换为真实微信 AppID/UniversalLink、真实商户服务端生成的凭据。

## 收银台
- [ ] 传两渠道凭据 → 收银台显示微信+支付宝两项
- [ ] 仅传支付宝凭据 → 只显示支付宝
- [ ] 未装微信 → 微信项不出现
- [ ] 下拉/点遮罩关闭 → completion 收到 Cancel
- [ ] 半屏高度、圆角、grabber 正常（iOS 15 sheet）

## 微信支付
- [ ] 选微信→确认→拉起微信→支付成功→回到 App→completion=Success
- [ ] 微信内取消→completion=Cancel
- [ ] 支付失败→completion=Failure，rawCode 有值

## 支付宝
- [ ] 选支付宝→确认→拉起支付宝→成功→completion=Success(9000)
- [ ] 取消→Cancel(6001)
- [ ] 从支付宝跳回经 handleOpenURL 正常回调

## 底层透传 API
- [ ] DHPay.pay(channel:credential:) 直接拉起对应渠道，不弹收银台
- [ ] 传错 credential 类型 → Failure（参数无效）

## OC/Swift
- [ ] OC 示例调用正常
- [ ] Swift 示例调用正常（方法名 pay(order:from:) 等桥接正确）
```

- [ ] **Step 2: Commit**

```bash
cd /Users/maxiao/Desktop/DHPaySDK
git add -A && git commit -m "docs: 手动测试清单"
```

---

## 完成标准

- 全部纯逻辑单测通过（`xcodebuild test` 绿）。
- Example 工程 OC + Swift 调用均编译通过（双向兼容已实测）。
- 真机按 `docs/manual-test-checklist.md` 走通微信/支付宝支付主流程。
- `pod lib lint DHPaySDK.podspec --allow-warnings` 通过（可选，分发前做）。
