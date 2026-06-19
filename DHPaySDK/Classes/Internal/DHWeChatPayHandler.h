#import <Foundation/Foundation.h>
#import "DHPayChannelHandler.h"

NS_ASSUME_NONNULL_BEGIN

@interface DHWeChatPayHandler : NSObject <DHPayChannelHandler>
- (void)registerAppId:(NSString *)appId universalLink:(NSString *)universalLink;
@end

NS_ASSUME_NONNULL_END
