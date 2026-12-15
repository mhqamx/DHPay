#import "DHMockOrder.h"

@implementation DHMockOrder

+ (NSString *)nonce {
    return [[NSUUID.UUID.UUIDString stringByReplacingOccurrencesOfString:@"-" withString:@""] lowercaseString];
}

+ (NSString *)dummySignature {
    // 模拟 RSA2 签名的长度和 Base64 编码，内容固定为零，无法通过渠道验签。
    return [[NSMutableData dataWithLength:256] base64EncodedStringWithOptions:0];
}

+ (DHWeChatCredential *)wechat {
    NSString *seconds = [NSString stringWithFormat:@"%lld", (long long)NSDate.date.timeIntervalSince1970];
    return [[DHWeChatCredential alloc] initWithPartnerId:@"1000000000"
        prepayId:[@"wx" stringByAppendingString:self.nonce] nonceStr:self.nonce
        timeStamp:seconds package:@"Sign=WXPay" sign:self.dummySignature];
}

+ (DHAlipayCredential *)alipay {
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.timeZone = [NSTimeZone timeZoneWithName:@"Asia/Shanghai"];
    formatter.dateFormat = @"yyyy-MM-dd HH:mm:ss";
    NSDictionary *biz = @{
        @"out_trade_no": [@"DHMOCK" stringByAppendingString:self.nonce],
        @"subject": @"支付直调测试（无效订单）",
        @"total_amount": @"0.01",
        @"product_code": @"QUICK_MSECURITY_PAY"
    };
    NSData *data = [NSJSONSerialization dataWithJSONObject:biz options:NSJSONWritingSortedKeys error:nil];
    NSDictionary *params = @{
        @"app_id": @"2026000000000000",
        @"biz_content": [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding],
        @"charset": @"utf-8",
        @"method": @"alipay.trade.app.pay",
        @"sign_type": @"RSA2",
        @"timestamp": [formatter stringFromDate:NSDate.date],
        @"version": @"1.0",
        @"sign": self.dummySignature
    };
    // 每个参数单独编码一次，签名中的 +、/ 和 = 不能当作分隔符。
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:
        @"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"];
    NSMutableArray *pairs = [NSMutableArray array];
    for (NSString *key in [params.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
        NSString *value = [params[key] stringByAddingPercentEncodingWithAllowedCharacters:allowed];
        [pairs addObject:[NSString stringWithFormat:@"%@=%@", key, value]];
    }
    return [[DHAlipayCredential alloc] initWithOrderString:[pairs componentsJoinedByString:@"&"]];
}

@end
