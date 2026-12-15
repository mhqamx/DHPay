# DHPaySDK for iOS

当前版本为 0.2.0，支持 iOS 15.0 及以上版本。应用使用服务端签名的订单直接调起微信或支付宝。SDK 采用静态 XCFramework 交付，包含真机 arm64 和模拟器 arm64、x86_64 切片。

请下载并使用浏览器打开 [iOS 接入指南](docs/DHPaySDK-iOS.html)，查看应用参数、关联域名、Objective-C 和 Swift 示例及回调处理。

## 运行示例

| 目录 | 打开文件与 Scheme | 离线交付包 | 从 GitHub 克隆后 |
| --- | --- | --- | --- |
| [CocoaPods](Examples/CocoaPods/) | DHPayCocoaPods.xcworkspace · DHPayCocoaPods | 已安装本地二进制 Pod | 在本目录执行 `pod install` |
| [Vendor](Examples/Vendor/) | DHPayVendor.xcodeproj · DHPayVendor | Frameworks 已包含依赖 | 在本目录执行 `bash prepare.sh` 获取微信官方依赖 |
| [SPM](Examples/SPM/) | DHPaySPM.xcodeproj · DHPaySPM | 使用本地 DHPay 包 | Xcode 自动解析 GitHub 版本及微信官方依赖 |

离线交付包内的三个目录可分别复制。选择任一工程和 iPhone 模拟器，按 ⌘R 运行。每个工程使用独立的 Bundle ID。工程内的 `App/DHViewController.m` 负责发起支付，`App/DHAppDelegate.m` 处理注册与回跳，`App/DHSwiftExample.swift` 为 Swift 调用示例。

- **离线模拟**可验证两种渠道的成功、取消、失败和待确认状态。
- **假单跳转**使用无效签名调用支付接口，仅供真机验证应用跳转。支付平台可能提示订单或签名错误。
- **签名订单**需业务服务端提供有效支付凭据，可能产生实际交易。以业务服务端验签、查单结果为准。

真机运行请先选择签名团队、设置实际 Bundle ID，并在工程文件同级新建 `LocalPayment.xcconfig`。该文件仅供 Debug 使用。微信支付还需配置 Associated Domains 和域名关联文件。不要让多个安装包共用回跳 Scheme。

```xcconfig
DH_WECHAT_APP_ID[sdk=iphoneos*] = wxYOUR_APP_ID
DH_WECHAT_LINK[sdk=iphoneos*] = https:/$()/pay.example.com/wx/
DH_ALIPAY_SCHEME[sdk=iphoneos*] = yourappalipay
```

## 集成方式

以下三种方式任选一种，避免重复链接同一个支付 SDK。微信 OpenSDK 为 2.0.5，支付宝 SDK 为 15.8.30。

### CocoaPods

```ruby
pod 'DHPaySDK', :git => 'https://github.com/mhqamx/DHPay.git', :tag => '0.2.0'
```

使用本地二进制 Pod 时，将根目录的 `DHPaySDK.xcframework`、`DHPaySDK.podspec`、`LICENSE` 放到宿主应用的 `Vendor/DHPaySDK/`，改用 `pod 'DHPaySDK', :path => 'Vendor/DHPaySDK'`。参考 [Podfile](Examples/CocoaPods/Podfile) 合并 post_install 设置，执行 `pod install` 并打开工作区。

### Vendor

将示例的 `Frameworks/` 中三个 XCFramework 添加至应用 Target，选择 Do Not Embed。将 `AlipaySDK.bundle` 添加到 Copy Bundle Resources。系统库和链接设置见接入指南。

### Swift Package Manager

Xcode → File → Add Package Dependencies，填写 `https://github.com/mhqamx/DHPay.git`，选择 Exact Version 0.2.0 和产品 `DHPaySDK`。离线集成可选择 Add Local，指定交付包中的 `Examples/SPM/DHPay`。

将包目录中的 `Resources/AlipaySDK.bundle` 复制至宿主应用，加入 Copy Bundle Resources。Other Linker Flags 保留 `$(inherited)` 并添加 `-ObjC`。示例工程已配置以上两项。业务代码使用 `import DHPaySDK` 或 `#import <DHPaySDK/DHPaySDK.h>`。

## 第三方组件

微信 OpenSDK 由腾讯提供。GitHub 版使用微信官方下载地址并校验 SHA-256。支付宝 SDK 由 Antfin 提供，保留其 MIT 许可。SPM 使用支付宝官方目标文件生成的静态库，支付宝资源随示例单独提供。第三方组件适用各自的许可条款。
