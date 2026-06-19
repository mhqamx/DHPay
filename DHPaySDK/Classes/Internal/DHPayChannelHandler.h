#import <Foundation/Foundation.h>
#import "DHPayTypes.h"

NS_ASSUME_NONNULL_BEGIN

@protocol DHPayChannelHandler <NSObject>
- (DHPayChannel)channel;
- (BOOL)isAvailable;
/// credential 为对应渠道的凭据对象（DHWeChatCredential / DHAlipayCredential）。
- (void)payWithCredential:(id)credential completion:(DHPayCompletion)completion;
- (BOOL)handleOpenURL:(NSURL *)url;
- (BOOL)handleUserActivity:(NSUserActivity *)userActivity;
@end

NS_ASSUME_NONNULL_END
