//
//  VCMainViewController.m
//  VoiceClicker v1.5.0 (iOS 27 Blue & White Liquid Glass + Native Dynamic Island)
//

#import "VCMainViewController.h"
#import "VCGlassKit.h"
#import "VCModels.h"
#import "VCVoiceEngine.h"
#import "VCPiPHUDController.h"
#import <QuartzCore/QuartzCore.h>

#if __has_include("VoiceClicker-Swift.h")
#import "VoiceClicker-Swift.h"
#define VC_HAS_DYNAMIC_ISLAND 1
#else
#define VC_HAS_DYNAMIC_ISLAND 0
#endif

static NSString *const kStopClipRecordingSentinel = @"__STOP_VOICE_CONTROL_CLIP__";
static NSString *const kEnableVoiceControlShortcutURL  = @"https://www.icloud.com/shortcuts/f963c16d0cb049b8a3965a526d43ba5f";
static NSString *const kDisableVoiceControlShortcutURL = @"https://www.icloud.com/shortcuts/ad465a6d3f284de7875fc8ddb1ee29a9";

@interface VCMainViewController ()

@property (nonatomic, strong) VCAuroraBackgroundView *auroraView;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *contentStack;
@property (nonatomic, strong) VCGlassTabBar *glassTabBar;

@property (nonatomic, strong) UILabel *navTitleLabel;
@property (nonatomic, strong) UILabel *navSubtitleLabel;
@property (nonatomic, strong) VCGlassButton *presetPickerBtn;

@property (nonatomic, strong) VCPiPHUDController *pipHUD;

@property (nonatomic, weak, nullable) VCGlassButton *primaryRunBtn;
@property (nonatomic, weak, nullable) VCGlassButton *stopBtn;
@property (nonatomic, weak, nullable) VCGlassButton *islandToggleBtn;
@property (nonatomic, weak, nullable) VCGlassButton *pipToggleBtn;
@property (nonatomic, weak, nullable) UILabel *liveStatusLabel;
@property (nonatomic, weak, nullable) UILabel *liveCycleValueLabel;
@property (nonatomic, weak, nullable) UILabel *liveElapsedValueLabel;
@property (nonatomic, weak, nullable) UILabel *jitterCaptionLabel;
@property (nonatomic, weak, nullable) UILabel *volumeCaptionLabel;

@property (nonatomic, assign) NSInteger currentTab;
@property (nonatomic, copy, nullable) NSString *recordingTargetKey;
@property (nonatomic, assign) BOOL wasEngineActive;

@end

@implementation VCMainViewController

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleDarkContent;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.94 green:0.97 blue:1.0 alpha:1.0];
    self.currentTab = 0;

    // 1. Bright sky-blue & porcelain-white luminous aurora backdrop
    self.auroraView = [[VCAuroraBackgroundView alloc] initWithFrame:self.view.bounds];
    self.auroraView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.auroraView];

    // 2. Picture-in-Picture HUD controller
    self.pipHUD = [[VCPiPHUDController alloc] init];

    // 3. Top Header
    UIView *header = [[UIView alloc] init];
    header.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:header];

    self.navTitleLabel = [[UILabel alloc] init];
    self.navTitleLabel.text = @"灵动声控";
    self.navTitleLabel.font = [UIFont systemFontOfSize:28 weight:UIFontWeightBold];
    self.navTitleLabel.textColor = [VCGlassKit deepNavyText];
    self.navTitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [header addSubview:self.navTitleLabel];

    self.navSubtitleLabel = [[UILabel alloc] init];
    self.navSubtitleLabel.text = [VCGlassKit supportsNativeLiquidGlass]
        ? @"iOS 27 Liquid Glass · 蓝白液态玻璃"
        : @"纯录音自动声控 · 画中画悬浮";
    self.navSubtitleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    self.navSubtitleLabel.textColor = [VCGlassKit secondarySlateText];
    self.navSubtitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [header addSubview:self.navSubtitleLabel];

    self.presetPickerBtn = [[VCGlassButton alloc] initWithTitle:[VCRoutineStore sharedStore].activePreset.name
                                                     symbolName:@"chevron.up.chevron.down"
                                                      tintColor:[UIColor colorWithWhite:1.0 alpha:0.82]
                                                foregroundColor:[VCGlassKit primaryBlue]];
    self.presetPickerBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    self.presetPickerBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [self.presetPickerBtn addTarget:self action:@selector(showPresetActionSheet) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:self.presetPickerBtn];

    // 4. Main ScrollView
    self.scrollView = [[UIScrollView alloc] init];
    self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.showsVerticalScrollIndicator = NO;
    self.scrollView.contentInset = UIEdgeInsetsMake(6, 0, 108, 0);
    [VCGlassKit applyModernScrollEdgeEffects:self.scrollView];
    [self.view addSubview:self.scrollView];

    self.contentStack = [[UIStackView alloc] init];
    self.contentStack.axis = UILayoutConstraintAxisVertical;
    self.contentStack.spacing = 16.0;
    self.contentStack.alignment = UIStackViewAlignmentFill;
    self.contentStack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.scrollView addSubview:self.contentStack];

    // 5. Floating Blue & White Liquid Glass bottom capsule Tab Bar
    self.glassTabBar = [[VCGlassTabBar alloc] initWithTitles:@[@"主控台", @"口令录音", @"配置向导"]
                                                     symbols:@[@"waveform.circle.fill", @"mic.fill", @"sparkles"]];
    self.glassTabBar.translatesAutoresizingMaskIntoConstraints = NO;
    __weak typeof(self) weakSelf = self;
    self.glassTabBar.onSelectTab = ^(NSInteger idx) {
        weakSelf.currentTab = idx;
        [weakSelf rebuildCurrentTabAnimated:YES];
    };
    [self.view addSubview:self.glassTabBar];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [header.topAnchor constraintEqualToAnchor:safe.topAnchor constant:8],
        [header.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:20],
        [header.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-20],
        [header.heightAnchor constraintEqualToConstant:56],

        [self.navTitleLabel.topAnchor constraintEqualToAnchor:header.topAnchor],
        [self.navTitleLabel.leadingAnchor constraintEqualToAnchor:header.leadingAnchor],

        [self.navSubtitleLabel.topAnchor constraintEqualToAnchor:self.navTitleLabel.bottomAnchor constant:2],
        [self.navSubtitleLabel.leadingAnchor constraintEqualToAnchor:header.leadingAnchor],

        [self.presetPickerBtn.centerYAnchor constraintEqualToAnchor:header.centerYAnchor],
        [self.presetPickerBtn.trailingAnchor constraintEqualToAnchor:header.trailingAnchor],
        [self.presetPickerBtn.heightAnchor constraintEqualToConstant:36],
        [self.presetPickerBtn.widthAnchor constraintLessThanOrEqualToConstant:156],

        [self.scrollView.topAnchor constraintEqualToAnchor:header.bottomAnchor constant:6],
        [self.scrollView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.scrollView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.scrollView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [self.contentStack.topAnchor constraintEqualToAnchor:self.scrollView.topAnchor constant:8],
        [self.contentStack.leadingAnchor constraintEqualToAnchor:self.scrollView.leadingAnchor constant:18],
        [self.contentStack.trailingAnchor constraintEqualToAnchor:self.scrollView.trailingAnchor constant:-18],
        [self.contentStack.bottomAnchor constraintEqualToAnchor:self.scrollView.bottomAnchor constant:-16],
        [self.contentStack.widthAnchor constraintEqualToAnchor:self.scrollView.widthAnchor constant:-36],

        [self.glassTabBar.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:22],
        [self.glassTabBar.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-22],
        [self.glassTabBar.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-10],
        [self.glassTabBar.heightAnchor constraintEqualToConstant:62],
    ]];

    [self bindEngineAndPiP];
    [self rebuildCurrentTabAnimated:NO];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self.pipHUD prepareIfNeeded];
    [self.pipHUD renderSnapshot:[VCVoiceEngine sharedEngine].latestSnapshot];
}

- (void)bindEngineAndPiP {
    __weak typeof(self) weakSelf = self;

    [VCVoiceEngine sharedEngine].onSnapshotUpdated = ^(VCEngineSnapshot *snap) {
        [weakSelf applyLiveSnapshot:snap];
        [weakSelf.pipHUD renderSnapshot:snap];
        [weakSelf syncDynamicIslandWithSnapshot:snap];
    };

    self.pipHUD.onPiPStateChanged = ^(BOOL active) {
        [weakSelf.pipToggleBtn updateTitle:active ? @"关闭悬浮窗" : @"画中画悬浮窗"
                                symbolName:active ? @"pip.exit" : @"pip.enter"
                                 tintColor:active
                                    ? [UIColor colorWithRed:0.00 green:0.48 blue:1.00 alpha:0.95]
                                    : [UIColor colorWithRed:0.88 green:0.94 blue:1.00 alpha:0.86]
                           foregroundColor:active ? [UIColor whiteColor] : [VCGlassKit primaryBlue]];
    };

    self.pipHUD.onUserToggledPlayPauseFromPiP = ^(BOOL shouldPlay) {
        VCVoiceEngine *eng = [VCVoiceEngine sharedEngine];
        if (shouldPlay) {
            if (eng.state == VCEngineStatePaused) {
                [eng resume];
            } else if (eng.state == VCEngineStateIdle) {
                [eng startWithPreset:[VCRoutineStore sharedStore].activePreset errorReason:nil];
            }
        } else {
            if (eng.state == VCEngineStateRunning || eng.state == VCEngineStateCountdown) {
                [eng pause];
            }
        }
    };

#if VC_HAS_DYNAMIC_ISLAND
    VCLiveActivityManager *island = [VCLiveActivityManager shared];
    island.onTogglePauseResume = ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            VCVoiceEngine *eng = [VCVoiceEngine sharedEngine];
            if (eng.state == VCEngineStateRunning || eng.state == VCEngineStateCountdown) {
                [eng pause];
            } else if (eng.state == VCEngineStatePaused) {
                [eng resume];
            } else {
                [eng startWithPreset:[VCRoutineStore sharedStore].activePreset errorReason:nil];
            }
        });
    };
    island.onStopRequested = ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            [[VCVoiceEngine sharedEngine] stopWithNote:@"已通过灵动岛停止并关闭语音控制" triggerVoiceControlOff:YES];
            [[VCLiveActivityManager shared] endWithStatusNote:@"已停止挂机并关闭语音控制"];
        });
    };
    island.onActivityStateChanged = ^(BOOL active) {
        [weakSelf refreshDynamicIslandButtonWithActive:active];
    };
#endif
}

#pragma mark - Tab Switching

- (void)rebuildCurrentTabAnimated:(BOOL)animated {
    VCRoutinePreset *preset = [VCRoutineStore sharedStore].activePreset;
    [self.presetPickerBtn updateTitle:preset.name
                           symbolName:@"chevron.up.chevron.down"
                            tintColor:[UIColor colorWithWhite:1.0 alpha:0.82]
                      foregroundColor:[VCGlassKit primaryBlue]];

    for (UIView *sub in [self.contentStack.arrangedSubviews copy]) {
        [self.contentStack removeArrangedSubview:sub];
        [sub removeFromSuperview];
    }

    if (self.currentTab == 0) {
        [self buildDashboardTabForPreset:preset];
        [self applyLiveSnapshot:[VCVoiceEngine sharedEngine].latestSnapshot];
    } else if (self.currentTab == 1) {
        [self buildRecordingStudioTabForPreset:preset];
    } else {
        [self buildSetupGuideTabForPreset:preset];
    }

    if (animated) {
        self.contentStack.alpha = 0.0;
        self.contentStack.transform = CGAffineTransformMakeTranslation(0, 10);
        [UIView animateWithDuration:0.26 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
            self.contentStack.alpha = 1.0;
            self.contentStack.transform = CGAffineTransformIdentity;
        } completion:nil];
        [self.scrollView setContentOffset:CGPointMake(0, -self.scrollView.contentInset.top) animated:NO];
    }
}

#pragma mark - Blue & White Glass Card Helpers

- (UIView *)makeGlassCardWithStack:(UIStackView * __autoreleasing *)outStack tint:(nullable UIColor *)tint {
    UIView *shadowWrap = [[UIView alloc] init];
    shadowWrap.layer.shadowColor = [UIColor colorWithRed:0.06 green:0.24 blue:0.62 alpha:1.0].CGColor;
    shadowWrap.layer.shadowOpacity = 0.09;
    shadowWrap.layer.shadowRadius = 16.0;
    shadowWrap.layer.shadowOffset = CGSizeMake(0, 6);

    UIVisualEffectView *card = [VCGlassKit glassSurfaceWithCornerRadius:26.0
                                                                  style:VCGlassStyleRegular
                                                              tintColor:tint
                                                            interactive:NO];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    [shadowWrap addSubview:card];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 12.0;
    stack.alignment = UIStackViewAlignmentFill;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [card.contentView addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [card.topAnchor constraintEqualToAnchor:shadowWrap.topAnchor],
        [card.bottomAnchor constraintEqualToAnchor:shadowWrap.bottomAnchor],
        [card.leadingAnchor constraintEqualToAnchor:shadowWrap.leadingAnchor],
        [card.trailingAnchor constraintEqualToAnchor:shadowWrap.trailingAnchor],

        [stack.topAnchor constraintEqualToAnchor:card.contentView.topAnchor constant:18],
        [stack.bottomAnchor constraintEqualToAnchor:card.contentView.bottomAnchor constant:-18],
        [stack.leadingAnchor constraintEqualToAnchor:card.contentView.leadingAnchor constant:18],
        [stack.trailingAnchor constraintEqualToAnchor:card.contentView.trailingAnchor constant:-18],
    ]];

    if (outStack) *outStack = stack;
    return shadowWrap;
}

- (UIView *)makeStatTileWithTitle:(NSString *)title valueLabel:(UILabel * __autoreleasing *)outValueLabel {
    UIVisualEffectView *tile = [VCGlassKit glassSurfaceWithCornerRadius:18.0
                                                                  style:VCGlassStyleClear
                                                              tintColor:[UIColor colorWithRed:0.91 green:0.96 blue:1.00 alpha:0.65]
                                                            interactive:NO];
    UILabel *valLbl = [[UILabel alloc] init];
    valLbl.font = [UIFont monospacedDigitSystemFontOfSize:22 weight:UIFontWeightBold];
    valLbl.textColor = [VCGlassKit primaryBlue];
    valLbl.text = @"0";

    UILabel *capLbl = [[UILabel alloc] init];
    capLbl.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightMedium];
    capLbl.textColor = [VCGlassKit secondarySlateText];
    capLbl.text = title;

    UIStackView *st = [[UIStackView alloc] initWithArrangedSubviews:@[valLbl, capLbl]];
    st.axis = UILayoutConstraintAxisVertical;
    st.spacing = 2.0;
    st.alignment = UIStackViewAlignmentCenter;
    st.translatesAutoresizingMaskIntoConstraints = NO;
    [tile.contentView addSubview:st];

    [NSLayoutConstraint activateConstraints:@[
        [st.topAnchor constraintEqualToAnchor:tile.contentView.topAnchor constant:12],
        [st.bottomAnchor constraintEqualToAnchor:tile.contentView.bottomAnchor constant:-12],
        [st.leadingAnchor constraintEqualToAnchor:tile.contentView.leadingAnchor constant:8],
        [st.trailingAnchor constraintEqualToAnchor:tile.contentView.trailingAnchor constant:-8],
    ]];

    if (outValueLabel) *outValueLabel = valLbl;
    return tile;
}

- (UIButton *)makeChipButton:(NSString *)title active:(BOOL)active tag:(NSInteger)tag action:(SEL)action {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.tag = tag;
    [btn setTitle:title forState:UIControlStateNormal];
    [btn setTitleColor:(active ? [UIColor whiteColor] : [VCGlassKit primaryBlue]) forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
    btn.backgroundColor = active
        ? [VCGlassKit primaryBlue]
        : [[VCGlassKit primaryBlue] colorWithAlphaComponent:0.10];
    btn.layer.cornerRadius = 14.0;
    btn.layer.cornerCurve = kCACornerCurveContinuous;
    btn.contentEdgeInsets = UIEdgeInsetsMake(7, 8, 7, 8);
    [btn addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return btn;
}

- (UIView *)makeSwitchRowWithTitle:(NSString *)title subtitle:(NSString *)subtitle isOn:(BOOL)on action:(SEL)action {
    UIStackView *textStack = [[UIStackView alloc] init];
    textStack.axis = UILayoutConstraintAxisVertical;
    textStack.spacing = 2.0;

    UILabel *t = [[UILabel alloc] init];
    t.text = title;
    t.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    t.textColor = [VCGlassKit deepNavyText];

    UILabel *sub = [[UILabel alloc] init];
    sub.text = subtitle;
    sub.font = [UIFont systemFontOfSize:11.5];
    sub.textColor = [VCGlassKit secondarySlateText];
    sub.numberOfLines = 0;

    [textStack addArrangedSubview:t];
    [textStack addArrangedSubview:sub];

    UISwitch *sw = [[UISwitch alloc] init];
    sw.on = on;
    sw.onTintColor = [VCGlassKit primaryBlue];
    [sw addTarget:self action:action forControlEvents:UIControlEventValueChanged];
    [sw setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[textStack, sw]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentCenter;
    row.spacing = 10.0;
    return row;
}

#pragma mark - Tab 0: Dashboard

- (void)buildDashboardTabForPreset:(VCRoutinePreset *)preset {
    // Card 1: Live Blue & White PiP Preview + Transport Controls
    UIStackView *heroStack = nil;
    UIView *heroCard = [self makeGlassCardWithStack:&heroStack tint:nil];

    UIView *pipWrap = [[UIView alloc] init];
    pipWrap.layer.cornerRadius = 18.0;
    pipWrap.layer.cornerCurve = kCACornerCurveContinuous;
    pipWrap.layer.borderWidth = 1.0;
    pipWrap.layer.borderColor = [[VCGlassKit primaryBlue] colorWithAlphaComponent:0.16].CGColor;
    pipWrap.clipsToBounds = YES;
    pipWrap.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *preview = self.pipHUD.previewContainerView;
    [preview removeFromSuperview];
    preview.translatesAutoresizingMaskIntoConstraints = NO;
    [pipWrap addSubview:preview];

    [NSLayoutConstraint activateConstraints:@[
        [pipWrap.heightAnchor constraintEqualToConstant:124],
        [preview.topAnchor constraintEqualToAnchor:pipWrap.topAnchor],
        [preview.bottomAnchor constraintEqualToAnchor:pipWrap.bottomAnchor],
        [preview.leadingAnchor constraintEqualToAnchor:pipWrap.leadingAnchor],
        [preview.trailingAnchor constraintEqualToAnchor:pipWrap.trailingAnchor],
    ]];
    [heroStack addArrangedSubview:pipWrap];

    UILabel *statusLbl = [[UILabel alloc] init];
    statusLbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    statusLbl.textColor = [VCGlassKit secondarySlateText];
    statusLbl.textAlignment = NSTextAlignmentCenter;
    statusLbl.numberOfLines = 2;
    statusLbl.text = @"待机中 · 点开始后将自动开启语音控制";
    self.liveStatusLabel = statusLbl;
    [heroStack addArrangedSubview:statusLbl];

    UIStackView *btnRow = [[UIStackView alloc] init];
    btnRow.axis = UILayoutConstraintAxisHorizontal;
    btnRow.spacing = 10.0;
    btnRow.distribution = UIStackViewDistributionFillProportionally;

    VCGlassButton *runBtn = [[VCGlassButton alloc] initWithTitle:@"开始挂机"
                                                      symbolName:@"play.fill"
                                                       tintColor:[VCGlassKit primaryBlue]
                                                 foregroundColor:[UIColor whiteColor]];
    [runBtn addTarget:self action:@selector(tapPrimaryRun) forControlEvents:UIControlEventTouchUpInside];
    [runBtn.heightAnchor constraintEqualToConstant:52].active = YES;
    self.primaryRunBtn = runBtn;

    VCGlassButton *stopBtn = [[VCGlassButton alloc] initWithTitle:@"停止"
                                                       symbolName:@"stop.fill"
                                                        tintColor:[UIColor colorWithRed:1.00 green:0.91 blue:0.91 alpha:0.90]
                                                  foregroundColor:[UIColor colorWithRed:0.86 green:0.18 blue:0.18 alpha:1.0]];
    [stopBtn addTarget:self action:@selector(tapStop) forControlEvents:UIControlEventTouchUpInside];
    [stopBtn.heightAnchor constraintEqualToConstant:52].active = YES;
    [stopBtn.widthAnchor constraintEqualToConstant:104].active = YES;
    self.stopBtn = stopBtn;

    [btnRow addArrangedSubview:runBtn];
    [btnRow addArrangedSubview:stopBtn];
    [heroStack addArrangedSubview:btnRow];

    UIStackView *hudRow = [[UIStackView alloc] init];
    hudRow.axis = UILayoutConstraintAxisHorizontal;
    hudRow.spacing = 10.0;
    hudRow.distribution = UIStackViewDistributionFillEqually;

    BOOL islandOn = [self isDynamicIslandActive];
    VCGlassButton *islandBtn = [[VCGlassButton alloc] initWithTitle:(islandOn ? @"关闭灵动岛" : @"开启灵动岛")
                                                         symbolName:@"rectangle.topthird.inset.filled"
                                                          tintColor:islandOn
                                                                ? [VCGlassKit primaryBlue]
                                                                : [UIColor colorWithRed:0.88 green:0.94 blue:1.00 alpha:0.90]
                                                    foregroundColor:islandOn ? [UIColor whiteColor] : [VCGlassKit primaryBlue]];
    islandBtn.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [islandBtn addTarget:self action:@selector(tapToggleDynamicIsland) forControlEvents:UIControlEventTouchUpInside];
    [islandBtn.heightAnchor constraintEqualToConstant:46].active = YES;
    self.islandToggleBtn = islandBtn;

    VCGlassButton *pipBtn = [[VCGlassButton alloc] initWithTitle:self.pipHUD.isPiPActive ? @"关闭悬浮窗" : @"画中画悬浮窗"
                                                      symbolName:self.pipHUD.isPiPActive ? @"pip.exit" : @"pip.enter"
                                                       tintColor:self.pipHUD.isPiPActive
                                                            ? [VCGlassKit primaryBlue]
                                                            : [UIColor colorWithRed:0.92 green:0.96 blue:1.00 alpha:0.86]
                                                 foregroundColor:self.pipHUD.isPiPActive ? [UIColor whiteColor] : [VCGlassKit primaryBlue]];
    pipBtn.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [pipBtn addTarget:self action:@selector(tapTogglePiP) forControlEvents:UIControlEventTouchUpInside];
    [pipBtn.heightAnchor constraintEqualToConstant:46].active = YES;
    self.pipToggleBtn = pipBtn;

    [hudRow addArrangedSubview:islandBtn];
    [hudRow addArrangedSubview:pipBtn];
    [heroStack addArrangedSubview:hudRow];

    UIStackView *statsRow = [[UIStackView alloc] init];
    statsRow.axis = UILayoutConstraintAxisHorizontal;
    statsRow.spacing = 10.0;
    statsRow.distribution = UIStackViewDistributionFillEqually;

    UILabel *cVal = nil, *eVal = nil;
    UIView *cTile = [self makeStatTileWithTitle:@"已完成循环" valueLabel:&cVal];
    UIView *eTile = [self makeStatTileWithTitle:@"已运行时间" valueLabel:&eVal];
    self.liveCycleValueLabel = cVal;
    self.liveElapsedValueLabel = eVal;
    [statsRow addArrangedSubview:cTile];
    [statsRow addArrangedSubview:eTile];
    [heroStack addArrangedSubview:statsRow];

    [self.contentStack addArrangedSubview:heroCard];

    // Card 2: Automatic Voice Control On/Off Linkage
    UIStackView *autoStack = nil;
    UIView *autoCard = [self makeGlassCardWithStack:&autoStack
                                               tint:[UIColor colorWithRed:0.94 green:0.98 blue:1.00 alpha:0.78]];

    UILabel *autoHdr = [[UILabel alloc] init];
    autoHdr.text = @"语音控制自动开关联动";
    autoHdr.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    autoHdr.textColor = [VCGlassKit deepNavyText];
    [autoStack addArrangedSubview:autoHdr];

    NSString *onSub = [NSString stringWithFormat:@"点「开始挂机」时自动运行快捷指令「%@」", preset.enableShortcutName];
    [autoStack addArrangedSubview:[self makeSwitchRowWithTitle:@"开始时自动开启语音控制"
                                                      subtitle:onSub
                                                          isOn:preset.autoEnableVoiceControlOnStart
                                                        action:@selector(autoEnableSwitchChanged:)]];

    NSString *offSub = [preset hasValidStopVoiceClip]
        ? [NSString stringWithFormat:@"前台调用「%@」· 后台定时结束播报关闭录音 (%.1fs)",
           preset.disableShortcutName, preset.stopVoiceClipDuration]
        : [NSString stringWithFormat:@"前台调用「%@」· 请在「口令录音」录一句「关闭语音控制」供后台自动关",
           preset.disableShortcutName];
    [autoStack addArrangedSubview:[self makeSwitchRowWithTitle:@"停止时自动关闭语音控制"
                                                      subtitle:offSub
                                                          isOn:preset.autoDisableVoiceControlOnStop
                                                        action:@selector(autoDisableSwitchChanged:)]];

    // One-tap iCloud Shortcut install buttons
    UIStackView *installRow = [[UIStackView alloc] init];
    installRow.axis = UILayoutConstraintAxisHorizontal;
    installRow.spacing = 8.0;
    installRow.distribution = UIStackViewDistributionFillEqually;

    VCGlassButton *addEnableBtn = [[VCGlassButton alloc] initWithTitle:@"一键添加开启指令"
                                                            symbolName:@"plus.app.fill"
                                                             tintColor:[UIColor colorWithRed:0.87 green:0.94 blue:1.00 alpha:0.92]
                                                       foregroundColor:[VCGlassKit primaryBlue]];
    addEnableBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [addEnableBtn.heightAnchor constraintEqualToConstant:40].active = YES;
    [addEnableBtn addTarget:self action:@selector(installEnableShortcutTapped) forControlEvents:UIControlEventTouchUpInside];

    VCGlassButton *addDisableBtn = [[VCGlassButton alloc] initWithTitle:@"一键添加关闭指令"
                                                             symbolName:@"plus.app.fill"
                                                              tintColor:[UIColor colorWithRed:0.92 green:0.95 blue:1.00 alpha:0.92]
                                                        foregroundColor:[UIColor colorWithRed:0.10 green:0.35 blue:0.82 alpha:1.0]];
    addDisableBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [addDisableBtn.heightAnchor constraintEqualToConstant:40].active = YES;
    [addDisableBtn addTarget:self action:@selector(installDisableShortcutTapped) forControlEvents:UIControlEventTouchUpInside];

    [installRow addArrangedSubview:addEnableBtn];
    [installRow addArrangedSubview:addDisableBtn];
    [autoStack addArrangedSubview:installRow];

    UIStackView *vcActionRow = [[UIStackView alloc] init];
    vcActionRow.axis = UILayoutConstraintAxisHorizontal;
    vcActionRow.spacing = 8.0;
    vcActionRow.distribution = UIStackViewDistributionFillEqually;

    NSString *stopJumpTitle = [preset hasValidStopVoiceClip]
        ? [NSString stringWithFormat:@"🎙 关闭音已录 (%.1fs)", MAX(0.3, preset.stopVoiceClipDuration)]
        : @"🎙 去录「关闭语音控制」";
    UIButton *jumpStopRecBtn = [self makeChipButton:stopJumpTitle
                                             active:![preset hasValidStopVoiceClip]
                                                tag:0
                                             action:@selector(jumpToStopClipCardTapped)];
    UIButton *editNamesBtn = [self makeChipButton:@"改快捷指令名" active:NO tag:0 action:@selector(editShortcutNamesTapped)];
    [vcActionRow addArrangedSubview:jumpStopRecBtn];
    [vcActionRow addArrangedSubview:editNamesBtn];

    if ([preset hasValidStopVoiceClip]) {
        UIButton *testStopBtn = [self makeChipButton:@"🔊 试播关闭音" active:NO tag:0 action:@selector(testStopClipTapped)];
        [vcActionRow addArrangedSubview:testStopBtn];
    }
    [autoStack addArrangedSubview:vcActionRow];

    [self.contentStack addArrangedSubview:autoCard];

    // Card 3: Anti-Detection Jitter & Playback Volume
    UIStackView *tuneStack = nil;
    UIView *tuneCard = [self makeGlassCardWithStack:&tuneStack tint:nil];

    UILabel *tuneHdr = [[UILabel alloc] init];
    tuneHdr.text = @"防检测与录音播报参数";
    tuneHdr.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    tuneHdr.textColor = [VCGlassKit deepNavyText];
    [tuneStack addArrangedSubview:tuneHdr];

    UILabel *jLbl = [[UILabel alloc] init];
    jLbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    jLbl.textColor = [VCGlassKit secondarySlateText];
    jLbl.text = [NSString stringWithFormat:@"随机时间抖动: ±%.0f%%（避免固定节奏）", preset.timeJitterPercent * 100.0];
    self.jitterCaptionLabel = jLbl;
    [tuneStack addArrangedSubview:jLbl];

    UISlider *jSlider = [[UISlider alloc] init];
    jSlider.minimumValue = 0.0;
    jSlider.maximumValue = 0.40;
    jSlider.value = (float)preset.timeJitterPercent;
    jSlider.minimumTrackTintColor = [VCGlassKit primaryBlue];
    [jSlider addTarget:self action:@selector(jitterSliderChanged:) forControlEvents:UIControlEventValueChanged];
    [tuneStack addArrangedSubview:jSlider];

    UILabel *vLbl = [[UILabel alloc] init];
    vLbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    vLbl.textColor = [VCGlassKit secondarySlateText];
    vLbl.text = [NSString stringWithFormat:@"录音播报音量: %.0f%%（建议外放 35%%~65%%）", preset.playbackVolume * 100.0];
    self.volumeCaptionLabel = vLbl;
    [tuneStack addArrangedSubview:vLbl];

    UISlider *vSlider = [[UISlider alloc] init];
    vSlider.minimumValue = 0.20;
    vSlider.maximumValue = 1.0;
    vSlider.value = preset.playbackVolume;
    vSlider.minimumTrackTintColor = [UIColor colorWithRed:0.15 green:0.65 blue:1.00 alpha:1.0];
    [vSlider addTarget:self action:@selector(volumeSliderChanged:) forControlEvents:UIControlEventValueChanged];
    [tuneStack addArrangedSubview:vSlider];

    [self.contentStack addArrangedSubview:tuneCard];

    // Card 4: Countdown & Auto-Stop Limits
    UIStackView *limitStack = nil;
    UIView *limitCard = [self makeGlassCardWithStack:&limitStack tint:nil];

    UILabel *limHdr = [[UILabel alloc] init];
    limHdr.text = @"切屏缓冲与定时自动停止";
    limHdr.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    limHdr.textColor = [VCGlassKit deepNavyText];
    [limitStack addArrangedSubview:limHdr];

    UILabel *sdLbl = [[UILabel alloc] init];
    sdLbl.text = @"启动前切屏倒计时（给开启语音控制+进游戏留时间）";
    sdLbl.font = [UIFont systemFontOfSize:12];
    sdLbl.textColor = [VCGlassKit secondarySlateText];
    sdLbl.numberOfLines = 0;
    [limitStack addArrangedSubview:sdLbl];

    UIStackView *sdRow = [[UIStackView alloc] init];
    sdRow.axis = UILayoutConstraintAxisHorizontal;
    sdRow.spacing = 8.0;
    sdRow.distribution = UIStackViewDistributionFillEqually;
    for (NSNumber *s in @[@3, @5, @8, @10]) {
        NSString *t = [NSString stringWithFormat:@"%ld 秒", (long)s.integerValue];
        [sdRow addArrangedSubview:[self makeChipButton:t active:(preset.startDelaySeconds == s.integerValue) tag:s.integerValue action:@selector(startDelayChipTapped:)]];
    }
    [limitStack addArrangedSubview:sdRow];

    UILabel *mcLbl = [[UILabel alloc] init];
    mcLbl.text = @"最大循环轮数（到达后自动停止并关闭语音控制）";
    mcLbl.font = [UIFont systemFontOfSize:12];
    mcLbl.textColor = [VCGlassKit secondarySlateText];
    [limitStack addArrangedSubview:mcLbl];

    UIStackView *mcRow = [[UIStackView alloc] init];
    mcRow.axis = UILayoutConstraintAxisHorizontal;
    mcRow.spacing = 8.0;
    mcRow.distribution = UIStackViewDistributionFillEqually;
    for (NSNumber *c in @[@0, @30, @100, @300]) {
        NSString *t = c.integerValue == 0 ? @"无限" : [NSString stringWithFormat:@"%ld 轮", (long)c.integerValue];
        [mcRow addArrangedSubview:[self makeChipButton:t active:(preset.maxCycles == c.integerValue) tag:c.integerValue action:@selector(maxCyclesChipTapped:)]];
    }
    [limitStack addArrangedSubview:mcRow];

    UILabel *mmLbl = [[UILabel alloc] init];
    mmLbl.text = @"定时自动停止（到达后自动停止并关闭语音控制）";
    mmLbl.font = [UIFont systemFontOfSize:12];
    mmLbl.textColor = [VCGlassKit secondarySlateText];
    [limitStack addArrangedSubview:mmLbl];

    UIStackView *mmRow = [[UIStackView alloc] init];
    mmRow.axis = UILayoutConstraintAxisHorizontal;
    mmRow.spacing = 8.0;
    mmRow.distribution = UIStackViewDistributionFillEqually;
    for (NSNumber *m in @[@0, @15, @30, @60]) {
        NSString *t = m.integerValue == 0 ? @"不限" : [NSString stringWithFormat:@"%ld 分钟", (long)m.integerValue];
        [mmRow addArrangedSubview:[self makeChipButton:t active:(preset.maxMinutes == m.integerValue) tag:m.integerValue action:@selector(maxMinutesChipTapped:)]];
    }
    [limitStack addArrangedSubview:mmRow];

    [self.contentStack addArrangedSubview:limitCard];
}

#pragma mark - Tab 1: Pure Recording Studio

- (UIView *)makeCardIconBadgeWithSymbol:(NSString *)symbolName tintColor:(UIColor *)tintColor {
    UIView *badge = [[UIView alloc] init];
    badge.backgroundColor = [tintColor colorWithAlphaComponent:0.13];
    badge.layer.cornerRadius = 11.0;
    badge.layer.cornerCurve = kCACornerCurveContinuous;
    badge.translatesAutoresizingMaskIntoConstraints = NO;

    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:18.0 weight:UIImageSymbolWeightSemibold];
    UIImageView *iv = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbolName withConfiguration:cfg]];
    iv.tintColor = tintColor;
    iv.contentMode = UIViewContentModeScaleAspectFit;
    iv.translatesAutoresizingMaskIntoConstraints = NO;
    [badge addSubview:iv];

    [NSLayoutConstraint activateConstraints:@[
        [badge.widthAnchor constraintEqualToConstant:34.0],
        [badge.heightAnchor constraintEqualToConstant:34.0],
        [iv.centerXAnchor constraintEqualToAnchor:badge.centerXAnchor],
        [iv.centerYAnchor constraintEqualToAnchor:badge.centerYAnchor],
    ]];
    return badge;
}

- (void)buildRecordingStudioTabForPreset:(VCRoutinePreset *)preset {
    UIStackView *topRow = [[UIStackView alloc] init];
    topRow.axis = UILayoutConstraintAxisHorizontal;
    topRow.spacing = 10.0;
    topRow.distribution = UIStackViewDistributionFillEqually;

    VCGlassButton *addStepBtn = [[VCGlassButton alloc] initWithTitle:@"添加录音步骤"
                                                          symbolName:@"plus.circle.fill"
                                                           tintColor:[VCGlassKit primaryBlue]
                                                     foregroundColor:[UIColor whiteColor]];
    [addStepBtn.heightAnchor constraintEqualToConstant:48].active = YES;
    [addStepBtn addTarget:self action:@selector(addStepTapped) forControlEvents:UIControlEventTouchUpInside];

    VCGlassButton *newPresetBtn = [[VCGlassButton alloc] initWithTitle:@"新建方案"
                                                            symbolName:@"folder.badge.plus"
                                                             tintColor:[UIColor colorWithWhite:1.0 alpha:0.86]
                                                       foregroundColor:[VCGlassKit primaryBlue]];
    [newPresetBtn.heightAnchor constraintEqualToConstant:48].active = YES;
    [newPresetBtn addTarget:self action:@selector(createNewPresetTapped) forControlEvents:UIControlEventTouchUpInside];

    [topRow addArrangedSubview:addStepBtn];
    [topRow addArrangedSubview:newPresetBtn];
    [self.contentStack addArrangedSubview:topRow];

    UILabel *tip = [[UILabel alloc] init];
    tip.text = @"纯真人录音模式：在下方「主手势口令」与「关闭语音控制」卡片中分别点「点击开始录制声音」，清晰念出口令（约 1 秒）再点停止即可保存。";
    tip.font = [UIFont systemFontOfSize:12.5];
    tip.textColor = [VCGlassKit secondarySlateText];
    tip.numberOfLines = 0;
    [self.contentStack addArrangedSubview:tip];

    // 1. Gesture step cards (#1 主手势口令, etc.)
    for (NSUInteger i = 0; i < preset.steps.count; i++) {
        VCVoiceStep *step = preset.steps[i];
        BOOL isRecThis = [self.recordingTargetKey isEqualToString:step.stepId];
        BOOL hasRec = [step hasValidRecording];
        UIColor *accent = isRecThis
            ? [UIColor colorWithRed:0.92 green:0.22 blue:0.22 alpha:1.0]
            : [VCGlassKit primaryBlue];

        UIStackView *sStack = nil;
        UIColor *cardTint = isRecThis
            ? [UIColor colorWithRed:1.00 green:0.91 blue:0.91 alpha:0.88]
            : (hasRec ? [UIColor colorWithRed:0.93 green:0.98 blue:1.00 alpha:0.82] : nil);
        UIView *card = [self makeGlassCardWithStack:&sStack tint:cardTint];

        UIStackView *hdr = [[UIStackView alloc] init];
        hdr.axis = UILayoutConstraintAxisHorizontal;
        hdr.alignment = UIStackViewAlignmentCenter;
        hdr.spacing = 10.0;

        UIView *iconBadge = [self makeCardIconBadgeWithSymbol:@"waveform.circle.fill" tintColor:accent];

        UILabel *title = [[UILabel alloc] init];
        title.text = [NSString stringWithFormat:@"#%lu 「%@」", (unsigned long)(i + 1), step.label];
        title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
        title.textColor = [VCGlassKit deepNavyText];

        UISwitch *sw = [[UISwitch alloc] init];
        sw.on = step.isEnabled;
        sw.tag = (NSInteger)i;
        sw.onTintColor = [VCGlassKit primaryBlue];
        [sw addTarget:self action:@selector(stepSwitchChanged:) forControlEvents:UIControlEventValueChanged];

        [hdr addArrangedSubview:iconBadge];
        [hdr addArrangedSubview:title];
        [hdr addArrangedSubview:sw];
        [sStack addArrangedSubview:hdr];

        UILabel *meta = [[UILabel alloc] init];
        if (isRecThis) {
            meta.text = @"🔴 正在录音... 请清晰念出你的语音控制口令";
            meta.textColor = [UIColor colorWithRed:0.88 green:0.18 blue:0.18 alpha:1.0];
        } else if (hasRec) {
            meta.text = [NSString stringWithFormat:@"🎙 已录音 (%.1fs)  ·  播报后等待 %.1f 秒",
                         MAX(0.3, step.recordingDuration), step.waitAfterSeconds];
            meta.textColor = [VCGlassKit primaryBlue];
        } else {
            meta.text = [NSString stringWithFormat:@"⚠ 尚未录制声音  ·  播报后等待 %.1f 秒", step.waitAfterSeconds];
            meta.textColor = [UIColor colorWithRed:0.82 green:0.46 blue:0.04 alpha:1.0];
        }
        meta.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        [sStack addArrangedSubview:meta];

        VCGlassButton *recMainBtn = [[VCGlassButton alloc]
            initWithTitle:(isRecThis ? @"停止并保存录音" : (hasRec ? @"重新录制声音" : @"点击开始录制声音"))
               symbolName:(isRecThis ? @"stop.circle.fill" : @"mic.circle.fill")
                tintColor:accent
          foregroundColor:[UIColor whiteColor]];
        recMainBtn.tag = (NSInteger)i;
        [recMainBtn.heightAnchor constraintEqualToConstant:46].active = YES;
        [recMainBtn addTarget:self action:@selector(recordStepVoiceTapped:) forControlEvents:UIControlEventTouchUpInside];
        [sStack addArrangedSubview:recMainBtn];

        UIStackView *actions = [[UIStackView alloc] init];
        actions.axis = UILayoutConstraintAxisHorizontal;
        actions.spacing = 8.0;
        actions.distribution = UIStackViewDistributionFillEqually;

        UIButton *testBtn = [self makeChipButton:@"🔊 试播录音" active:NO tag:(NSInteger)i action:@selector(testStepTapped:)];
        testBtn.alpha = hasRec ? 1.0 : 0.4;
        UIButton *editBtn = [self makeChipButton:@"改名/等待秒数" active:NO tag:(NSInteger)i action:@selector(editStepTapped:)];
        [actions addArrangedSubview:testBtn];
        [actions addArrangedSubview:editBtn];

        if (preset.steps.count > 1) {
            UIButton *delBtn = [self makeChipButton:@"删除" active:NO tag:(NSInteger)i action:@selector(deleteStepTapped:)];
            delBtn.backgroundColor = [UIColor colorWithRed:0.96 green:0.24 blue:0.24 alpha:0.12];
            [delBtn setTitleColor:[UIColor colorWithRed:0.84 green:0.18 blue:0.18 alpha:1.0] forState:UIControlStateNormal];
            [actions addArrangedSubview:delBtn];
        }
        [sStack addArrangedSubview:actions];

        [self.contentStack addArrangedSubview:card];
    }

    // 2. Equal-weight 「关闭语音控制」 recording card
    BOOL isRecStop = [self.recordingTargetKey isEqualToString:kStopClipRecordingSentinel];
    BOOL hasStopRec = [preset hasValidStopVoiceClip];
    UIColor *stopAccent = isRecStop
        ? [UIColor colorWithRed:0.92 green:0.22 blue:0.22 alpha:1.0]
        : [VCGlassKit primaryBlue];

    UIStackView *stopStack = nil;
    UIColor *stopCardTint = isRecStop
        ? [UIColor colorWithRed:1.00 green:0.91 blue:0.91 alpha:0.88]
        : (hasStopRec ? [UIColor colorWithRed:0.93 green:0.98 blue:1.00 alpha:0.82] : nil);
    UIView *stopCard = [self makeGlassCardWithStack:&stopStack tint:stopCardTint];

    UIStackView *stopHdr = [[UIStackView alloc] init];
    stopHdr.axis = UILayoutConstraintAxisHorizontal;
    stopHdr.alignment = UIStackViewAlignmentCenter;
    stopHdr.spacing = 10.0;

    UIView *stopBadge = [self makeCardIconBadgeWithSymbol:@"power.circle.fill" tintColor:stopAccent];

    UILabel *stopTitle = [[UILabel alloc] init];
    stopTitle.text = @"结束 「关闭语音控制」";
    stopTitle.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
    stopTitle.textColor = [VCGlassKit deepNavyText];

    UISwitch *stopSw = [[UISwitch alloc] init];
    stopSw.on = preset.autoDisableVoiceControlOnStop;
    stopSw.onTintColor = [VCGlassKit primaryBlue];
    [stopSw addTarget:self action:@selector(autoDisableSwitchChanged:) forControlEvents:UIControlEventValueChanged];

    [stopHdr addArrangedSubview:stopBadge];
    [stopHdr addArrangedSubview:stopTitle];
    [stopHdr addArrangedSubview:stopSw];
    [stopStack addArrangedSubview:stopHdr];

    UILabel *stopMeta = [[UILabel alloc] init];
    if (isRecStop) {
        stopMeta.text = @"🔴 正在录音... 请清晰念出「关闭语音控制」";
        stopMeta.textColor = [UIColor colorWithRed:0.88 green:0.18 blue:0.18 alpha:1.0];
    } else if (hasStopRec) {
        stopMeta.text = [NSString stringWithFormat:@"🎙 已录音 (%.1fs)  ·  挂机结束时自动播报关闭",
                         MAX(0.3, preset.stopVoiceClipDuration)];
        stopMeta.textColor = [VCGlassKit primaryBlue];
    } else {
        stopMeta.text = @"⚠ 尚未录制声音  ·  用于定时/定次结束时自动关闭声控";
        stopMeta.textColor = [UIColor colorWithRed:0.82 green:0.46 blue:0.04 alpha:1.0];
    }
    stopMeta.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    stopMeta.numberOfLines = 0;
    [stopStack addArrangedSubview:stopMeta];

    VCGlassButton *recStopMainBtn = [[VCGlassButton alloc]
        initWithTitle:(isRecStop ? @"停止并保存录音" : (hasStopRec ? @"重新录制关闭声音" : @"点击开始录制声音"))
           symbolName:(isRecStop ? @"stop.circle.fill" : @"mic.circle.fill")
            tintColor:stopAccent
      foregroundColor:[UIColor whiteColor]];
    [recStopMainBtn.heightAnchor constraintEqualToConstant:46].active = YES;
    [recStopMainBtn addTarget:self action:@selector(recordStopVoiceClipTapped) forControlEvents:UIControlEventTouchUpInside];
    [stopStack addArrangedSubview:recStopMainBtn];

    UIStackView *stopActions = [[UIStackView alloc] init];
    stopActions.axis = UILayoutConstraintAxisHorizontal;
    stopActions.spacing = 8.0;
    stopActions.distribution = UIStackViewDistributionFillEqually;

    UIButton *testStopBtn = [self makeChipButton:@"🔊 试播关闭音" active:NO tag:0 action:@selector(testStopClipTapped)];
    testStopBtn.alpha = hasStopRec ? 1.0 : 0.4;
    UIButton *editStopShortcutBtn = [self makeChipButton:@"改快捷指令名" active:NO tag:0 action:@selector(editShortcutNamesTapped)];
    [stopActions addArrangedSubview:testStopBtn];
    [stopActions addArrangedSubview:editStopShortcutBtn];
    [stopStack addArrangedSubview:stopActions];

    [self.contentStack addArrangedSubview:stopCard];
}

#pragma mark - Tab 2: Setup Guide

- (void)buildSetupGuideTabForPreset:(VCRoutinePreset *)preset {
    NSArray<NSDictionary *> *steps = @[
        @{
            @"num": @"01",
            @"title": @"一键添加两条语音控制快捷指令",
            @"body": @"直接点下方两个按钮，在系统弹窗里点「添加快捷指令」即可完成导入（只需导入一次，以后点「开始挂机」和「停止」都会自动触发）。\n小技巧：导入后可在「开启语音控制」里追加第 2 步「打开 App → 你的游戏」，点开始就能自动开声控并直达游戏！",
            @"tint": [UIColor colorWithRed:0.91 green:0.96 blue:1.00 alpha:0.82],
            @"showInstall": @YES,
        },
        @{
            @"num": @"02",
            @"title": @"在游戏内录制语音控制手势",
            @"body": @"打开目标游戏，开启语音控制后对着手机说「开始录制手势」，正常点击/滑动一遍（可连续做多轮），说完「停止录制手势」后命名保存（例如「刷图」或「go」）。",
            @"tint": [UIColor colorWithRed:0.96 green:0.98 blue:1.00 alpha:0.80],
        },
        @{
            @"num": @"03",
            @"title": @"在本 App 录制真人触发与关闭声音",
            @"body": @"切换到「口令录音」，分别在「主手势口令」和「关闭语音控制」两张卡片里点击「点击开始录制声音」，清晰念出手势名和「关闭语音控制」（各约 1 秒），挂机循环和结束自动关声控即可一步到位。",
            @"tint": [UIColor colorWithRed:0.93 green:0.97 blue:1.00 alpha:0.80],
        },
        @{
            @"num": @"04",
            @"title": @"一键开始挂机与灵动岛实时控台",
            @"body": @"在「主控台」点「开始挂机」会自动开启语音控制并激活顶部灵动岛实时控台；在游戏里长按灵动岛可直接点「暂停/继续」或「停止关声控」（无需切回 App）。横屏全屏游戏时也可开启「画中画悬浮窗」作为备选。",
            @"tint": [UIColor colorWithRed:0.96 green:0.98 blue:1.00 alpha:0.80],
        },
    ];

    for (NSDictionary *info in steps) {
        UIStackView *st = nil;
        UIView *card = [self makeGlassCardWithStack:&st tint:info[@"tint"]];

        UILabel *hdr = [[UILabel alloc] init];
        hdr.text = [NSString stringWithFormat:@"STEP %@ · %@", info[@"num"], info[@"title"]];
        hdr.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightBold];
        hdr.textColor = [VCGlassKit primaryBlue];
        hdr.numberOfLines = 0;
        [st addArrangedSubview:hdr];

        UILabel *body = [[UILabel alloc] init];
        body.text = info[@"body"];
        body.font = [UIFont systemFontOfSize:13.5];
        body.textColor = [VCGlassKit deepNavyText];
        body.numberOfLines = 0;
        [st addArrangedSubview:body];

        if ([info[@"showInstall"] boolValue]) {
            UIStackView *row = [[UIStackView alloc] init];
            row.axis = UILayoutConstraintAxisHorizontal;
            row.spacing = 8.0;
            row.distribution = UIStackViewDistributionFillEqually;

            VCGlassButton *b1 = [[VCGlassButton alloc] initWithTitle:@"一键添加开启指令"
                                                          symbolName:@"plus.app.fill"
                                                           tintColor:[VCGlassKit primaryBlue]
                                                     foregroundColor:[UIColor whiteColor]];
            b1.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
            [b1.heightAnchor constraintEqualToConstant:42].active = YES;
            [b1 addTarget:self action:@selector(installEnableShortcutTapped) forControlEvents:UIControlEventTouchUpInside];

            VCGlassButton *b2 = [[VCGlassButton alloc] initWithTitle:@"一键添加关闭指令"
                                                          symbolName:@"plus.app.fill"
                                                           tintColor:[UIColor colorWithWhite:1.0 alpha:0.90]
                                                     foregroundColor:[VCGlassKit primaryBlue]];
            b2.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
            [b2.heightAnchor constraintEqualToConstant:42].active = YES;
            [b2 addTarget:self action:@selector(installDisableShortcutTapped) forControlEvents:UIControlEventTouchUpInside];

            [row addArrangedSubview:b1];
            [row addArrangedSubview:b2];
            [st addArrangedSubview:row];
        }

        [self.contentStack addArrangedSubview:card];
    }

    UIStackView *ctaRow = [[UIStackView alloc] init];
    ctaRow.axis = UILayoutConstraintAxisHorizontal;
    ctaRow.spacing = 10.0;
    ctaRow.distribution = UIStackViewDistributionFillEqually;

    VCGlassButton *openShortcutsBtn = [[VCGlassButton alloc] initWithTitle:@"打开快捷指令"
                                                                symbolName:@"square.stack.3d.up.fill"
                                                                 tintColor:[VCGlassKit primaryBlue]
                                                           foregroundColor:[UIColor whiteColor]];
    [openShortcutsBtn.heightAnchor constraintEqualToConstant:50].active = YES;
    [openShortcutsBtn addTarget:self action:@selector(openShortcutsApp) forControlEvents:UIControlEventTouchUpInside];

    VCGlassButton *openSettingsBtn = [[VCGlassButton alloc] initWithTitle:@"系统设置"
                                                               symbolName:@"gearshape.fill"
                                                                tintColor:[UIColor colorWithWhite:1.0 alpha:0.88]
                                                          foregroundColor:[VCGlassKit primaryBlue]];
    [openSettingsBtn.heightAnchor constraintEqualToConstant:50].active = YES;
    [openSettingsBtn addTarget:self action:@selector(openSystemSettings) forControlEvents:UIControlEventTouchUpInside];

    [ctaRow addArrangedSubview:openShortcutsBtn];
    [ctaRow addArrangedSubview:openSettingsBtn];
    [self.contentStack addArrangedSubview:ctaRow];
}

#pragma mark - Live UI & Dynamic Island Updates

- (BOOL)isDynamicIslandActive {
#if VC_HAS_DYNAMIC_ISLAND
    return [VCLiveActivityManager shared].isActive;
#else
    return NO;
#endif
}

- (void)refreshDynamicIslandButtonWithActive:(BOOL)active {
    [self.islandToggleBtn updateTitle:(active ? @"关闭灵动岛" : @"开启灵动岛")
                           symbolName:@"rectangle.topthird.inset.filled"
                            tintColor:active
                                ? [VCGlassKit primaryBlue]
                                : [UIColor colorWithRed:0.88 green:0.94 blue:1.00 alpha:0.90]
                      foregroundColor:active ? [UIColor whiteColor] : [VCGlassKit primaryBlue]];
}

- (void)startDynamicIslandWithSnapshot:(VCEngineSnapshot *)snap showErrorAlert:(BOOL)showAlert {
#if VC_HAS_DYNAMIC_ISLAND
    NSString *presetName = snap.presetName.length > 0 ? snap.presetName : ([VCRoutineStore sharedStore].activePreset.name ?: @"默认方案");
    __weak typeof(self) weakSelf = self;
    [[VCLiveActivityManager shared] startWithPresetName:presetName
                                              stateCode:(NSInteger)snap.state
                                                 phrase:(snap.currentPhrase ?: @"")
                                             statusNote:(snap.statusNote ?: @"准备就绪")
                                        completedCycles:snap.completedCycles
                                              maxCycles:snap.maxCycles
                                         elapsedSeconds:(NSInteger)snap.elapsedSeconds
                                     countdownRemaining:snap.countdownRemaining
                                             completion:^(BOOL started, NSString * _Nullable errorMsg) {
        [weakSelf refreshDynamicIslandButtonWithActive:started];
        if (!started && showAlert && errorMsg.length > 0) {
            [weakSelf showAlertTitle:@"无法开启灵动岛" message:errorMsg];
        }
    }];
#else
    if (showAlert) {
        [self showAlertTitle:@"当前为无扩展轻量版" message:@"请安装带灵动岛扩展的 VoiceClicker-DynamicIsland.ipa 以启用原生灵动岛实时控台。"];
    }
#endif
}

- (void)syncDynamicIslandWithSnapshot:(VCEngineSnapshot *)snap {
    BOOL nowActive = (snap.state == VCEngineStateRunning || snap.state == VCEngineStateCountdown || snap.state == VCEngineStatePaused);
#if VC_HAS_DYNAMIC_ISLAND
    VCLiveActivityManager *island = [VCLiveActivityManager shared];
    if (snap.state == VCEngineStateIdle && self.wasEngineActive) {
        if (island.isActive) {
            [island endWithStatusNote:(snap.statusNote ?: @"已停止挂机")];
        }
    } else if (island.isActive) {
        [island updateWithStateCode:(NSInteger)snap.state
                             phrase:(snap.currentPhrase ?: @"")
                         statusNote:(snap.statusNote ?: @"运行中")
                    completedCycles:snap.completedCycles
                          maxCycles:snap.maxCycles
                     elapsedSeconds:(NSInteger)snap.elapsedSeconds
                 countdownRemaining:snap.countdownRemaining];
    }
#endif
    self.wasEngineActive = nowActive;
}

- (void)applyLiveSnapshot:(VCEngineSnapshot *)snap {
    BOOL active = (snap.state == VCEngineStateRunning || snap.state == VCEngineStateCountdown);
    [self.auroraView setActiveAccent:active];

    if (snap.state == VCEngineStateRunning) {
        [self.primaryRunBtn updateTitle:@"暂停挂机"
                             symbolName:@"pause.fill"
                              tintColor:[UIColor colorWithRed:0.15 green:0.65 blue:1.00 alpha:1.0]
                        foregroundColor:[UIColor whiteColor]];
        self.liveStatusLabel.text = [NSString stringWithFormat:@"运行中 · 下次播报「%@」倒计时 %.1fs",
                                     snap.currentPhrase, snap.countdownRemaining];
        self.liveStatusLabel.textColor = [VCGlassKit primaryBlue];
    } else if (snap.state == VCEngineStateCountdown) {
        [self.primaryRunBtn updateTitle:@"暂停倒计时"
                             symbolName:@"pause.fill"
                              tintColor:[UIColor colorWithRed:0.15 green:0.65 blue:1.00 alpha:1.0]
                        foregroundColor:[UIColor whiteColor]];
        self.liveStatusLabel.text = [NSString stringWithFormat:@"%.1fs 后开始播报 · 请切回游戏", snap.countdownRemaining];
        self.liveStatusLabel.textColor = [VCGlassKit primaryBlue];
    } else if (snap.state == VCEngineStatePaused) {
        [self.primaryRunBtn updateTitle:@"继续挂机"
                             symbolName:@"play.fill"
                              tintColor:[VCGlassKit primaryBlue]
                        foregroundColor:[UIColor whiteColor]];
        self.liveStatusLabel.text = snap.statusNote ?: @"已暂停";
        self.liveStatusLabel.textColor = [VCGlassKit secondarySlateText];
    } else {
        [self.primaryRunBtn updateTitle:@"开始挂机"
                             symbolName:@"play.fill"
                              tintColor:[VCGlassKit primaryBlue]
                        foregroundColor:[UIColor whiteColor]];
        self.liveStatusLabel.text = snap.statusNote ?: @"待机中 · 点开始后自动开启语音控制";
        self.liveStatusLabel.textColor = [VCGlassKit secondarySlateText];
    }

    self.liveCycleValueLabel.text = snap.maxCycles > 0
        ? [NSString stringWithFormat:@"%ld/%ld", (long)snap.completedCycles, (long)snap.maxCycles]
        : [NSString stringWithFormat:@"%ld 轮", (long)snap.completedCycles];

    NSInteger sec = (NSInteger)snap.elapsedSeconds;
    self.liveElapsedValueLabel.text = [NSString stringWithFormat:@"%02ld:%02ld", (long)(sec / 60), (long)(sec % 60)];
}

#pragma mark - Dashboard Handlers

- (void)tapPrimaryRun {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
    VCVoiceEngine *eng = [VCVoiceEngine sharedEngine];
    if (eng.state == VCEngineStateRunning || eng.state == VCEngineStateCountdown) {
        [eng pause];
    } else if (eng.state == VCEngineStatePaused) {
        [eng resume];
    } else {
        [self.pipHUD prepareIfNeeded];
        NSString *err = nil;
        if (![eng startWithPreset:[VCRoutineStore sharedStore].activePreset errorReason:&err]) {
            [self showAlertTitle:@"无法开始挂机" message:err ?: @"请先录制至少一条口令声音"];
            self.currentTab = 1;
            [self.glassTabBar setSelectedIndex:1 animated:YES];
            [self rebuildCurrentTabAnimated:YES];
        } else {
            // Start native Dynamic Island immediately while app is still in foreground
            [self startDynamicIslandWithSnapshot:eng.latestSnapshot showErrorAlert:NO];
        }
    }
}

- (void)tapStop {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    [[VCVoiceEngine sharedEngine] stopWithNote:@"已停止挂机并自动关闭语音控制" triggerVoiceControlOff:YES];
#if VC_HAS_DYNAMIC_ISLAND
    [[VCLiveActivityManager shared] endWithStatusNote:@"已停止挂机"];
#endif
}

- (void)tapToggleDynamicIsland {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
#if VC_HAS_DYNAMIC_ISLAND
    if ([VCLiveActivityManager shared].isActive) {
        [[VCLiveActivityManager shared] endWithStatusNote:@"已关闭灵动岛控台"];
    } else {
        [self startDynamicIslandWithSnapshot:[VCVoiceEngine sharedEngine].latestSnapshot showErrorAlert:YES];
    }
#else
    [self showAlertTitle:@"当前为无扩展轻量版" message:@"请安装带灵动岛扩展的 VoiceClicker-DynamicIsland.ipa 以启用原生灵动岛实时控台。"];
#endif
}

- (void)tapTogglePiP {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
    BOOL ok = [self.pipHUD togglePictureInPicture];
    if (!ok) {
        [self showAlertTitle:@"无法开启画中画" message:@"请确认「设置 → 通用 → 画中画」已开启，等待 1 秒后重试。"];
    }
}

- (void)handleDeepLinkURL:(NSURL *)url {
    NSString *host = [[url.host lowercaseString] copy] ?: @"";
    if ([host isEqualToString:@"toggle"]) {
        [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
        VCVoiceEngine *eng = [VCVoiceEngine sharedEngine];
        if (eng.state == VCEngineStateRunning || eng.state == VCEngineStateCountdown) {
            [eng pause];
        } else if (eng.state == VCEngineStatePaused) {
            [eng resume];
        } else {
            [self tapPrimaryRun];
        }
    } else if ([host isEqualToString:@"stop"]) {
        [self tapStop];
    }
}

- (void)autoEnableSwitchChanged:(UISwitch *)sw {
    [VCRoutineStore sharedStore].activePreset.autoEnableVoiceControlOnStart = sw.isOn;
    [[VCRoutineStore sharedStore] save];
}

- (void)autoDisableSwitchChanged:(UISwitch *)sw {
    [VCRoutineStore sharedStore].activePreset.autoDisableVoiceControlOnStop = sw.isOn;
    [[VCRoutineStore sharedStore] save];
}

- (void)jumpToStopClipCardTapped {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    self.currentTab = 1;
    [self.glassTabBar setSelectedIndex:1 animated:YES];
    [self rebuildCurrentTabAnimated:YES];
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.view layoutIfNeeded];
        CGFloat maxOffsetY = MAX(-self.scrollView.contentInset.top,
                                 self.scrollView.contentSize.height - self.scrollView.bounds.size.height + self.scrollView.contentInset.bottom);
        [self.scrollView setContentOffset:CGPointMake(0, maxOffsetY) animated:YES];
    });
}

- (void)recordStopVoiceClipTapped {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    VCVoiceEngine *eng = [VCVoiceEngine sharedEngine];

    if (eng.isRecordingVoiceClip) {
        [eng stopRecordingClipWithCompletion:^(BOOL saved, NSTimeInterval duration, NSString *errorMsg) {
            self.recordingTargetKey = nil;
            [self rebuildCurrentTabAnimated:NO];
            if (saved) {
                [VCGlassKit hapticSuccess];
                [self showAlertTitle:@"关闭语音控制录音已保存"
                             message:[NSString stringWithFormat:@"时长 %.1f 秒。以后在游戏内挂机到达定次/定时自动结束时，将自动播报该录音让系统关闭语音控制。", duration]];
            } else if (errorMsg) {
                [self showAlertTitle:@"录音未保存" message:errorMsg];
            }
        }];
    } else {
        [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
        [eng startRecordingStopClipForPreset:p completion:^(BOOL started, NSString *errorMsg) {
            if (started) {
                self.recordingTargetKey = kStopClipRecordingSentinel;
                [self rebuildCurrentTabAnimated:NO];
            } else if (errorMsg) {
                [self showAlertTitle:@"无法录音" message:errorMsg];
            }
        }];
    }
}

- (void)testStopClipTapped {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    if (![p hasValidStopVoiceClip]) {
        [self showAlertTitle:@"尚未录音" message:@"请先在「关闭语音控制」卡片点击「点击开始录制声音」录下「关闭语音控制」。"];
        return;
    }
    [[VCVoiceEngine sharedEngine] testStopClipForPreset:p];
}

- (void)installEnableShortcutTapped {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    p.enableShortcutName = @" 开启语音控制";
    [[VCRoutineStore sharedStore] save];
    NSURL *url = [NSURL URLWithString:kEnableVoiceControlShortcutURL];
    if (url) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }
}

- (void)installDisableShortcutTapped {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    p.disableShortcutName = @"关闭语音控制";
    [[VCRoutineStore sharedStore] save];
    NSURL *url = [NSURL URLWithString:kDisableVoiceControlShortcutURL];
    if (url) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }
}

- (void)editShortcutNamesTapped {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"快捷指令名称配置"
                                                                   message:@"请与苹果「快捷指令」App 中的指令名称保持完全一致（注意首尾空格）"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"开启语音控制快捷指令名";
        tf.text = p.enableShortcutName;
    }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"关闭语音控制快捷指令名";
        tf.text = p.disableShortcutName;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *en = alert.textFields[0].text ?: @"";
        NSString *dis = alert.textFields[1].text ?: @"";
        if (en.length > 0) p.enableShortcutName = en;
        if (dis.length > 0) p.disableShortcutName = dis;
        [[VCRoutineStore sharedStore] save];
        [self rebuildCurrentTabAnimated:NO];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)jitterSliderChanged:(UISlider *)s {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    p.timeJitterPercent = s.value;
    self.jitterCaptionLabel.text = [NSString stringWithFormat:@"随机时间抖动: ±%.0f%%（避免固定节奏）", p.timeJitterPercent * 100.0];
    [[VCRoutineStore sharedStore] save];
}

- (void)volumeSliderChanged:(UISlider *)s {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    p.playbackVolume = s.value;
    self.volumeCaptionLabel.text = [NSString stringWithFormat:@"录音播报音量: %.0f%%（建议外放 35%%~65%%）", p.playbackVolume * 100.0];
    [[VCRoutineStore sharedStore] save];
}

- (void)startDelayChipTapped:(UIButton *)btn {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    [VCRoutineStore sharedStore].activePreset.startDelaySeconds = btn.tag;
    [[VCRoutineStore sharedStore] save];
    [self rebuildCurrentTabAnimated:NO];
}

- (void)maxCyclesChipTapped:(UIButton *)btn {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    [VCRoutineStore sharedStore].activePreset.maxCycles = btn.tag;
    [[VCRoutineStore sharedStore] save];
    [self rebuildCurrentTabAnimated:NO];
}

- (void)maxMinutesChipTapped:(UIButton *)btn {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    [VCRoutineStore sharedStore].activePreset.maxMinutes = btn.tag;
    [[VCRoutineStore sharedStore] save];
    [self rebuildCurrentTabAnimated:NO];
}

#pragma mark - Recording Studio Handlers

- (void)addStepTapped {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    NSString *lbl = [NSString stringWithFormat:@"步骤 %lu", (unsigned long)(p.steps.count + 1)];
    [p.steps addObject:[VCVoiceStep stepWithLabel:lbl wait:6.0]];
    [[VCRoutineStore sharedStore] save];
    [self rebuildCurrentTabAnimated:NO];
}

- (void)stepSwitchChanged:(UISwitch *)sw {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    if (sw.tag >= 0 && sw.tag < (NSInteger)p.steps.count) {
        p.steps[sw.tag].isEnabled = sw.isOn;
        [[VCRoutineStore sharedStore] save];
    }
}

- (void)editStepTapped:(UIButton *)btn {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    if (btn.tag < 0 || btn.tag >= (NSInteger)p.steps.count) return;
    VCVoiceStep *step = p.steps[btn.tag];

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"编辑步骤名称与等待间隔"
                                                                   message:@"等待秒数建议大于单次手势执行耗时"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"备注名称（如 刷图 / 领奖）";
        tf.text = step.label;
    }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"播报后等待秒数（如 6.0）";
        tf.keyboardType = UIKeyboardTypeDecimalPad;
        tf.text = [NSString stringWithFormat:@"%.1f", step.waitAfterSeconds];
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *name = [alert.textFields[0].text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        double wait = [alert.textFields[1].text doubleValue];
        if (name.length > 0) step.label = name;
        if (wait >= 1.0 && wait <= 600.0) step.waitAfterSeconds = wait;
        [[VCRoutineStore sharedStore] save];
        [self rebuildCurrentTabAnimated:NO];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)recordStepVoiceTapped:(UIControl *)sender {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    if (sender.tag < 0 || sender.tag >= (NSInteger)p.steps.count) return;
    VCVoiceStep *step = p.steps[sender.tag];
    VCVoiceEngine *eng = [VCVoiceEngine sharedEngine];

    if (eng.isRecordingVoiceClip) {
        [eng stopRecordingClipWithCompletion:^(BOOL saved, NSTimeInterval duration, NSString *errorMsg) {
            self.recordingTargetKey = nil;
            [self rebuildCurrentTabAnimated:NO];
            if (saved) {
                [VCGlassKit hapticSuccess];
            } else if (errorMsg) {
                [self showAlertTitle:@"录音未保存" message:errorMsg];
            }
        }];
    } else {
        [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
        [eng startRecordingClipForStep:step completion:^(BOOL started, NSString *errorMsg) {
            if (started) {
                self.recordingTargetKey = step.stepId;
                [self rebuildCurrentTabAnimated:NO];
            } else if (errorMsg) {
                [self showAlertTitle:@"无法录音" message:errorMsg];
            }
        }];
    }
}

- (void)testStepTapped:(UIButton *)btn {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    if (btn.tag < 0 || btn.tag >= (NSInteger)p.steps.count) return;
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    if (![[VCVoiceEngine sharedEngine] testStep:p.steps[btn.tag] withPreset:p]) {
        [self showAlertTitle:@"尚未录音" message:@"请先点击「点击开始录制声音」录下你的口令。"];
    }
}

- (void)deleteStepTapped:(UIButton *)btn {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    if (p.steps.count <= 1 || btn.tag < 0 || btn.tag >= (NSInteger)p.steps.count) return;
    [p.steps removeObjectAtIndex:btn.tag];
    [[VCRoutineStore sharedStore] save];
    [self rebuildCurrentTabAnimated:NO];
}

#pragma mark - Preset Management & External Links

- (void)showPresetActionSheet {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    VCRoutineStore *store = [VCRoutineStore sharedStore];
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"切换挂机方案"
                                                                   message:nil
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    for (VCRoutinePreset *p in store.presets) {
        BOOL active = [p.presetId isEqualToString:store.activePreset.presetId];
        NSString *title = [NSString stringWithFormat:@"%@%@ (%lu步)", active ? @"✓ " : @"", p.name, (unsigned long)p.steps.count];
        [sheet addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            [store selectPreset:p];
            [self rebuildCurrentTabAnimated:NO];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"+ 新建方案" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [self createNewPresetTapped];
    }]];
    if (store.presets.count > 1) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"删除当前方案" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
            [store deletePreset:store.activePreset];
            [self rebuildCurrentTabAnimated:NO];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = self.presetPickerBtn;
    sheet.popoverPresentationController.sourceRect = self.presetPickerBtn.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)createNewPresetTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"新建方案" message:nil preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"例如：刷日常副本";
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"创建" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [[VCRoutineStore sharedStore] createPresetWithName:alert.textFields.firstObject.text ?: @""];
        [self rebuildCurrentTabAnimated:NO];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)openShortcutsApp {
    NSURL *url = [NSURL URLWithString:@"shortcuts://"];
    if (url) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }
}

- (void)openSystemSettings {
    NSURL *url = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
    if (url) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }
}

- (void)showAlertTitle:(NSString *)title message:(NSString *)msg {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

@end
