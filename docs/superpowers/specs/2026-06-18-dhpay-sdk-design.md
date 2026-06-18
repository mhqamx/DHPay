# DHPaySDK 设计文档

- 日期：2026-06-18
- 状态：已评审通过，待实现
- 平台：iOS 15.0+（Objective-C 内核，OC/Swift 双向兼容）

## 1. 背景与目标

接入方自身没有支付业务和后端，只需要把微信支付、支付宝两个官方 SDK 封装成一个统一的、带界面的收银台 SDK。核心诉求是「最简方式」：

- 对外只需引入一个包，调用一个入口即可完成支付。
- 同时保留底层透传能力，供需要直接指定渠道的高级用法。
- OC 和 Swift 工程都能顺畅调用。

非目标（明确不做）：

- 不内置任何后端地址，不替接入方请求下单接口。所有支付凭据由接入方服务端生成好后直接传入。
- 不做支付结果的最终判定。客户端结果仅供 UI 跳转参考，最终以接入方服务端的异步通知/查单为准。
- 不做退款、查单、账单等服务端能力。

## 2. 设计决策汇总

| 维度 | 决策 |
|---|---|
| API 风格 | 统一收银台入口 + 底层透传，两者都提供 |
| 支付参数 | 接入方直接传入已生成好的渠道凭据，SDK 不碰后端 |
| 实现语言 | Objective-C 内核，OC/Swift 双向兼容 |
| 收银台 UI | 底部半屏弹窗（金额 + 微信/支付宝选项 + 确认支付） |
| 官方 SDK | DHPay 打包微信/支付宝官方 SDK，接入方装一个包即可 |
| 分发 | CocoaPods，podspec 依赖官方 pod |

## 3. 架构

采用「门面 + 渠道适配器」模式。对外只暴露 `DHPay` 门面类，内部按渠道拆成可独立替换的 handler。

```
                ┌─────────────────────────────────┐
   App 调用方 ──▶│            DHPay (门面)           │  ← 唯一对外入口(OC类)
                │  配置 / 收银台支付 / 透传支付 / 回调转发 │
                └───────┬─────────────────┬─────────┘
                        │                 │
            弹出收银台 UI │                 │ 选定渠道后分发
                        ▼                 ▼
          ┌──────────────────────┐   ┌────────────────────────────┐
          │ DHPayCashierViewCtrl │   │   id<DHPayChannelHandler>   │ ← 渠道适配协议
          │  底部半屏弹窗 UI       │   ├──────────────┬─────────────┤
          └──────────────────────┘   │ DHWeChatPay  │  DHAlipay   │
                                      │   Handler    │   Handler   │
                                      │ (封装 WXApi) │(封装AlipaySDK)│
                                      └──────────────┴─────────────┘
```

### 3.1 模块清单

1. **`DHPay`（门面，OC 类）** — 唯一对外入口。负责全局配置（微信 AppID、Universal Link）、收银台支付、底层透传支付、URL 回调转发。持有当前进行中的 handler 以便回调定位。
2. **`DHPayCashierViewController`** — 底部半屏弹窗收银台。展示金额、微信/支付宝选项、确认支付按钮。不可用渠道（如未装微信）自动置灰。
3. **`DHPayChannelHandler`（协议）+ 两个实现** — `DHWeChatPayHandler` 封装微信 `WXApi`，`DHAlipayHandler` 封装 `AlipaySDK`。新增渠道只需加一个 handler，门面与 UI 不动。
4. **数据模型** — `DHPayOrder`（订单容器）、`DHPayChannel`（渠道枚举）、`DHWeChatCredential` / `DHAlipayCredential`（凭据）、`DHPayResult` / `DHPayResultStatus`（统一结果）。
5. **Demo 工程** — OC 和 Swift 各一个调用示例 + 手动测试清单，作为双向兼容与真机拉起的验证载体。

### 3.2 渠道适配协议（内部）

```objc
@protocol DHPayChannelHandler <NSObject>
- (DHPayChannel)channel;
- (BOOL)isAvailable;   // 对应 App 是否安装/可拉起
- (void)payWithCredential:(id)credential completion:(DHPayCompletion)completion;
- (BOOL)handleOpenURL:(NSURL *)url;
@end
```

## 4. 对外 API

```objc
// ── 渠道枚举 ──
typedef NS_ENUM(NSInteger, DHPayChannel) {
    DHPayChannelWeChat,
    DHPayChannelAlipay,
};

// ── 结果状态 ──
typedef NS_ENUM(NSInteger, DHPayResultStatus) {
    DHPayResultStatusSuccess,
    DHPayResultStatusFailure,
    DHPayResultStatusCancel,
};

// ── 统一结果对象 ──
@interface DHPayResult : NSObject
@property (nonatomic, assign, readonly) DHPayResultStatus status;
@property (nonatomic, assign, readonly) DHPayChannel channel;
@property (nonatomic, copy, readonly, nullable) NSString *message;   // 失败/错误描述
@property (nonatomic, copy, readonly, nullable) NSString *rawCode;   // 渠道原始返回码
@end

// ── 凭据（接入方服务端生成好后传入）──
@interface DHWeChatCredential : NSObject
- (instancetype)initWithPartnerId:(NSString *)partnerId
                         prepayId:(NSString *)prepayId
                         nonceStr:(NSString *)nonceStr
                        timeStamp:(NSString *)timeStamp
                          package:(NSString *)package
                             sign:(NSString *)sign;
@end

@interface DHAlipayCredential : NSObject
- (instancetype)initWithOrderString:(NSString *)orderString;  // 服务端签好的完整订单串
@end

// ── 订单容器（收银台用）──
@interface DHPayOrder : NSObject
@property (nonatomic, copy, nullable) NSString *displayTitle;   // 收银台标题，如商品名
@property (nonatomic, copy, nullable) NSString *displayAmount;  // 收银台金额展示，如 "¥0.01"
@property (nonatomic, strong, nullable) DHWeChatCredential *wechatCredential;
@property (nonatomic, strong, nullable) DHAlipayCredential *alipayCredential;
// 传入哪些凭据，收银台就只显示哪些渠道
@end

typedef void (^DHPayCompletion)(DHPayResult *result);

@interface DHPay : NSObject

// 配置（App 启动时调一次）
+ (void)registerWeChatAppId:(NSString *)appId universalLink:(NSString *)universalLink
    NS_SWIFT_NAME(registerWeChat(appId:universalLink:));

// ① 收银台支付（弹出底部半屏，用户选渠道）
+ (void)payWithOrder:(DHPayOrder *)order
   fromViewController:(UIViewController *)vc
           completion:(DHPayCompletion)completion
    NS_SWIFT_NAME(pay(order:from:completion:));

// ② 底层透传支付（直接指定渠道，不弹收银台）
+ (void)payWithChannel:(DHPayChannel)channel
            credential:(id)credential
            completion:(DHPayCompletion)completion
    NS_SWIFT_NAME(pay(channel:credential:completion:));

// 回调转发（在 AppDelegate openURL / SceneDelegate 调用）
+ (BOOL)handleOpenURL:(NSURL *)url NS_SWIFT_NAME(handleOpenURL(_:));

@end
```

Swift 调用形如 `DHPay.pay(order: order, from: self) { result in ... }`。

## 5. 数据流

### 5.1 收银台支付（API ①）

```
App: DHPay.pay(order, from, completion)
  → 弹出 DHPayCashierViewController（半屏）
  → 用户点「微信」并确认
  → 门面取 order.wechatCredential，分发给 DHWeChatPayHandler
  → handler 调 WXApi 拉起微信 App
  → 微信支付完成，切回本 App
  → AppDelegate: DHPay.handleOpenURL(url) / WXApiDelegate onResp
  → 门面定位到当前进行中的 handler，解析结果
  → 关闭收银台 → 回调 completion(DHPayResult)
```

### 5.2 底层透传支付（API ②）

跳过收银台，门面按 channel 选定 handler 后直接 `payWithCredential:`，其余与上同。

## 6. 错误处理与结果映射

| 情况 | 结果 |
|---|---|
| 对应渠道 App 未安装（如未装微信） | 收银台中该选项置灰；透传调用返回 `Failure` + message |
| 凭据缺失/类型不匹配（透传传错 credential 类型） | `Failure` + 参数错误 message，不拉起 |
| 用户在微信/支付宝内取消 | `Cancel`（微信 errCode=-2，支付宝 resultStatus=6001） |
| 支付成功 | `Success`（微信 errCode=0，支付宝 resultStatus=9000） |
| 其他失败 | `Failure`，渠道原始码写入 `rawCode` |

> 客户端结果仅供 UI 跳转参考，最终支付结果以接入方服务端的异步通知/查单为准。README 中明确写出。

## 7. OC/Swift 双向适配要点

- 全部对外类用 OC 写，头文件加 `NS_ASSUME_NONNULL_BEGIN/END`、`NS_ENUM`、`NS_SWIFT_NAME`，block 用 typedef。
- 提供 umbrella header + module map，打成 framework；OC `#import <DHPaySDK/DHPaySDK.h>`、Swift `import DHPaySDK` 都通。
- Demo 含 OC 和 Swift 两个调用示例，作为双向兼容的实测验证。

## 8. 分发与依赖

- 最低部署版本：iOS 15.0（`podspec` 的 `deployment_target` 与 Demo 工程均设为 15.0）。
- CocoaPods，`DHPaySDK.podspec` 依赖 `WechatOpenSDK-XCFramework` 与 `AlipaySDK-iOS`。
- 接入方 `pod 'DHPaySDK'` 一行带全官方 SDK。
- 接入方仍需按官方要求配置 Info.plist：`LSApplicationQueriesSchemes`（weixin/alipay 等）、URL Types（微信 AppID scheme）、微信 Universal Links 关联域名。这些写进 README 接入步骤。

## 9. 交付物

1. `DHPaySDK/` — SDK 源码（门面、收银台 UI、两个渠道 handler、数据模型）。
2. `DHPaySDK.podspec` — 含官方 SDK 依赖。
3. `Demo/` — OC 与 Swift 各一个调用示例工程，含手动测试清单（真机拉起微信/支付宝、收银台显示、取消/成功/失败各分支）。
4. 单元测试 — 凭据校验、结果码映射、收银台渠道显示逻辑等纯逻辑部分。
5. `README.md` — 接入步骤、Info.plist 配置、调用示例、结果以服务端为准的说明。

## 10. 测试策略

- **单元测试**：渠道枚举/凭据校验、结果码映射、收银台按传入凭据决定显示哪些渠道——纯逻辑可测。
- **手动验证**：真机拉起微信/支付宝需真实 App + 真实商户凭据，列入 Demo 的手动测试清单。
