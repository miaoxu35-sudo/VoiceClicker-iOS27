//
//  VCMainViewController.m
//  VoiceClicker v1.6.0 (iOS 27 Blue & White Liquid Glass + Interactive Dynamic Island)
//

#import "VCMainViewController.h"
#import "VCGlassKit.h"
#import "VCModels.h"
#import "VCVoiceEngine.h"
#import "VCOnboardingViewController.h"
#import <QuartzCore/QuartzCore.h>

#if __has_include("VoiceClicker-Swift.h")
#import "VoiceClicker-Swift.h"
#define VC_HAS_DYNAMIC_ISLAND 1
#else
#define VC_HAS_DYNAMIC_ISLAND 0
#endif

@interface VCMainViewController ()

@property (nonatomic, strong) VCAuroraBackgroundView *auroraView;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *contentStack;
@property (nonatomic, strong) VCGlassTabBar *glassTabBar;

@property (nonatomic, strong) UILabel *navTitleLabel;
@property (nonatomic, strong) VCGlassButton *presetPickerBtn;

@property (nonatomic, weak, nullable) VCGlassButton *primaryRunBtn;
@property (nonatomic, weak, nullable) VCGlassButton *stopBtn;
@property (nonatomic, weak, nullable) VCGlassButton *islandToggleBtn;
@property (nonatomic, weak, nullable) UIImageView *heroIconView;
@property (nonatomic, weak, nullable) UILabel *heroTitleLabel;
@property (nonatomic, weak, nullable) UILabel *liveStatusLabel;
@property (nonatomic, weak, nullable) UILabel *heroPillLabel;
@property (nonatomic, weak, nullable) UILabel *liveCycleValueLabel;
@property (nonatomic, weak, nullable) UILabel *liveElapsedValueLabel;
@property (nonatomic, weak, nullable) UILabel *jitterCaptionLabel;
@property (nonatomic, weak, nullable) UILabel *volumeCaptionLabel;

@property (nonatomic, assign) NSInteger currentTab;
@property (nonatomic, copy, nullable) NSString *recordingTargetKey;
@property (nonatomic, assign) BOOL didPromptOnboarding;
@property (nonatomic, assign) BOOL didAutoStartIsland;

@end

@implementation VCMainViewController

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleDarkContent;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.94 green:0.97 blue:1.0 alpha:1.0];
    self.currentTab = 0;

    self.auroraView = [[VCAuroraBackgroundView alloc] initWithFrame:self.view.bounds];
    self.auroraView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.auroraView];

    // Minimal Header
    UIView *header = [[UIView alloc] init];
    header.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:header];

    self.navTitleLabel = [[UILabel alloc] init];
    self.navTitleLabel.text = @"灵动声控";
    self.navTitleLabel.font = [UIFont systemFontOfSize:28 weight:UIFontWeightBold];
    self.navTitleLabel.textColor = [VCGlassKit deepNavyText];
    self.navTitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [header addSubview:self.navTitleLabel];

    self.presetPickerBtn = [[VCGlassButton alloc] initWithTitle:[VCRoutineStore sharedStore].activePreset.name
                                                     symbolName:@"chevron.up.chevron.down"
                                                      tintColor:[UIColor colorWithWhite:1.0 alpha:0.84]
                                                foregroundColor:[VCGlassKit primaryBlue]];
    self.presetPickerBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    self.presetPickerBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [self.presetPickerBtn addTarget:self action:@selector(showPresetActionSheet) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:self.presetPickerBtn];

    // ScrollView
    self.scrollView = [[UIScrollView alloc] init];
    self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.showsVerticalScrollIndicator = NO;
    self.scrollView.contentInset = UIEdgeInsetsMake(6, 0, 108, 0);
    [VCGlassKit applyModernScrollEdgeEffects:self.scrollView];
    [self.view addSubview:self.scrollView];

    self.contentStack = [[UIStackView alloc] init];
    self.contentStack.axis = UILayoutConstraintAxisVertical;
    self.contentStack.spacing = 14.0;
    self.contentStack.alignment = UIStackViewAlignmentFill;
    self.contentStack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.scrollView addSubview:self.contentStack];

    // Floating Blue & White Liquid Glass bottom Tab Bar
    self.glassTabBar = [[VCGlassTabBar alloc] initWithTitles:@[@"主控台", @"口令", @"引导"]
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
        [header.heightAnchor constraintEqualToConstant:44],

        [self.navTitleLabel.centerYAnchor constraintEqualToAnchor:header.centerYAnchor],
        [self.navTitleLabel.leadingAnchor constraintEqualToAnchor:header.leadingAnchor],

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

    [self bindEngineAndHUD];
    [self rebuildCurrentTabAnimated:NO];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];

    VCRoutineStore *store = [VCRoutineStore sharedStore];
    if (!self.didPromptOnboarding && (!store.hasCompletedOnboarding || ![store.activePreset hasAnyRecordedStep])) {
        self.didPromptOnboarding = YES;
        NSInteger startStep = (store.installedEnableShortcut && store.installedDisableShortcut) ? 1 : 0;
        [self presentOnboardingAtStep:startStep];
        return;
    }

    // Dynamic Island enabled by default once setup is complete
    if (!self.didAutoStartIsland) {
        self.didAutoStartIsland = YES;
        [self startDynamicIslandWithSnapshot:[VCVoiceEngine sharedEngine].latestSnapshot showErrorAlert:NO];
    }
}

- (void)presentOnboardingAtStep:(NSInteger)step {
    VCOnboardingViewController *vc = [[VCOnboardingViewController alloc] init];
    vc.initialStep = step;
    vc.modalPresentationStyle = UIModalPresentationFullScreen;
    __weak typeof(self) weakSelf = self;
    vc.onCompleted = ^{
        [weakSelf rebuildCurrentTabAnimated:NO];
        weakSelf.didAutoStartIsland = YES;
        [weakSelf startDynamicIslandWithSnapshot:[VCVoiceEngine sharedEngine].latestSnapshot showErrorAlert:NO];
    };
    [self presentViewController:vc animated:YES completion:nil];
}

- (void)presentNewGestureGuide {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    VCOnboardingViewController *vc = [[VCOnboardingViewController alloc] init];
    vc.isGestureGuideOnly = YES;
    vc.modalPresentationStyle = UIModalPresentationPageSheet;
    [self presentViewController:vc animated:YES completion:nil];
}

- (void)bindEngineAndHUD {
    __weak typeof(self) weakSelf = self;

    [VCVoiceEngine sharedEngine].onSnapshotUpdated = ^(VCEngineSnapshot *snap) {
        [weakSelf applyLiveSnapshot:snap];
        [weakSelf syncDynamicIslandWithSnapshot:snap];
    };

#if VC_HAS_DYNAMIC_ISLAND
    VCLiveActivityManager *island = [VCLiveActivityManager shared];
    island.onStartRequested = ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            // VCStartClickerIntent brings app active briefly so startWithPreset: reliably runs "开启语音控制" Shortcut
            VCVoiceEngine *eng = [VCVoiceEngine sharedEngine];
            if (eng.state == VCEngineStateIdle) {
                [weakSelf tapPrimaryRun];
            }
        });
    };
    island.onTogglePauseResume = ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            // Pure background pause/resume inside Dynamic Island — NEVER touches Apple Shortcuts
            VCVoiceEngine *eng = [VCVoiceEngine sharedEngine];
            if (eng.state == VCEngineStateRunning || eng.state == VCEngineStateCountdown) {
                [eng pause];
            } else if (eng.state == VCEngineStatePaused) {
                [eng resume];
            }
        });
    };
    island.onStopRequested = ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            // VCStopClickerIntent brings the app active briefly so iOS reliably runs "关闭语音控制";
            // keep Dynamic Island alive in Idle state so user can restart anytime.
            [[VCVoiceEngine sharedEngine] stopWithNote:@"已停止" triggerVoiceControlOff:YES];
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
                            tintColor:[UIColor colorWithWhite:1.0 alpha:0.84]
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
        [self buildGuideTab];
    }

    if (animated) {
        self.contentStack.alpha = 0.0;
        self.contentStack.transform = CGAffineTransformMakeTranslation(0, 10);
        [UIView animateWithDuration:0.24 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
            self.contentStack.alpha = 1.0;
            self.contentStack.transform = CGAffineTransformIdentity;
        } completion:nil];
        [self.scrollView setContentOffset:CGPointMake(0, -self.scrollView.contentInset.top) animated:NO];
    }
}

#pragma mark - Glass Card & Compact UI Helpers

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
        [st.topAnchor constraintEqualToAnchor:tile.contentView.topAnchor constant:11],
        [st.bottomAnchor constraintEqualToAnchor:tile.contentView.bottomAnchor constant:-11],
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

- (UIView *)makeSimpleSwitchRowWithTitle:(NSString *)title isOn:(BOOL)on action:(SEL)action {
    UILabel *t = [[UILabel alloc] init];
    t.text = title;
    t.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    t.textColor = [VCGlassKit deepNavyText];

    UISwitch *sw = [[UISwitch alloc] init];
    sw.on = on;
    sw.onTintColor = [VCGlassKit primaryBlue];
    [sw addTarget:self action:action forControlEvents:UIControlEventValueChanged];
    [sw setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[t, sw]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentCenter;
    row.spacing = 10.0;
    return row;
}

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

#pragma mark - Tab 0: Simplified Dashboard

- (void)buildDashboardTabForPreset:(VCRoutinePreset *)preset {
    // Card 1: Clean Dynamic Island-only Live Status & Primary Controls
    UIStackView *heroStack = nil;
    UIView *heroCard = [self makeGlassCardWithStack:&heroStack tint:nil];

    // Native Liquid Glass Status Header Row (replaces old PiP video box)
    UIView *iconWrap = [[UIView alloc] init];
    iconWrap.backgroundColor = [[VCGlassKit primaryBlue] colorWithAlphaComponent:0.13];
    iconWrap.layer.cornerRadius = 14.0;
    iconWrap.layer.cornerCurve = kCACornerCurveContinuous;
    iconWrap.translatesAutoresizingMaskIntoConstraints = NO;

    UIImageSymbolConfiguration *iconCfg = [UIImageSymbolConfiguration configurationWithPointSize:20 weight:UIImageSymbolWeightBold];
    UIImageView *heroIcon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"waveform.circle.fill" withConfiguration:iconCfg]];
    heroIcon.tintColor = [VCGlassKit primaryBlue];
    heroIcon.contentMode = UIViewContentModeScaleAspectFit;
    heroIcon.translatesAutoresizingMaskIntoConstraints = NO;
    [iconWrap addSubview:heroIcon];
    self.heroIconView = heroIcon;

    [NSLayoutConstraint activateConstraints:@[
        [iconWrap.widthAnchor constraintEqualToConstant:42],
        [iconWrap.heightAnchor constraintEqualToConstant:42],
        [heroIcon.centerXAnchor constraintEqualToAnchor:iconWrap.centerXAnchor],
        [heroIcon.centerYAnchor constraintEqualToAnchor:iconWrap.centerYAnchor],
    ]];

    UILabel *heroTitle = [[UILabel alloc] init];
    heroTitle.font = [UIFont systemFontOfSize:18 weight:UIFontWeightBold];
    heroTitle.textColor = [VCGlassKit deepNavyText];
    heroTitle.text = @"灵动岛待机中";
    self.heroTitleLabel = heroTitle;

    UILabel *statusLbl = [[UILabel alloc] init];
    statusLbl.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    statusLbl.textColor = [VCGlassKit secondarySlateText];
    statusLbl.text = @"长按顶部灵动岛可后台直接暂停或停止";
    self.liveStatusLabel = statusLbl;

    UIStackView *titleStack = [[UIStackView alloc] initWithArrangedSubviews:@[heroTitle, statusLbl]];
    titleStack.axis = UILayoutConstraintAxisVertical;
    titleStack.spacing = 2.0;

    UILabel *pillLbl = [[UILabel alloc] init];
    pillLbl.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightBold];
    pillLbl.textColor = [VCGlassKit primaryBlue];
    pillLbl.backgroundColor = [[VCGlassKit primaryBlue] colorWithAlphaComponent:0.11];
    pillLbl.textAlignment = NSTextAlignmentCenter;
    pillLbl.text = @"  待机  ";
    pillLbl.layer.cornerRadius = 11.0;
    pillLbl.layer.masksToBounds = YES;
    [pillLbl setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [pillLbl setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [pillLbl.heightAnchor constraintEqualToConstant:24].active = YES;
    self.heroPillLabel = pillLbl;

    UIStackView *hdrRow = [[UIStackView alloc] initWithArrangedSubviews:@[iconWrap, titleStack, pillLbl]];
    hdrRow.axis = UILayoutConstraintAxisHorizontal;
    hdrRow.alignment = UIStackViewAlignmentCenter;
    hdrRow.spacing = 12.0;
    [heroStack addArrangedSubview:hdrRow];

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

    BOOL islandOn = [self isDynamicIslandActive];
    VCGlassButton *islandBtn = [[VCGlassButton alloc] initWithTitle:(islandOn ? @"灵动岛已开启（点击关闭）" : @"开启灵动岛")
                                                         symbolName:@"rectangle.topthird.inset.filled"
                                                          tintColor:islandOn
                                                                ? [VCGlassKit primaryBlue]
                                                                : [UIColor colorWithRed:0.88 green:0.94 blue:1.00 alpha:0.90]
                                                    foregroundColor:islandOn ? [UIColor whiteColor] : [VCGlassKit primaryBlue]];
    islandBtn.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [islandBtn addTarget:self action:@selector(tapToggleDynamicIsland) forControlEvents:UIControlEventTouchUpInside];
    [islandBtn.heightAnchor constraintEqualToConstant:44].active = YES;
    self.islandToggleBtn = islandBtn;
    [heroStack addArrangedSubview:islandBtn];

    UIStackView *statsRow = [[UIStackView alloc] init];
    statsRow.axis = UILayoutConstraintAxisHorizontal;
    statsRow.spacing = 10.0;
    statsRow.distribution = UIStackViewDistributionFillEqually;

    UILabel *cVal = nil, *eVal = nil;
    UIView *cTile = [self makeStatTileWithTitle:@"循环" valueLabel:&cVal];
    UIView *eTile = [self makeStatTileWithTitle:@"时长" valueLabel:&eVal];
    self.liveCycleValueLabel = cVal;
    self.liveElapsedValueLabel = eVal;
    [statsRow addArrangedSubview:cTile];
    [statsRow addArrangedSubview:eTile];
    [heroStack addArrangedSubview:statsRow];

    [self.contentStack addArrangedSubview:heroCard];

    // Card 2: Compact Shortcut Linkage
    UIStackView *autoStack = nil;
    UIView *autoCard = [self makeGlassCardWithStack:&autoStack
                                               tint:[UIColor colorWithRed:0.94 green:0.98 blue:1.00 alpha:0.78]];

    UILabel *autoHdr = [[UILabel alloc] init];
    autoHdr.text = @"语音控制联动";
    autoHdr.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    autoHdr.textColor = [VCGlassKit deepNavyText];
    [autoStack addArrangedSubview:autoHdr];

    [autoStack addArrangedSubview:[self makeSimpleSwitchRowWithTitle:@"开始时自动开启"
                                                                isOn:preset.autoEnableVoiceControlOnStart
                                                              action:@selector(autoEnableSwitchChanged:)]];
    [autoStack addArrangedSubview:[self makeSimpleSwitchRowWithTitle:@"停止时自动关闭"
                                                                isOn:preset.autoDisableVoiceControlOnStop
                                                              action:@selector(autoDisableSwitchChanged:)]];

    UIStackView *scRow = [[UIStackView alloc] init];
    scRow.axis = UILayoutConstraintAxisHorizontal;
    scRow.spacing = 8.0;
    scRow.distribution = UIStackViewDistributionFillEqually;
    [scRow addArrangedSubview:[self makeChipButton:@"安装快捷指令" active:NO tag:0 action:@selector(reopenOnboardingStep1)]];
    [scRow addArrangedSubview:[self makeChipButton:@"改指令名" active:NO tag:0 action:@selector(editShortcutNamesTapped)]];
    [autoStack addArrangedSubview:scRow];

    [self.contentStack addArrangedSubview:autoCard];

    // Card 3: Compact Timing & Audio Parameters
    UIStackView *tuneStack = nil;
    UIView *tuneCard = [self makeGlassCardWithStack:&tuneStack tint:nil];

    UILabel *tuneHdr = [[UILabel alloc] init];
    tuneHdr.text = @"运行参数";
    tuneHdr.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    tuneHdr.textColor = [VCGlassKit deepNavyText];
    [tuneStack addArrangedSubview:tuneHdr];

    UILabel *jLbl = [[UILabel alloc] init];
    jLbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    jLbl.textColor = [VCGlassKit secondarySlateText];
    jLbl.text = [NSString stringWithFormat:@"随机抖动  ±%.0f%%", preset.timeJitterPercent * 100.0];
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
    vLbl.text = [NSString stringWithFormat:@"播报音量  %.0f%%", preset.playbackVolume * 100.0];
    self.volumeCaptionLabel = vLbl;
    [tuneStack addArrangedSubview:vLbl];

    UISlider *vSlider = [[UISlider alloc] init];
    vSlider.minimumValue = 0.20;
    vSlider.maximumValue = 1.0;
    vSlider.value = preset.playbackVolume;
    vSlider.minimumTrackTintColor = [UIColor colorWithRed:0.15 green:0.65 blue:1.00 alpha:1.0];
    [vSlider addTarget:self action:@selector(volumeSliderChanged:) forControlEvents:UIControlEventValueChanged];
    [tuneStack addArrangedSubview:vSlider];

    UILabel *sdLbl = [[UILabel alloc] init];
    sdLbl.text = @"切屏缓冲";
    sdLbl.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    sdLbl.textColor = [VCGlassKit secondarySlateText];
    [tuneStack addArrangedSubview:sdLbl];

    UIStackView *sdRow = [[UIStackView alloc] init];
    sdRow.axis = UILayoutConstraintAxisHorizontal;
    sdRow.spacing = 8.0;
    sdRow.distribution = UIStackViewDistributionFillEqually;
    for (NSNumber *s in @[@3, @5, @8, @10]) {
        NSString *t = [NSString stringWithFormat:@"%lds", (long)s.integerValue];
        [sdRow addArrangedSubview:[self makeChipButton:t active:(preset.startDelaySeconds == s.integerValue) tag:s.integerValue action:@selector(startDelayChipTapped:)]];
    }
    [tuneStack addArrangedSubview:sdRow];

    UILabel *mcLbl = [[UILabel alloc] init];
    mcLbl.text = @"循环上限";
    mcLbl.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    mcLbl.textColor = [VCGlassKit secondarySlateText];
    [tuneStack addArrangedSubview:mcLbl];

    UIStackView *mcRow = [[UIStackView alloc] init];
    mcRow.axis = UILayoutConstraintAxisHorizontal;
    mcRow.spacing = 8.0;
    mcRow.distribution = UIStackViewDistributionFillEqually;
    for (NSNumber *c in @[@0, @30, @100, @300]) {
        NSString *t = c.integerValue == 0 ? @"无限" : [NSString stringWithFormat:@"%ld轮", (long)c.integerValue];
        [mcRow addArrangedSubview:[self makeChipButton:t active:(preset.maxCycles == c.integerValue) tag:c.integerValue action:@selector(maxCyclesChipTapped:)]];
    }
    [tuneStack addArrangedSubview:mcRow];

    UILabel *mmLbl = [[UILabel alloc] init];
    mmLbl.text = @"定时停止";
    mmLbl.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    mmLbl.textColor = [VCGlassKit secondarySlateText];
    [tuneStack addArrangedSubview:mmLbl];

    UIStackView *mmRow = [[UIStackView alloc] init];
    mmRow.axis = UILayoutConstraintAxisHorizontal;
    mmRow.spacing = 8.0;
    mmRow.distribution = UIStackViewDistributionFillEqually;
    for (NSNumber *m in @[@0, @15, @30, @60]) {
        NSString *t = m.integerValue == 0 ? @"不限" : [NSString stringWithFormat:@"%ld分", (long)m.integerValue];
        [mmRow addArrangedSubview:[self makeChipButton:t active:(preset.maxMinutes == m.integerValue) tag:m.integerValue action:@selector(maxMinutesChipTapped:)]];
    }
    [tuneStack addArrangedSubview:mmRow];

    [self.contentStack addArrangedSubview:tuneCard];
}

#pragma mark - Tab 1: Simplified Voice Studio (Gesture Steps Only)

- (void)buildRecordingStudioTabForPreset:(VCRoutinePreset *)preset {
    UIStackView *topRow = [[UIStackView alloc] init];
    topRow.axis = UILayoutConstraintAxisHorizontal;
    topRow.spacing = 10.0;
    topRow.distribution = UIStackViewDistributionFillEqually;

    VCGlassButton *addStepBtn = [[VCGlassButton alloc] initWithTitle:@"添加步骤"
                                                          symbolName:@"plus.circle.fill"
                                                           tintColor:[VCGlassKit primaryBlue]
                                                     foregroundColor:[UIColor whiteColor]];
    [addStepBtn.heightAnchor constraintEqualToConstant:46].active = YES;
    [addStepBtn addTarget:self action:@selector(addStepTapped) forControlEvents:UIControlEventTouchUpInside];

    VCGlassButton *newPresetBtn = [[VCGlassButton alloc] initWithTitle:@"新建方案"
                                                            symbolName:@"folder.badge.plus"
                                                             tintColor:[UIColor colorWithWhite:1.0 alpha:0.88]
                                                       foregroundColor:[VCGlassKit primaryBlue]];
    [newPresetBtn.heightAnchor constraintEqualToConstant:46].active = YES;
    [newPresetBtn addTarget:self action:@selector(createNewPresetTapped) forControlEvents:UIControlEventTouchUpInside];

    [topRow addArrangedSubview:addStepBtn];
    [topRow addArrangedSubview:newPresetBtn];
    [self.contentStack addArrangedSubview:topRow];

    VCGlassButton *gestureGuideBtn = [[VCGlassButton alloc] initWithTitle:@"如何添加新手势？（先开语音控制）"
                                                               symbolName:@"hand.tap.fill"
                                                                tintColor:[UIColor colorWithRed:0.90 green:0.95 blue:1.00 alpha:0.92]
                                                          foregroundColor:[VCGlassKit primaryBlue]];
    gestureGuideBtn.titleLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
    [gestureGuideBtn.heightAnchor constraintEqualToConstant:42].active = YES;
    [gestureGuideBtn addTarget:self action:@selector(presentNewGestureGuide) forControlEvents:UIControlEventTouchUpInside];
    [self.contentStack addArrangedSubview:gestureGuideBtn];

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
        title.text = [NSString stringWithFormat:@"#%lu %@", (unsigned long)(i + 1), step.label];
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
            meta.text = @"正在录音… 请念出口令";
            meta.textColor = [UIColor colorWithRed:0.88 green:0.18 blue:0.18 alpha:1.0];
        } else if (hasRec) {
            meta.text = [NSString stringWithFormat:@"已录 %.1fs  ·  间隔 %.1fs",
                         MAX(0.3, step.recordingDuration), step.waitAfterSeconds];
            meta.textColor = [VCGlassKit primaryBlue];
        } else {
            meta.text = [NSString stringWithFormat:@"未录制  ·  间隔 %.1fs", step.waitAfterSeconds];
            meta.textColor = [UIColor colorWithRed:0.82 green:0.46 blue:0.04 alpha:1.0];
        }
        meta.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        [sStack addArrangedSubview:meta];

        VCGlassButton *recMainBtn = [[VCGlassButton alloc]
            initWithTitle:(isRecThis ? @"停止保存" : (hasRec ? @"重录声音" : @"录制声音"))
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

        UIButton *testBtn = [self makeChipButton:@"试播" active:NO tag:(NSInteger)i action:@selector(testStepTapped:)];
        testBtn.alpha = hasRec ? 1.0 : 0.4;
        UIButton *editBtn = [self makeChipButton:@"编辑间隔" active:NO tag:(NSInteger)i action:@selector(editStepTapped:)];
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
}

#pragma mark - Tab 2: Minimal Guide & Quick Actions

- (void)buildGuideTab {
    UIStackView *cardStack = nil;
    UIView *card = [self makeGlassCardWithStack:&cardStack tint:[UIColor colorWithRed:0.93 green:0.97 blue:1.00 alpha:0.84]];

    UILabel *hdr = [[UILabel alloc] init];
    hdr.text = @"三步上手";
    hdr.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
    hdr.textColor = [VCGlassKit deepNavyText];
    [cardStack addArrangedSubview:hdr];

    NSArray<NSArray<NSString *> *> *rows = @[
        @[@"bolt.circle.fill", @"1. 安装快捷指令", @"一键添加开启 / 关闭语音控制"],
        @[@"hand.tap.fill", @"2. 开语音控制，去游戏录手势", @"先开语音控制，切游戏说「开始录制手势」并命名"],
        @[@"mic.circle.fill", @"3. 录同名声音并开始", @"长按灵动岛直接暂停 / 停止，不跳 App"],
    ];

    for (NSArray<NSString *> *item in rows) {
        UIStackView *row = [[UIStackView alloc] init];
        row.axis = UILayoutConstraintAxisHorizontal;
        row.alignment = UIStackViewAlignmentCenter;
        row.spacing = 12.0;

        UIView *badge = [self makeCardIconBadgeWithSymbol:item[0] tintColor:[VCGlassKit primaryBlue]];

        UIStackView *txt = [[UIStackView alloc] init];
        txt.axis = UILayoutConstraintAxisVertical;
        txt.spacing = 2.0;

        UILabel *t = [[UILabel alloc] init];
        t.text = item[1];
        t.font = [UIFont systemFontOfSize:14.5 weight:UIFontWeightSemibold];
        t.textColor = [VCGlassKit deepNavyText];

        UILabel *s = [[UILabel alloc] init];
        s.text = item[2];
        s.font = [UIFont systemFontOfSize:12.5];
        s.textColor = [VCGlassKit secondarySlateText];
        s.numberOfLines = 0;

        [txt addArrangedSubview:t];
        [txt addArrangedSubview:s];
        [row addArrangedSubview:badge];
        [row addArrangedSubview:txt];
        [cardStack addArrangedSubview:row];
    }

    [self.contentStack addArrangedSubview:card];

    VCGlassButton *gestureGuideBtn = [[VCGlassButton alloc] initWithTitle:@"添加新手势指引（先开语音控制）"
                                                               symbolName:@"hand.tap.fill"
                                                                tintColor:[VCGlassKit primaryBlue]
                                                          foregroundColor:[UIColor whiteColor]];
    [gestureGuideBtn.heightAnchor constraintEqualToConstant:50].active = YES;
    [gestureGuideBtn addTarget:self action:@selector(presentNewGestureGuide) forControlEvents:UIControlEventTouchUpInside];
    [self.contentStack addArrangedSubview:gestureGuideBtn];

    VCGlassButton *wizardBtn = [[VCGlassButton alloc] initWithTitle:@"重新运行三步准备流程"
                                                         symbolName:@"sparkles"
                                                          tintColor:[UIColor colorWithWhite:1.0 alpha:0.92]
                                                    foregroundColor:[VCGlassKit primaryBlue]];
    [wizardBtn.heightAnchor constraintEqualToConstant:48].active = YES;
    [wizardBtn addTarget:self action:@selector(reopenOnboardingStep1) forControlEvents:UIControlEventTouchUpInside];
    [self.contentStack addArrangedSubview:wizardBtn];

    UIStackView *ctaRow = [[UIStackView alloc] init];
    ctaRow.axis = UILayoutConstraintAxisHorizontal;
    ctaRow.spacing = 10.0;
    ctaRow.distribution = UIStackViewDistributionFillEqually;

    VCGlassButton *openShortcutsBtn = [[VCGlassButton alloc] initWithTitle:@"快捷指令"
                                                                symbolName:@"square.stack.3d.up.fill"
                                                                 tintColor:[UIColor colorWithWhite:1.0 alpha:0.90]
                                                           foregroundColor:[VCGlassKit primaryBlue]];
    [openShortcutsBtn.heightAnchor constraintEqualToConstant:48].active = YES;
    [openShortcutsBtn addTarget:self action:@selector(openShortcutsApp) forControlEvents:UIControlEventTouchUpInside];

    VCGlassButton *openSettingsBtn = [[VCGlassButton alloc] initWithTitle:@"系统设置"
                                                               symbolName:@"gearshape.fill"
                                                                tintColor:[UIColor colorWithWhite:1.0 alpha:0.90]
                                                          foregroundColor:[VCGlassKit primaryBlue]];
    [openSettingsBtn.heightAnchor constraintEqualToConstant:48].active = YES;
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
    [self.islandToggleBtn updateTitle:(active ? @"灵动岛已开启（点击关闭）" : @"开启灵动岛")
                           symbolName:@"rectangle.topthird.inset.filled"
                            tintColor:active
                                ? [VCGlassKit primaryBlue]
                                : [UIColor colorWithRed:0.88 green:0.94 blue:1.00 alpha:0.90]
                      foregroundColor:active ? [UIColor whiteColor] : [VCGlassKit primaryBlue]];
}

- (NSString *)resolvedPresetNameForSnapshot:(VCEngineSnapshot *)snap {
    NSString *name = snap.presetName;
    if (name.length == 0 || [name isEqualToString:@"未启动"]) {
        name = [VCRoutineStore sharedStore].activePreset.name;
    }
    return name.length > 0 ? name : @"默认方案";
}

- (void)startDynamicIslandWithSnapshot:(VCEngineSnapshot *)snap showErrorAlert:(BOOL)showAlert {
#if VC_HAS_DYNAMIC_ISLAND
    NSString *presetName = [self resolvedPresetNameForSnapshot:snap];
    __weak typeof(self) weakSelf = self;
    [[VCLiveActivityManager shared] startWithPresetName:presetName
                                              stateCode:(NSInteger)snap.state
                                                 phrase:(snap.currentPhrase ?: @"")
                                             statusNote:(snap.statusNote ?: @"待机中")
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
        [self showAlertTitle:@"当前为无扩展轻量版" message:@"请安装 VoiceClicker-DynamicIsland.ipa。"];
    }
#endif
}

- (void)syncDynamicIslandWithSnapshot:(VCEngineSnapshot *)snap {
#if VC_HAS_DYNAMIC_ISLAND
    VCLiveActivityManager *island = [VCLiveActivityManager shared];
    if (island.isActive) {
        [island updateWithPresetName:[self resolvedPresetNameForSnapshot:snap]
                           stateCode:(NSInteger)snap.state
                              phrase:(snap.currentPhrase ?: @"")
                          statusNote:(snap.statusNote ?: @"待机中")
                     completedCycles:snap.completedCycles
                           maxCycles:snap.maxCycles
                      elapsedSeconds:(NSInteger)snap.elapsedSeconds
                  countdownRemaining:snap.countdownRemaining];
    }
#endif
}

- (void)applyLiveSnapshot:(VCEngineSnapshot *)snap {
    BOOL active = (snap.state == VCEngineStateRunning || snap.state == VCEngineStateCountdown);
    [self.auroraView setActiveAccent:active];
    UIImageSymbolConfiguration *iconCfg = [UIImageSymbolConfiguration configurationWithPointSize:20 weight:UIImageSymbolWeightBold];

    if (snap.state == VCEngineStateRunning) {
        [self.primaryRunBtn updateTitle:@"暂停"
                             symbolName:@"pause.fill"
                              tintColor:[UIColor colorWithRed:0.15 green:0.65 blue:1.00 alpha:1.0]
                        foregroundColor:[UIColor whiteColor]];
        self.heroIconView.image = [UIImage systemImageNamed:@"waveform.circle.fill" withConfiguration:iconCfg];
        self.heroIconView.tintColor = [VCGlassKit primaryBlue];
        self.heroTitleLabel.text = snap.currentPhrase.length > 0 ? snap.currentPhrase : @"正在连点";
        self.liveStatusLabel.text = [NSString stringWithFormat:@"下次触发 %.1fs · 灵动岛已同步", snap.countdownRemaining];
        self.liveStatusLabel.textColor = [VCGlassKit primaryBlue];
        self.heroPillLabel.text = @"  运行中  ";
        self.heroPillLabel.textColor = [UIColor whiteColor];
        self.heroPillLabel.backgroundColor = [VCGlassKit primaryBlue];
    } else if (snap.state == VCEngineStateCountdown) {
        [self.primaryRunBtn updateTitle:@"暂停"
                             symbolName:@"pause.fill"
                              tintColor:[UIColor colorWithRed:0.15 green:0.65 blue:1.00 alpha:1.0]
                        foregroundColor:[UIColor whiteColor]];
        self.heroIconView.image = [UIImage systemImageNamed:@"timer" withConfiguration:iconCfg];
        self.heroIconView.tintColor = [VCGlassKit primaryBlue];
        self.heroTitleLabel.text = [NSString stringWithFormat:@"%.1fs 后开始", snap.countdownRemaining];
        self.liveStatusLabel.text = @"请切入游戏或目标 App";
        self.liveStatusLabel.textColor = [VCGlassKit primaryBlue];
        self.heroPillLabel.text = @"  倒计时  ";
        self.heroPillLabel.textColor = [UIColor whiteColor];
        self.heroPillLabel.backgroundColor = [VCGlassKit primaryBlue];
    } else if (snap.state == VCEngineStatePaused) {
        [self.primaryRunBtn updateTitle:@"继续"
                             symbolName:@"play.fill"
                              tintColor:[VCGlassKit primaryBlue]
                        foregroundColor:[UIColor whiteColor]];
        self.heroIconView.image = [UIImage systemImageNamed:@"pause.circle.fill" withConfiguration:iconCfg];
        self.heroIconView.tintColor = [UIColor colorWithRed:0.92 green:0.56 blue:0.04 alpha:1.0];
        self.heroTitleLabel.text = @"挂机已暂停";
        self.liveStatusLabel.text = @"长按灵动岛点「继续」可随时恢复";
        self.liveStatusLabel.textColor = [VCGlassKit secondarySlateText];
        self.heroPillLabel.text = @"  已暂停  ";
        self.heroPillLabel.textColor = [UIColor colorWithRed:0.86 green:0.48 blue:0.00 alpha:1.0];
        self.heroPillLabel.backgroundColor = [UIColor colorWithRed:1.00 green:0.62 blue:0.04 alpha:0.16];
    } else {
        [self.primaryRunBtn updateTitle:@"开始挂机"
                             symbolName:@"play.fill"
                              tintColor:[VCGlassKit primaryBlue]
                        foregroundColor:[UIColor whiteColor]];
        self.heroIconView.image = [UIImage systemImageNamed:@"waveform.circle.fill" withConfiguration:iconCfg];
        self.heroIconView.tintColor = [VCGlassKit primaryBlue];
        self.heroTitleLabel.text = @"灵动岛待机中";
        self.liveStatusLabel.text = @"长按顶部灵动岛可后台直接暂停或停止";
        self.liveStatusLabel.textColor = [VCGlassKit secondarySlateText];
        self.heroPillLabel.text = @"  待机  ";
        self.heroPillLabel.textColor = [VCGlassKit primaryBlue];
        self.heroPillLabel.backgroundColor = [[VCGlassKit primaryBlue] colorWithAlphaComponent:0.11];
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
        VCRoutineStore *store = [VCRoutineStore sharedStore];
        if (![store.activePreset hasAnyRecordedStep]) {
            NSInteger startStep = (store.installedEnableShortcut && store.installedDisableShortcut) ? 1 : 0;
            [self presentOnboardingAtStep:startStep];
            return;
        }
        NSString *err = nil;
        if (![eng startWithPreset:store.activePreset errorReason:&err]) {
            [self showAlertTitle:@"无法开始" message:err ?: @"请先录制口令"];
        } else if (![self isDynamicIslandActive]) {
            [self startDynamicIslandWithSnapshot:eng.latestSnapshot showErrorAlert:NO];
        }
    }
}

- (void)tapStop {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    [[VCVoiceEngine sharedEngine] stopWithNote:@"已停止" triggerVoiceControlOff:YES];
}

- (void)tapToggleDynamicIsland {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
#if VC_HAS_DYNAMIC_ISLAND
    if ([VCLiveActivityManager shared].isActive) {
        [[VCLiveActivityManager shared] endWithStatusNote:@"已关闭"];
    } else {
        [self startDynamicIslandWithSnapshot:[VCVoiceEngine sharedEngine].latestSnapshot showErrorAlert:YES];
    }
#else
    [self showAlertTitle:@"无扩展轻量版" message:@"请安装 VoiceClicker-DynamicIsland.ipa。"];
#endif
}

- (void)handleDeepLinkURL:(NSURL *)url {
    NSString *host = [[url.host lowercaseString] copy] ?: @"";
    if ([host isEqualToString:@"toggle"]) {
        [self tapPrimaryRun];
    } else if ([host isEqualToString:@"stop"]) {
        [self tapStop];
    }
}

- (void)reopenOnboardingStep1 {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    [self presentOnboardingAtStep:0];
}

- (void)autoEnableSwitchChanged:(UISwitch *)sw {
    [VCRoutineStore sharedStore].activePreset.autoEnableVoiceControlOnStart = sw.isOn;
    [[VCRoutineStore sharedStore] save];
}

- (void)autoDisableSwitchChanged:(UISwitch *)sw {
    [VCRoutineStore sharedStore].activePreset.autoDisableVoiceControlOnStop = sw.isOn;
    [[VCRoutineStore sharedStore] save];
}

- (void)editShortcutNamesTapped {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"快捷指令名称"
                                                                   message:nil
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"开启语音控制";
        tf.text = p.enableShortcutName;
    }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"关闭语音控制";
        tf.text = p.disableShortcutName;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *en = [alert.textFields[0].text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] ?: @"";
        NSString *dis = [alert.textFields[1].text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] ?: @"";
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
    self.jitterCaptionLabel.text = [NSString stringWithFormat:@"随机抖动  ±%.0f%%", p.timeJitterPercent * 100.0];
    [[VCRoutineStore sharedStore] save];
}

- (void)volumeSliderChanged:(UISlider *)s {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    p.playbackVolume = s.value;
    self.volumeCaptionLabel.text = [NSString stringWithFormat:@"播报音量  %.0f%%", p.playbackVolume * 100.0];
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
    NSString *defaultLbl = [NSString stringWithFormat:@"步骤 %lu", (unsigned long)(p.steps.count + 1)];

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"添加新手势步骤"
                                                                   message:@"前提：先开启「语音控制」→ 切去游戏说「开始录制手势」并起名保存 → 再把名字填在下方并录下同名声音。"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"手势名称（如：领奖励、下一关）";
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"已录好，添加步骤" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *name = [alert.textFields.firstObject.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (name.length == 0) name = defaultLbl;
        [p.steps addObject:[VCVoiceStep stepWithLabel:name wait:6.0]];
        [[VCRoutineStore sharedStore] save];
        [self rebuildCurrentTabAnimated:NO];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"还没录，看新手势指引" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [self presentNewGestureGuide];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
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

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"编辑步骤"
                                                                   message:nil
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"名称";
        tf.text = step.label;
    }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"间隔秒数";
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
        [self showAlertTitle:@"尚未录音" message:@"请先点击「录制声音」。"];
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
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"切换方案"
                                                                   message:nil
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    for (VCRoutinePreset *p in store.presets) {
        BOOL active = [p.presetId isEqualToString:store.activePreset.presetId];
        NSString *title = [NSString stringWithFormat:@"%@%@ (%lu步)", active ? @"✓ " : @"", p.name, (unsigned long)p.steps.count];
        [sheet addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            [store selectPreset:p];
            [self rebuildCurrentTabAnimated:NO];
            [self syncIdlePresetToDynamicIsland:p];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"+ 新建方案" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [self createNewPresetTapped];
    }]];
    if (store.presets.count > 1) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"删除当前方案" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
            [store deletePreset:store.activePreset];
            [self rebuildCurrentTabAnimated:NO];
            [self syncIdlePresetToDynamicIsland:store.activePreset];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = self.presetPickerBtn;
    sheet.popoverPresentationController.sourceRect = self.presetPickerBtn.bounds;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)syncIdlePresetToDynamicIsland:(VCRoutinePreset *)preset {
    if ([VCVoiceEngine sharedEngine].state != VCEngineStateIdle || !preset) return;
    VCEngineSnapshot *idleSnap = [[VCEngineSnapshot alloc] init];
    idleSnap.state = VCEngineStateIdle;
    idleSnap.presetName = preset.name;
    idleSnap.currentPhrase = preset.steps.firstObject.label ?: @"主手势";
    idleSnap.statusNote = @"待机中";
    [self syncDynamicIslandWithSnapshot:idleSnap];
}

- (void)createNewPresetTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"新建方案" message:nil preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"方案名称";
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"创建" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        VCRoutinePreset *created = [[VCRoutineStore sharedStore] createPresetWithName:alert.textFields.firstObject.text ?: @""];
        [self rebuildCurrentTabAnimated:NO];
        [self syncIdlePresetToDynamicIsland:created];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)openShortcutsApp {
    NSURL *url = [NSURL URLWithString:@"shortcuts://"];
    if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

- (void)openSystemSettings {
    NSURL *url = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
    if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

- (void)showAlertTitle:(NSString *)title message:(NSString *)msg {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

@end
