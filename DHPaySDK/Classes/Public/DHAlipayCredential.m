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
