import UIKit
import DHPaySDK

/// Swift 调用示例：验证 DHPaySDK 的 OC/Swift 双向兼容。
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
