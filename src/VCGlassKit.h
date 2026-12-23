//
//  VCGlassKit.h
//  VoiceClicker
//
//  Native iOS 26/27 Liquid Glass (UIGlassEffect / UIGlassContainerEffect)
//  UIKit helpers with smooth graceful fallback for older iOS versions,
//  plus luminous aurora backdrop and floating capsule controls.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, VCGlassStyle) {
    VCGlassStyleRegular = 0,
    VCGlassStyleClear   = 1,
};

@interface VCGlassKit : NSObject

/// Returns YES if the runtime OS provides native iOS 26/27 UIGlassEffect.
+ (BOOL)supportsNativeLiquidGlass;

/// Creates a native UIGlassEffect (iOS 26/27) or falls back to system ultra-thin dark material.
+ (UIVisualEffect *)glassEffectWithStyle:(VCGlassStyle)style
                               tintColor:(nullable UIColor *)tintColor
                             interactive:(BOOL)interactive;

/// Creates a UIVisualEffectView configured with Liquid Glass, continuous corners, and subtle specular border.
+ (UIVisualEffectView *)glassSurfaceWithCornerRadius:(CGFloat)cornerRadius
                                               style:(VCGlassStyle)style
                                           tintColor:(nullable UIColor *)tintColor
                                         interactive:(BOOL)interactive;

/// Configures iOS 26/27 scroll view soft lensing edge effects if available at runtime.
+ (void)applyModernScrollEdgeEffects:(UIScrollView *)scrollView;

/// Light tactile feedback helper.
+ (void)hapticImpact:(UIImpactFeedbackStyle)style;
+ (void)hapticSuccess;

@end

/// Animated dark aurora mesh-like backdrop giving Liquid Glass rich luminance to refract.
@interface VCAuroraBackgroundView : UIView
- (void)setActiveAccent:(BOOL)running;
@end

/// Interactive Liquid Glass capsule button with SF Symbol icon and spring press animation.
@interface VCGlassButton : UIControl
@property (nonatomic, strong, readonly) UILabel *titleLabel;
@property (nonatomic, strong, readonly) UIImageView *iconView;
- (instancetype)initWithTitle:(NSString *)title
                   symbolName:(nullable NSString *)symbolName
                    tintColor:(nullable UIColor *)tintColor;
- (void)updateTitle:(NSString *)title symbolName:(nullable NSString *)symbolName tintColor:(nullable UIColor *)tintColor;
@end

/// Floating iOS 26/27-style Liquid Glass bottom tab bar capsule.
@interface VCGlassTabBar : UIView
@property (nonatomic, assign, readonly) NSInteger selectedIndex;
@property (nonatomic, copy, nullable) void (^onSelectTab)(NSInteger index);
- (instancetype)initWithTitles:(NSArray<NSString *> *)titles symbols:(NSArray<NSString *> *)symbols;
- (void)setSelectedIndex:(NSInteger)index animated:(BOOL)animated;
@end

NS_ASSUME_NONNULL_END
