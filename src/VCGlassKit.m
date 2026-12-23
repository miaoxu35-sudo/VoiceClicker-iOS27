//
//  VCGlassKit.m
//  VoiceClicker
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
    return [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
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
        // Fallback specular glass rim & tint for pre-iOS 26 devices
        view.backgroundColor = tintColor
            ? [tintColor colorWithAlphaComponent:0.22]
            : [[UIColor whiteColor] colorWithAlphaComponent:0.08];
        view.layer.borderWidth = 0.8;
        view.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.22].CGColor;
    }
    return view;
}

+ (void)applyModernScrollEdgeEffects:(UIScrollView *)scrollView {
    SEL topSel = NSSelectorFromString(@"topEdgeEffect");
    SEL bottomSel = NSSelectorFromString(@"bottomEdgeEffect");
    if ([scrollView respondsToSelector:topSel]) {
        id edge = ((id (*)(id, SEL))objc_msgSend)(scrollView, topSel);
        SEL setStyle = NSSelectorFromString(@"setStyle:");
        Class styleCls = NSClassFromString(@"UIScrollEdgeEffectStyle");
        SEL softSel = NSSelectorFromString(@"softStyle");
        if (edge && styleCls && [styleCls respondsToSelector:softSel] && [edge respondsToSelector:setStyle]) {
            id soft = ((id (*)(id, SEL))objc_msgSend)(styleCls, softSel);
            ((void (*)(id, SEL, id))objc_msgSend)(edge, setStyle, soft);
        }
    }
    if ([scrollView respondsToSelector:bottomSel]) {
        id edge = ((id (*)(id, SEL))objc_msgSend)(scrollView, bottomSel);
        SEL setStyle = NSSelectorFromString(@"setStyle:");
        Class styleCls = NSClassFromString(@"UIScrollEdgeEffectStyle");
        SEL softSel = NSSelectorFromString(@"softStyle");
        if (edge && styleCls && [styleCls respondsToSelector:softSel] && [edge respondsToSelector:setStyle]) {
            id soft = ((id (*)(id, SEL))objc_msgSend)(styleCls, softSel);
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

#pragma mark - VCAuroraBackgroundView

@interface VCAuroraBackgroundView ()
@property (nonatomic, strong) CAGradientLayer *baseGradient;
@property (nonatomic, strong) CALayer *orbCyan;
@property (nonatomic, strong) CALayer *orbViolet;
@property (nonatomic, strong) CALayer *orbEmerald;
@end

@implementation VCAuroraBackgroundView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;

        _baseGradient = [CAGradientLayer layer];
        _baseGradient.colors = @[
            (id)[UIColor colorWithRed:0.04 green:0.06 blue:0.13 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.06 green:0.09 blue:0.19 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.03 green:0.05 blue:0.10 alpha:1.0].CGColor,
        ];
        _baseGradient.startPoint = CGPointMake(0.1, 0.0);
        _baseGradient.endPoint = CGPointMake(0.9, 1.0);
        [self.layer addSublayer:_baseGradient];

        _orbCyan = [self makeGlowOrbWithColor:[UIColor colorWithRed:0.05 green:0.65 blue:1.0 alpha:0.34] radius:200];
        _orbViolet = [self makeGlowOrbWithColor:[UIColor colorWithRed:0.48 green:0.25 blue:0.96 alpha:0.30] radius:220];
        _orbEmerald = [self makeGlowOrbWithColor:[UIColor colorWithRed:0.12 green:0.84 blue:0.56 alpha:0.26] radius:190];

        [self.layer addSublayer:_orbCyan];
        [self.layer addSublayer:_orbViolet];
        [self.layer addSublayer:_orbEmerald];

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
    self.orbCyan.position = CGPointMake(w * 0.18, h * 0.16);
    self.orbViolet.position = CGPointMake(w * 0.85, h * 0.42);
    self.orbEmerald.position = CGPointMake(w * 0.30, h * 0.82);
}

- (void)startAmbientDrift {
    CABasicAnimation *drift1 = [CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
    drift1.fromValue = @(-22);
    drift1.toValue = @(28);
    drift1.duration = 7.0;
    drift1.autoreverses = YES;
    drift1.repeatCount = HUGE_VALF;
    drift1.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [self.orbCyan addAnimation:drift1 forKey:@"drift1"];

    CABasicAnimation *drift2 = [CABasicAnimation animationWithKeyPath:@"transform.translation.x"];
    drift2.fromValue = @(20);
    drift2.toValue = @(-28);
    drift2.duration = 9.0;
    drift2.autoreverses = YES;
    drift2.repeatCount = HUGE_VALF;
    drift2.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [self.orbViolet addAnimation:drift2 forKey:@"drift2"];
}

- (void)setActiveAccent:(BOOL)running {
    [CATransaction begin];
    [CATransaction setAnimationDuration:0.5];
    self.orbEmerald.opacity = running ? 1.0f : 0.45f;
    self.orbCyan.opacity = running ? 0.95f : 0.7f;
    [CATransaction commit];
}

@end

#pragma mark - VCGlassButton

@interface VCGlassButton ()
@property (nonatomic, strong) UIVisualEffectView *glassView;
@property (nonatomic, strong, readwrite) UILabel *titleLabel;
@property (nonatomic, strong, readwrite) UIImageView *iconView;
@property (nonatomic, strong) UIStackView *stack;
@end

@implementation VCGlassButton

- (instancetype)initWithTitle:(NSString *)title
                   symbolName:(nullable NSString *)symbolName
                    tintColor:(nullable UIColor *)tintColor {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _glassView = [VCGlassKit glassSurfaceWithCornerRadius:22.0
                                                        style:VCGlassStyleRegular
                                                    tintColor:tintColor
                                                  interactive:YES];
        _glassView.userInteractionEnabled = NO;
        _glassView.translatesAutoresizingMaskIntoConstraints = NO;
        [self addSubview:_glassView];

        _iconView = [[UIImageView alloc] init];
        _iconView.tintColor = [UIColor whiteColor];
        _iconView.contentMode = UIViewContentModeScaleAspectFit;

        _titleLabel = [[UILabel alloc] init];
        _titleLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightSemibold];
        _titleLabel.textColor = [UIColor whiteColor];

        _stack = [[UIStackView alloc] initWithArrangedSubviews:@[_iconView, _titleLabel]];
        _stack.axis = UILayoutConstraintAxisHorizontal;
        _stack.spacing = 8.0;
        _stack.alignment = UIStackViewAlignmentCenter;
        _stack.userInteractionEnabled = NO;
        _stack.translatesAutoresizingMaskIntoConstraints = NO;
        [_glassView.contentView addSubview:_stack];

        [NSLayoutConstraint activateConstraints:@[
            [_glassView.topAnchor constraintEqualToAnchor:self.topAnchor],
            [_glassView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
            [_glassView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
            [_glassView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],

            [_stack.centerXAnchor constraintEqualToAnchor:_glassView.contentView.centerXAnchor],
            [_stack.centerYAnchor constraintEqualToAnchor:_glassView.contentView.centerYAnchor],
            [_stack.leadingAnchor constraintGreaterThanOrEqualToAnchor:_glassView.contentView.leadingAnchor constant:14],
            [_stack.trailingAnchor constraintLessThanOrEqualToAnchor:_glassView.contentView.trailingAnchor constant:-14],
        ]];

        [self updateTitle:title symbolName:symbolName tintColor:tintColor];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat radius = MIN(self.bounds.size.height * 0.5, 28.0);
    self.glassView.layer.cornerRadius = radius;
}

- (void)updateTitle:(NSString *)title symbolName:(nullable NSString *)symbolName tintColor:(nullable UIColor *)tintColor {
    self.titleLabel.text = title;
    if (symbolName.length > 0) {
        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:16 weight:UIImageSymbolWeightSemibold];
        self.iconView.image = [UIImage systemImageNamed:symbolName withConfiguration:cfg];
        self.iconView.hidden = NO;
    } else {
        self.iconView.image = nil;
        self.iconView.hidden = YES;
    }
    self.glassView.effect = [VCGlassKit glassEffectWithStyle:VCGlassStyleRegular tintColor:tintColor interactive:YES];
    if (![VCGlassKit supportsNativeLiquidGlass]) {
        self.glassView.backgroundColor = tintColor
            ? [tintColor colorWithAlphaComponent:0.35]
            : [[UIColor whiteColor] colorWithAlphaComponent:0.12];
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

#pragma mark - VCGlassTabBar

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

        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.35;
        self.layer.shadowRadius = 18.0;
        self.layer.shadowOffset = CGSizeMake(0, 8);

        _capsuleView = [VCGlassKit glassSurfaceWithCornerRadius:31.0
                                                          style:VCGlassStyleRegular
                                                      tintColor:nil
                                                    interactive:YES];
        _capsuleView.translatesAutoresizingMaskIntoConstraints = NO;
        [self addSubview:_capsuleView];

        _selectionPill = [[UIView alloc] init];
        _selectionPill.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.18];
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
            btn.tintColor = [UIColor whiteColor];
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
        UIColor *c = selected
            ? [UIColor colorWithRed:0.30 green:0.86 blue:1.0 alpha:1.0]
            : [[UIColor whiteColor] colorWithAlphaComponent:0.65];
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
