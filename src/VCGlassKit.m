//
//  VCGlassKit.m
//  VoiceClicker (iOS 27 Blue & White Liquid Glass Theme)
//

#import "VCGlassKit.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>

@implementation VCGlassKit

+ (BOOL)supportsNativeLiquidGlass {
    static BOOL supported = NO;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        supported = (NSClassFromString(@"UIGlassEffect") != Nil);
    });
    return supported;
}

+ (UIColor *)primaryBlue {
    return [UIColor colorWithRed:0.00 green:0.48 blue:1.00 alpha:1.0]; // #007AFF
}

+ (UIColor *)deepNavyText {
    return [UIColor colorWithRed:0.06 green:0.11 blue:0.22 alpha:1.0]; // #0F1C38
}

+ (UIColor *)secondarySlateText {
    return [UIColor colorWithRed:0.32 green:0.41 blue:0.55 alpha:1.0]; // #52698C
}

+ (UIColor *)softIceBlueTint {
    return [UIColor colorWithRed:0.86 green:0.93 blue:1.00 alpha:0.55];
}

+ (UIVisualEffect *)glassEffectWithStyle:(VCGlassStyle)style
                               tintColor:(nullable UIColor *)tintColor
                             interactive:(BOOL)interactive {
    Class glassCls = NSClassFromString(@"UIGlassEffect");
    if (glassCls) {
        id effect = nil;
        SEL styleSel = NSSelectorFromString(@"effectWithStyle:");
        if ([glassCls respondsToSelector:styleSel]) {
            effect = ((id (*)(id, SEL, NSInteger))objc_msgSend)(glassCls, styleSel, (NSInteger)style);
        } else {
            effect = [[glassCls alloc] init];
        }
        if (effect) {
            SEL setTint = NSSelectorFromString(@"setTintColor:");
            if (tintColor && [effect respondsToSelector:setTint]) {
                ((void (*)(id, SEL, UIColor *))objc_msgSend)(effect, setTint, tintColor);
            }
            SEL setInteractive = NSSelectorFromString(@"setInteractive:");
            if ([effect respondsToSelector:setInteractive]) {
                ((void (*)(id, SEL, BOOL))objc_msgSend)(effect, setInteractive, interactive);
            }
            return (UIVisualEffect *)effect;
        }
    }
    return [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight];
}

+ (UIVisualEffectView *)glassSurfaceWithCornerRadius:(CGFloat)cornerRadius
                                               style:(VCGlassStyle)style
                                           tintColor:(nullable UIColor *)tintColor
                                         interactive:(BOOL)interactive {
    UIVisualEffect *effect = [self glassEffectWithStyle:style tintColor:tintColor interactive:interactive];
    UIVisualEffectView *view = [[UIVisualEffectView alloc] initWithEffect:effect];
    view.layer.cornerRadius = cornerRadius;
    view.layer.cornerCurve = kCACornerCurveContinuous;
    view.clipsToBounds = YES;

    if (![self supportsNativeLiquidGlass]) {
        view.backgroundColor = tintColor
            ? tintColor
            : [UIColor colorWithRed:1.0 green:1.0 blue:1.0 alpha:0.72];
        view.layer.borderWidth = 1.0;
        view.layer.borderColor = [UIColor colorWithRed:0.15 green:0.46 blue:0.95 alpha:0.14].CGColor;
    }
    return view;
}

+ (void)applyModernScrollEdgeEffects:(UIScrollView *)scrollView {
    SEL topSel = NSSelectorFromString(@"topEdgeEffect");
    SEL bottomSel = NSSelectorFromString(@"bottomEdgeEffect");
    Class styleCls = NSClassFromString(@"UIScrollEdgeEffectStyle");
    SEL softSel = NSSelectorFromString(@"softStyle");
    SEL setStyle = NSSelectorFromString(@"setStyle:");
    if (!styleCls || ![styleCls respondsToSelector:softSel]) return;
    id soft = ((id (*)(id, SEL))objc_msgSend)(styleCls, softSel);

    if ([scrollView respondsToSelector:topSel]) {
        id edge = ((id (*)(id, SEL))objc_msgSend)(scrollView, topSel);
        if (edge && [edge respondsToSelector:setStyle]) {
            ((void (*)(id, SEL, id))objc_msgSend)(edge, setStyle, soft);
        }
    }
    if ([scrollView respondsToSelector:bottomSel]) {
        id edge = ((id (*)(id, SEL))objc_msgSend)(scrollView, bottomSel);
        if (edge && [edge respondsToSelector:setStyle]) {
            ((void (*)(id, SEL, id))objc_msgSend)(edge, setStyle, soft);
        }
    }
}

+ (void)hapticImpact:(UIImpactFeedbackStyle)style {
    UIImpactFeedbackGenerator *gen = [[UIImpactFeedbackGenerator alloc] initWithStyle:style];
    [gen prepare];
    [gen impactOccurred];
}

+ (void)hapticSuccess {
    UINotificationFeedbackGenerator *gen = [[UINotificationFeedbackGenerator alloc] init];
    [gen prepare];
    [gen notificationOccurred:UINotificationFeedbackTypeSuccess];
}

@end

#pragma mark - VCAuroraBackgroundView (Porcelain White & Sky Blue)

@interface VCAuroraBackgroundView ()
@property (nonatomic, strong) CAGradientLayer *baseGradient;
@property (nonatomic, strong) CALayer *orbSky;
@property (nonatomic, strong) CALayer *orbAzure;
@property (nonatomic, strong) CALayer *orbIce;
@end

@implementation VCAuroraBackgroundView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;

        _baseGradient = [CAGradientLayer layer];
        _baseGradient.colors = @[
            (id)[UIColor colorWithRed:0.92 green:0.96 blue:1.00 alpha:1.0].CGColor, // Soft Sky Tint
            (id)[UIColor colorWithRed:0.98 green:0.99 blue:1.00 alpha:1.0].CGColor, // Porcelain White
            (id)[UIColor colorWithRed:0.89 green:0.94 blue:1.00 alpha:1.0].CGColor, // Cool Ice Blue
        ];
        _baseGradient.startPoint = CGPointMake(0.0, 0.0);
        _baseGradient.endPoint = CGPointMake(1.0, 1.0);
        [self.layer addSublayer:_baseGradient];

        _orbSky   = [self makeGlowOrbWithColor:[UIColor colorWithRed:0.18 green:0.62 blue:1.00 alpha:0.26] radius:210];
        _orbAzure = [self makeGlowOrbWithColor:[UIColor colorWithRed:0.00 green:0.44 blue:0.98 alpha:0.20] radius:230];
        _orbIce   = [self makeGlowOrbWithColor:[UIColor colorWithRed:0.35 green:0.80 blue:1.00 alpha:0.24] radius:200];

        [self.layer addSublayer:_orbSky];
        [self.layer addSublayer:_orbAzure];
        [self.layer addSublayer:_orbIce];

        [self startAmbientDrift];
    }
    return self;
}

- (CALayer *)makeGlowOrbWithColor:(UIColor *)color radius:(CGFloat)radius {
    CAGradientLayer *orb = [CAGradientLayer layer];
    orb.type = kCAGradientLayerRadial;
    orb.bounds = CGRectMake(0, 0, radius * 2, radius * 2);
    orb.colors = @[
        (id)color.CGColor,
        (id)[color colorWithAlphaComponent:0.0].CGColor,
    ];
    orb.startPoint = CGPointMake(0.5, 0.5);
    orb.endPoint = CGPointMake(1.0, 1.0);
    return orb;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.baseGradient.frame = self.bounds;
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    self.orbSky.position = CGPointMake(w * 0.16, h * 0.14);
    self.orbAzure.position = CGPointMake(w * 0.86, h * 0.44);
    self.orbIce.position = CGPointMake(w * 0.25, h * 0.84);
}

- (void)startAmbientDrift {
    CABasicAnimation *drift1 = [CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
    drift1.fromValue = @(-20);
    drift1.toValue = @(26);
    drift1.duration = 7.5;
    drift1.autoreverses = YES;
    drift1.repeatCount = HUGE_VALF;
    drift1.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [self.orbSky addAnimation:drift1 forKey:@"drift1"];

    CABasicAnimation *drift2 = [CABasicAnimation animationWithKeyPath:@"transform.translation.x"];
    drift2.fromValue = @(18);
    drift2.toValue = @(-26);
    drift2.duration = 9.0;
    drift2.autoreverses = YES;
    drift2.repeatCount = HUGE_VALF;
    drift2.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [self.orbAzure addAnimation:drift2 forKey:@"drift2"];
}

- (void)setActiveAccent:(BOOL)running {
    [CATransaction begin];
    [CATransaction setAnimationDuration:0.5];
    self.orbSky.opacity = running ? 1.0f : 0.72f;
    self.orbAzure.opacity = running ? 1.0f : 0.65f;
    self.orbIce.opacity = running ? 1.0f : 0.55f;
    [CATransaction commit];
}

@end

#pragma mark - VCGlassButton

@interface VCGlassButton ()
@property (nonatomic, strong) UIVisualEffectView *glassView;
@property (nonatomic, strong) UIView *fillBackdropView;
@property (nonatomic, strong, readwrite) UILabel *titleLabel;
@property (nonatomic, strong, readwrite) UIImageView *iconView;
@property (nonatomic, strong) UIStackView *stack;
@end

@implementation VCGlassButton

- (instancetype)initWithTitle:(NSString *)title
                   symbolName:(nullable NSString *)symbolName
                    tintColor:(nullable UIColor *)tintColor {
    return [self initWithTitle:title symbolName:symbolName tintColor:tintColor foregroundColor:[UIColor whiteColor]];
}

- (instancetype)initWithTitle:(NSString *)title
                   symbolName:(nullable NSString *)symbolName
                    tintColor:(nullable UIColor *)tintColor
              foregroundColor:(nullable UIColor *)foregroundColor {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        self.layer.shadowColor = [UIColor colorWithRed:0.05 green:0.25 blue:0.65 alpha:1.0].CGColor;
        self.layer.shadowOpacity = 0.14;
        self.layer.shadowRadius = 10.0;
        self.layer.shadowOffset = CGSizeMake(0, 4);

        _glassView = [VCGlassKit glassSurfaceWithCornerRadius:22.0
                                                        style:VCGlassStyleRegular
                                                    tintColor:tintColor
                                                  interactive:YES];
        _glassView.userInteractionEnabled = NO;
        _glassView.translatesAutoresizingMaskIntoConstraints = NO;
        [self addSubview:_glassView];

        // Explicit tinted fill backdrop inside contentView so prominent white-text buttons
        // never turn invisible on iOS 26/27 light UIGlassEffect.
        _fillBackdropView = [[UIView alloc] init];
        _fillBackdropView.userInteractionEnabled = NO;
        _fillBackdropView.translatesAutoresizingMaskIntoConstraints = NO;
        [_glassView.contentView addSubview:_fillBackdropView];

        _iconView = [[UIImageView alloc] init];
        _iconView.contentMode = UIViewContentModeScaleAspectFit;

        _titleLabel = [[UILabel alloc] init];
        _titleLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightSemibold];

        _stack = [[UIStackView alloc] initWithArrangedSubviews:@[_iconView, _titleLabel]];
        _stack.axis = UILayoutConstraintAxisHorizontal;
        _stack.spacing = 7.0;
        _stack.alignment = UIStackViewAlignmentCenter;
        _stack.userInteractionEnabled = NO;
        _stack.translatesAutoresizingMaskIntoConstraints = NO;
        [_glassView.contentView addSubview:_stack];

        [NSLayoutConstraint activateConstraints:@[
            [_glassView.topAnchor constraintEqualToAnchor:self.topAnchor],
            [_glassView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
            [_glassView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
            [_glassView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],

            [_fillBackdropView.topAnchor constraintEqualToAnchor:_glassView.contentView.topAnchor],
            [_fillBackdropView.bottomAnchor constraintEqualToAnchor:_glassView.contentView.bottomAnchor],
            [_fillBackdropView.leadingAnchor constraintEqualToAnchor:_glassView.contentView.leadingAnchor],
            [_fillBackdropView.trailingAnchor constraintEqualToAnchor:_glassView.contentView.trailingAnchor],

            [_stack.centerXAnchor constraintEqualToAnchor:_glassView.contentView.centerXAnchor],
            [_stack.centerYAnchor constraintEqualToAnchor:_glassView.contentView.centerYAnchor],
            [_stack.leadingAnchor constraintGreaterThanOrEqualToAnchor:_glassView.contentView.leadingAnchor constant:12],
            [_stack.trailingAnchor constraintLessThanOrEqualToAnchor:_glassView.contentView.trailingAnchor constant:-12],
        ]];

        [self updateTitle:title symbolName:symbolName tintColor:tintColor foregroundColor:foregroundColor];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat radius = MIN(self.bounds.size.height * 0.5, 28.0);
    self.glassView.layer.cornerRadius = radius;
    self.fillBackdropView.layer.cornerRadius = radius;
    self.fillBackdropView.layer.cornerCurve = kCACornerCurveContinuous;
    self.fillBackdropView.clipsToBounds = YES;
}

- (void)updateTitle:(NSString *)title symbolName:(nullable NSString *)symbolName tintColor:(nullable UIColor *)tintColor {
    [self updateTitle:title symbolName:symbolName tintColor:tintColor foregroundColor:self.titleLabel.textColor ?: [UIColor whiteColor]];
}

- (BOOL)isLightForegroundColor:(UIColor *)color {
    CGFloat r = 0, g = 0, b = 0, a = 1;
    if ([color getRed:&r green:&g blue:&b alpha:&a]) {
        return (r > 0.85 && g > 0.85 && b > 0.85);
    }
    CGFloat w = 0;
    if ([color getWhite:&w alpha:&a]) {
        return (w > 0.85);
    }
    return NO;
}

- (void)updateTitle:(NSString *)title
         symbolName:(nullable NSString *)symbolName
          tintColor:(nullable UIColor *)tintColor
    foregroundColor:(nullable UIColor *)foregroundColor {
    UIColor *fg = foregroundColor ?: [UIColor whiteColor];
    self.titleLabel.text = title;
    self.titleLabel.textColor = fg;
    self.iconView.tintColor = fg;

    if (symbolName.length > 0) {
        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:15.5 weight:UIImageSymbolWeightSemibold];
        self.iconView.image = [UIImage systemImageNamed:symbolName withConfiguration:cfg];
        self.iconView.hidden = NO;
    } else {
        self.iconView.image = nil;
        self.iconView.hidden = YES;
    }

    BOOL isProminentFilled = [self isLightForegroundColor:fg];
    if (isProminentFilled) {
        UIColor *solidColor = tintColor ?: [VCGlassKit primaryBlue];
        self.glassView.effect = [VCGlassKit glassEffectWithStyle:VCGlassStyleRegular tintColor:solidColor interactive:YES];
        self.fillBackdropView.backgroundColor = [solidColor colorWithAlphaComponent:0.95];
        self.fillBackdropView.layer.borderWidth = 1.0;
        self.fillBackdropView.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.32].CGColor;
        self.fillBackdropView.hidden = NO;
    } else {
        self.glassView.effect = [VCGlassKit glassEffectWithStyle:VCGlassStyleRegular tintColor:tintColor interactive:YES];
        self.fillBackdropView.backgroundColor = [UIColor clearColor];
        self.fillBackdropView.layer.borderWidth = 0.0;
        self.fillBackdropView.hidden = YES;
        if (![VCGlassKit supportsNativeLiquidGlass]) {
            self.glassView.backgroundColor = tintColor ?: [UIColor colorWithWhite:1.0 alpha:0.84];
        }
    }
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.18
                          delay:0
         usingSpringWithDamping:0.65
          initialSpringVelocity:0.8
                        options:UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        self.transform = highlighted ? CGAffineTransformMakeScale(0.95, 0.95) : CGAffineTransformIdentity;
        self.alpha = highlighted ? 0.85 : 1.0;
    } completion:nil];
}

@end

#pragma mark - VCGlassTabBar (Blue & White Floating Capsule)

@interface VCGlassTabBar ()
@property (nonatomic, assign, readwrite) NSInteger selectedIndex;
@property (nonatomic, strong) UIVisualEffectView *capsuleView;
@property (nonatomic, strong) UIView *selectionPill;
@property (nonatomic, strong) NSMutableArray<UIButton *> *buttons;
@end

@implementation VCGlassTabBar

- (instancetype)initWithTitles:(NSArray<NSString *> *)titles symbols:(NSArray<NSString *> *)symbols {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _buttons = [NSMutableArray array];
        _selectedIndex = 0;

        self.layer.shadowColor = [UIColor colorWithRed:0.06 green:0.28 blue:0.68 alpha:1.0].CGColor;
        self.layer.shadowOpacity = 0.16;
        self.layer.shadowRadius = 20.0;
        self.layer.shadowOffset = CGSizeMake(0, 8);

        _capsuleView = [VCGlassKit glassSurfaceWithCornerRadius:31.0
                                                          style:VCGlassStyleRegular
                                                      tintColor:[UIColor colorWithWhite:1.0 alpha:0.75]
                                                    interactive:YES];
        _capsuleView.translatesAutoresizingMaskIntoConstraints = NO;
        [self addSubview:_capsuleView];

        _selectionPill = [[UIView alloc] init];
        _selectionPill.backgroundColor = [[VCGlassKit primaryBlue] colorWithAlphaComponent:0.14];
        _selectionPill.layer.cornerRadius = 24.0;
        _selectionPill.layer.cornerCurve = kCACornerCurveContinuous;
        _selectionPill.userInteractionEnabled = NO;
        [_capsuleView.contentView addSubview:_selectionPill];

        UIStackView *stack = [[UIStackView alloc] init];
        stack.axis = UILayoutConstraintAxisHorizontal;
        stack.distribution = UIStackViewDistributionFillEqually;
        stack.alignment = UIStackViewAlignmentFill;
        stack.translatesAutoresizingMaskIntoConstraints = NO;
        [_capsuleView.contentView addSubview:stack];

        UIImageSymbolConfiguration *symCfg = [UIImageSymbolConfiguration configurationWithPointSize:16 weight:UIImageSymbolWeightSemibold];

        for (NSUInteger i = 0; i < titles.count; i++) {
            UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
            btn.tag = (NSInteger)i;
            [btn setTitle:titles[i] forState:UIControlStateNormal];
            if (i < symbols.count) {
                [btn setImage:[UIImage systemImageNamed:symbols[i] withConfiguration:symCfg] forState:UIControlStateNormal];
            }
            btn.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
            btn.imageEdgeInsets = UIEdgeInsetsMake(0, 0, 0, 5);
            [btn addTarget:self action:@selector(tabTapped:) forControlEvents:UIControlEventTouchUpInside];
            [_buttons addObject:btn];
            [stack addArrangedSubview:btn];
        }

        [NSLayoutConstraint activateConstraints:@[
            [_capsuleView.topAnchor constraintEqualToAnchor:self.topAnchor],
            [_capsuleView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
            [_capsuleView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
            [_capsuleView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],

            [stack.topAnchor constraintEqualToAnchor:_capsuleView.contentView.topAnchor constant:6],
            [stack.bottomAnchor constraintEqualToAnchor:_capsuleView.contentView.bottomAnchor constant:-6],
            [stack.leadingAnchor constraintEqualToAnchor:_capsuleView.contentView.leadingAnchor constant:6],
            [stack.trailingAnchor constraintEqualToAnchor:_capsuleView.contentView.trailingAnchor constant:-6],
        ]];

        [self updateButtonStyles];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self positionSelectionPillAnimated:NO];
}

- (void)tabTapped:(UIButton *)btn {
    if (btn.tag == self.selectedIndex) return;
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    [self setSelectedIndex:btn.tag animated:YES];
    if (self.onSelectTab) {
        self.onSelectTab(btn.tag);
    }
}

- (void)setSelectedIndex:(NSInteger)index animated:(BOOL)animated {
    if (index < 0 || index >= (NSInteger)self.buttons.count) return;
    self.selectedIndex = index;
    [self updateButtonStyles];
    [self positionSelectionPillAnimated:animated];
}

- (void)updateButtonStyles {
    for (NSUInteger i = 0; i < self.buttons.count; i++) {
        UIButton *btn = self.buttons[i];
        BOOL selected = ((NSInteger)i == self.selectedIndex);
        UIColor *c = selected ? [VCGlassKit primaryBlue] : [VCGlassKit secondarySlateText];
        [btn setTitleColor:c forState:UIControlStateNormal];
        btn.tintColor = c;
    }
}

- (void)positionSelectionPillAnimated:(BOOL)animated {
    if (self.buttons.count == 0) return;
    CGFloat w = self.capsuleView.contentView.bounds.size.width;
    CGFloat h = self.capsuleView.contentView.bounds.size.height;
    if (w <= 1.0 || h <= 1.0) return;

    CGFloat pad = 6.0;
    CGFloat itemW = (w - pad * 2.0) / (CGFloat)self.buttons.count;
    CGRect target = CGRectMake(pad + itemW * (CGFloat)self.selectedIndex, pad, itemW, h - pad * 2.0);

    if (animated) {
        [UIView animateWithDuration:0.32
                              delay:0
             usingSpringWithDamping:0.74
              initialSpringVelocity:0.6
                            options:UIViewAnimationOptionCurveEaseInOut
                         animations:^{
            self.selectionPill.frame = target;
        } completion:nil];
    } else {
        self.selectionPill.frame = target;
    }
}

@end
