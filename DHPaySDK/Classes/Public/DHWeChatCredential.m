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
