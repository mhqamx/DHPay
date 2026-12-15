#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

NS_SWIFT_SENDABLE
@interface DHWeChatCredential : NSObject

@property (nonatomic, copy, readonly) NSString *partnerId;
@property (nonatomic, copy, readonly) NSString *prepayId;
@property (nonatomic, copy, readonly) NSString *nonceStr;
@property (nonatomic, copy, readonly) NSString *timeStamp;
@property (nonatomic, copy, readonly) NSString *package;
@property (nonatomic, copy, readonly) NSString *sign;

- (instancetype)initWithPartnerId:(NSString *)partnerId
                         prepayId:(NSString *)prepayId
                         nonceStr:(NSString *)nonceStr
                        timeStamp:(NSString *)timeStamp
                          package:(NSString *)package
                             sign:(NSString *)sign NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@property (nonatomic, assign, readonly) BOOL isValid;

@end

NS_ASSUME_NONNULL_END
