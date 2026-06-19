# DHPaySDK

封装微信支付、支付宝官方 SDK 的 iOS 收银台 SDK。最低 iOS 15.0，OC / Swift 通用。

一次 `pod install` 即带齐微信（WechatOpenSDK-XCFramework）、支付宝（AlipaySDK-iOS）官方 SDK，无需分别集成。

## 特性

- **统一收银台**：底部半屏（iOS 15 `UISheetPresentationController`），显示金额 + 渠道选项 + 确认支付。
- **底层透传**：也可不弹收银台，直接指定渠道发起支付。
- **OC / Swift 双向兼容**：`NS_ASSUME_NONNULL` / `NS_ENUM` / `NS_SWIFT_NAME` 全程适配。
- **不碰后端**：SDK 不请求任何服务端，只消费接入方服务端已签好的渠道凭据。

## 安装

```ruby
pod 'DHPaySDK', :git => 'https://github.com/mhqamx/DHPay.git', :tag => '0.1.0'
```

如果暂未使用 tag，也可以临时指定 `:branch => 'main'`。Pod 会自动拉取 `WechatOpenSDK-XCFramework` 和 `AlipaySDK-iOS`，但 App 自身的 URL Types、白名单和 Universal Links 仍需由接入方配置。

## 配置（Info.plist）

- `LSApplicationQueriesSchemes` 添加：`weixin`、`weixinULAPI`、`alipay`、`alipays`
- URL Types 添加：微信 AppID（如 `wxXXXX`）、支付宝回跳 scheme（如 `ap2021XXXX` 或自定义）
- 微信需配置 Associated Domains，例如 `applinks:your.domain`

## 接入

App 启动时注册微信，并转发回调（见 `Example/DHPaySDK/DHAppDelegate.m`）：

```objc
[DHPay registerWeChatAppId:@"wxXXXX" universalLink:@"https://your.domain/app/"];

// openURL / continueUserActivity 中：
return [DHPay handleOpenURL:url];
return [DHPay handleUserActivity:userActivity];
```

## 使用

### 收银台支付（Swift）

```swift
let order = DHPayOrder()
order.displayTitle = "商品名"
order.displayAmount = "¥0.01"
order.wechatCredential = DHWeChatCredential(
    partnerId: "...", prepayId: "...", nonceStr: "...",
    timeStamp: "...", package: "Sign=WXPay", sign: "...")
order.alipayCredential = DHAlipayCredential(orderString: "服务端签好的订单串")

DHPay.pay(order: order, from: self) { result in
    // result.status: .success / .failure / .cancel
}
```

### 底层透传（不弹收银台）

```swift
DHPay.pay(channel: .alipay,
          credential: DHAlipayCredential(orderString: "...")) { result in }
```

凭据由**接入方服务端**调用微信/支付宝下单接口生成，SDK 不请求任何后端。

## 重要

客户端返回的结果仅供 UI 跳转参考，**最终支付结果以你服务端的异步通知 / 查单为准**。

## Example

clone 仓库后，在 `Example/` 目录执行 `pod install`，打开 `DHPaySDK.xcworkspace` 运行。
真机测试见 `docs/manual-test-checklist.md`。

## Author

maxiao, supermax932016@gmail.com

## License

DHPaySDK is available under the MIT license. See the LICENSE file for more info.
