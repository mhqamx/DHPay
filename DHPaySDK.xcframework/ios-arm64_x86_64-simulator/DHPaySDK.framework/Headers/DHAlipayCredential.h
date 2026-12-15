#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

NS_SWIFT_SENDABLE
@interface DHAlipayCredential : NSObject

@property (nonatomic, copy, readonly) NSString *orderString;

- (instancetype)initWithOrderString:(NSString *)orderString
    NS_SWIFT_NAME(init(orderString:)) NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@property (nonatomic, assign, readonly) BOOL isValid;

@end

NS_ASSUME_NONNULL_END
