import DHPaySDK

/// 示例只接收服务端已签名的参数，不在客户端生成订单。
enum DHSwiftExample {
    static func payWeChat(_ credential: DHWeChatCredential, completion: @escaping @Sendable (DHPayResult) -> Void) {
        DHPay.pay(weChat: credential, completion: completion)
    }

    static func payAlipay(orderString: String, scheme: String, completion: @escaping @Sendable (DHPayResult) -> Void) {
        let credential = DHAlipayCredential(orderString: orderString)
        DHPay.pay(alipay: credential, callbackScheme: scheme, completion: completion)
    }
}
