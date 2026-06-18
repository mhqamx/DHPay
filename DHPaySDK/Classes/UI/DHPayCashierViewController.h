#import <UIKit/UIKit.h>
#import "DHPayTypes.h"

NS_ASSUME_NONNULL_BEGIN

@interface DHPayCashierViewController : UIViewController

@property (nonatomic, copy, nullable) NSString *titleText;
@property (nonatomic, copy, nullable) NSString *amountText;
/// 装箱的 DHPayChannel 列表，决定显示哪些渠道
@property (nonatomic, copy) NSArray<NSNumber *> *channels;
/// 用户点「确认支付」后回调选中的渠道
@property (nonatomic, copy, nullable) void (^onConfirm)(DHPayChannel channel);
/// 用户关闭收银台（未支付）回调
@property (nonatomic, copy, nullable) void (^onCancel)(void);

@end

NS_ASSUME_NONNULL_END
