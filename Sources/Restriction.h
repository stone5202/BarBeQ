#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
/// 限制選單列只顯示指定的項目。用的是 macOS 27 未公開的 MenuBarClientCore（系統的考試模式用它），
/// 系統改版可能失效，所以找不到類別或丟出例外時都回報失敗，不讓 App 當掉。
@interface Restriction : NSObject
@property (class, readonly) BOOL isAvailable;
/// 立即開始限制；completion 在主執行緒回報錯誤，nil 表示成功。
+ (nullable instancetype)startWithSystemItems:(NSArray<NSNumber *> *)systemItems bundleIDs:(NSArray<NSString *> *)bundleIDs completion:(void (^)(NSError *_Nullable))completion;
- (void)stop;
@end
NS_ASSUME_NONNULL_END
