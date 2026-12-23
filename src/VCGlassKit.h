//
//  VCGlassKit.h
//  VoiceClicker (iOS 27 Blue & White Liquid Glass Theme)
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

/// Theme palette helpers (Blue & White iOS 27 aesthetic)
+ (UIColor *)primaryBlue;
+ (UIColor *)deepNavyText;
+ (UIColor *)secondarySlateText;
+ (UIColor *)softIceBlueTint;

/// Creates a native UIGlassEffect (iOS 26/27) or falls back to light ultra-thin material.
+ (UIVisualEffect *)glassEffectWithStyle:(VCGlassStyle)style
                               tintColor:(nullable UIColor *)tintColor
                             interactive:(BOOL)interactive;

/// Creates a UIVisualEffectView configured with light Liquid Glass, continuous corners, and subtle blue-white rim.
+ (UIVisualEffectView *)glassSurfaceWithCornerRadius:(CGFloat)cornerRadius
                                               style:(VCGlassStyle)style
                                           tintColor:(nullable UIColor *)tintColor
                                         interactive:(BOOL)interactive;

/// Configures iOS 26/27 scroll view soft lensing edge effects if available at runtime.
+ (void)applyModernScrollEdgeEffects:(UIScrollView *)scrollView;

+ (void)hapticImpact:(UIImpactFeedbackStyle)style;
+ (void)hapticSuccess;

@end

/// Bright sky-blue & porcelain-white luminous aurora backdrop for Liquid Glass refraction.
@interface VCAuroraBackgroundView : UIView
- (void)setActiveAccent:(BOOL)running;
@end

/// Interactive Liquid Glass capsule button with SF Symbol icon and spring press animation.
@interface VCGlassButton : UIControl
@property (nonatomic, strong, readonly) UILabel *titleLabel;
@property (nonatomic, strong, readonly) UIImageView *iconView;
- (instancetype)initWithTitle:(NSString *)title
                   symbolName:(nullable NSString *)symbolName
                    tintColor:(nullable UIColor *)tintColor
              foregroundColor:(nullable UIColor *)foregroundColor;
- (instancetype)initWithTitle:(NSString *)title
                   symbolName:(nullable NSString *)symbolName
                    tintColor:(nullable UIColor *)tintColor;
- (void)updateTitle:(NSString *)title
         symbolName:(nullable NSString *)symbolName
          tintColor:(nullable UIColor *)tintColor
    foregroundColor:(nullable UIColor *)foregroundColor;
- (void)updateTitle:(NSString *)title symbolName:(nullable NSString *)symbolName tintColor:(nullable UIColor *)tintColor;
@end

/// Floating iOS 26/27-style Blue & White Liquid Glass bottom tab bar capsule.
@interface VCGlassTabBar : UIView
@property (nonatomic, assign, readonly) NSInteger selectedIndex;
@property (nonatomic, copy, nullable) void (^onSelectTab)(NSInteger index);
- (instancetype)initWithTitles:(NSArray<NSString *> *)titles symbols:(NSArray<NSString *> *)symbols;
- (void)setSelectedIndex:(NSInteger)index animated:(BOOL)animated;
@end

NS_ASSUME_NONNULL_END
