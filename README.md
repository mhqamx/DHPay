# DHPaySDK for iOS

当前版本为 0.2.2，支持 iOS 15.0 及以上版本。应用使用服务端签名的订单直接调起微信或支付宝。SDK 采用静态 XCFramework 交付，包含真机 arm64 和模拟器 arm64、x86_64 切片。

请下载并使用浏览器打开 [iOS 接入指南](docs/DHPaySDK-iOS.html#start)，查看应用参数、关联域名、Objective-C 和 Swift 示例及回调处理。

## 运行示例

| 目录 | 打开文件 | SDK 来源 |
| --- | --- | --- |
| [CocoaPods](Examples/CocoaPods/) | DHPayCocoaPods.xcworkspace | GitHub 二进制 Pod，标签 0.2.2 |
| [Core](Examples/Core/) | DHPayCore.xcworkspace | 宿主声明两个渠道，GitHub 只引入 DHPaySDK/Core |
| [SPM](Examples/SPM/) | DHPaySPM.xcodeproj | GitHub Swift Package，Exact Version 0.2.2 |
| [Vendor](Examples/Vendor/) | DHPayVendor.xcodeproj | 本地 Frameworks 目录 |

交付包内的 CocoaPods 和 Core 示例均已执行 `pod install`。CocoaPods 的安装来源见 [Podfile](Examples/CocoaPods/Podfile) 和 Podfile.lock。SPM 首次打开时需要联网解析 GitHub 包和微信依赖。无网络环境请选择 Vendor。

从 GitHub 克隆仓库后，CocoaPods 和 Core 示例请分别在对应目录执行 `pod install`，Vendor 示例请执行 `bash prepare.sh`。SDK 归档见 [GitHub Release](https://github.com/mhqamx/DHPay/releases/tag/0.2.2)。

交付包内的四个目录可分别复制。选择任一工程和 iPhone 模拟器，按 ⌘R 运行。每个工程使用独立的 Bundle ID。工程内的 `App/DHViewController.m` 负责发起支付，`App/DHAppDelegate.m` 处理注册与回跳，`App/DHSwiftExample.swift` 为 Swift 调用示例。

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

以下方式任选一种，避免重复链接同一个支付 SDK。微信 OpenSDK 为 2.0.5，支付宝 SDK 为 15.8.30。

### 宿主已集成微信和支付宝

使用 [Core 示例](Examples/Core/Podfile) 时，进入 `Examples/Core` 执行 `pod install`，打开 `DHPayCore.xcworkspace`。宿主保留自己的渠道依赖，只添加下面一行。

```ruby
pod 'DHPaySDK/Core', :git => 'https://github.com/mhqamx/DHPay.git', :tag => '0.2.2'
```

若交付包含 `Frameworks/DHPaySDK.podspec`，将它与同目录的 `DHPaySDK.xcframework`、`PrivacyInfo.xcprivacy`、`DHPaySDK-LICENSE` 放到宿主 Podfile 同级的 `Frameworks/`。保留宿主两套渠道 SDK，使用以下本地依赖替代完整产品，执行 `pod install`。

```ruby
pod 'DHPaySDK/Core', :path => './Frameworks'
```

远程 Core 和本地 Core 二选一。若手动接入，只新增 `DHPaySDK.xcframework`，按 Vendor 步骤核对系统库和隐私清单。复用时均需宿主提供两个渠道、`-ObjC` 和一份匹配的 `AlipaySDK.bundle`。请核对[微信注册、回跳和依赖复用](docs/DHPaySDK-iOS.html#reuse)，回归原有登录、分享及授权。

### CocoaPods

```ruby
pod 'DHPaySDK', :git => 'https://github.com/mhqamx/DHPay.git', :tag => '0.2.2'
```

参考 [Podfile](Examples/CocoaPods/Podfile) 合并 post_install 设置，执行 `pod install` 并打开工作区。`DHPaySDKPrivacy.bundle` 会随 Pod 自动打入应用包以提供 `PrivacyInfo.xcprivacy`。

### Vendor

将示例的 `Frameworks/` 中三个 XCFramework 添加至应用 Target，选择 Do Not Embed。将 `AlipaySDK.bundle` 和 `WechatOpenSDK.xcframework/PrivacyInfo.xcprivacy` 添加到 Copy Bundle Resources（宿主已有同名隐私清单时合并 `CA92.1` 声明）。系统库和链接设置见接入指南。

### Swift Package Manager

Xcode → File → Add Package Dependencies，填写 `https://github.com/mhqamx/DHPay.git`，选择 Exact Version 0.2.2 和产品 `DHPaySDK`。

将示例目录中的 `Examples/SPM/Resources/AlipaySDK.bundle` 复制至宿主应用，加入 Copy Bundle Resources。Other Linker Flags 保留 `$(inherited)` 并添加 `-ObjC`。`DHPayLink` 资源包会自动附带 `PrivacyInfo.xcprivacy`。示例工程已配置以上两项。业务代码使用 `import DHPaySDK` 或 `#import <DHPaySDK/DHPaySDK.h>`。

## 第三方组件

微信 OpenSDK 由腾讯提供。GitHub 版使用微信官方下载地址并校验 SHA-256。支付宝 SDK 由 Antfin 提供，保留其 MIT 许可。SPM 使用支付宝官方目标文件生成的静态库，支付宝资源随示例单独提供。第三方组件适用各自的许可条款。
