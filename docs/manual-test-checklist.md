# DHPaySDK 手动测试清单

前置：真机（模拟器无微信/支付宝 App，无法走真实支付），Example 中替换为真实微信 AppID/UniversalLink、真实商户服务端生成的凭据。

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
- [ ] Swift 示例调用正常（方法名 pay(order:from:)、init(orderString:) 等桥接正确）
