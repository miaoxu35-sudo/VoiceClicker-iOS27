//
//  VCMainViewController.m
//  VoiceClicker
//

#import "VCMainViewController.h"
#import "VCGlassKit.h"
#import "VCModels.h"
#import "VCVoiceEngine.h"
#import "VCPiPHUDController.h"
#import <QuartzCore/QuartzCore.h>

@interface VCMainViewController ()

@property (nonatomic, strong) VCAuroraBackgroundView *auroraView;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *contentStack;
@property (nonatomic, strong) VCGlassTabBar *glassTabBar;

@property (nonatomic, strong) UILabel *navTitleLabel;
@property (nonatomic, strong) UILabel *navSubtitleLabel;
@property (nonatomic, strong) VCGlassButton *presetPickerBtn;

@property (nonatomic, strong) VCPiPHUDController *pipHUD;

// Live Dashboard controls updated at 10Hz without rebuilding views
@property (nonatomic, weak, nullable) VCGlassButton *primaryRunBtn;
@property (nonatomic, weak, nullable) VCGlassButton *stopBtn;
@property (nonatomic, weak, nullable) VCGlassButton *pipToggleBtn;
@property (nonatomic, weak, nullable) UILabel *liveStatusLabel;
@property (nonatomic, weak, nullable) UILabel *liveCycleValueLabel;
@property (nonatomic, weak, nullable) UILabel *liveElapsedValueLabel;
@property (nonatomic, weak, nullable) UILabel *jitterCaptionLabel;
@property (nonatomic, weak, nullable) UILabel *volumeCaptionLabel;
@property (nonatomic, weak, nullable) UILabel *rateCaptionLabel;

@property (nonatomic, assign) NSInteger currentTab;
@property (nonatomic, copy, nullable) NSString *recordingStepId;

@end

@implementation VCMainViewController

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleLightContent;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    self.currentTab = 0;

    // 1. Animated luminous aurora backdrop for Liquid Glass refraction
    self.auroraView = [[VCAuroraBackgroundView alloc] initWithFrame:self.view.bounds];
    self.auroraView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.auroraView];

    // 2. Picture-in-Picture HUD controller
    self.pipHUD = [[VCPiPHUDController alloc] init];

    // 3. Top Header (Title + Liquid Glass Preset Switcher Pill)
    UIView *header = [[UIView alloc] init];
    header.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:header];

    self.navTitleLabel = [[UILabel alloc] init];
    self.navTitleLabel.text = @"灵动声控";
    self.navTitleLabel.font = [UIFont systemFontOfSize:28 weight:UIFontWeightBold];
    self.navTitleLabel.textColor = [UIColor whiteColor];
    self.navTitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [header addSubview:self.navTitleLabel];

    self.navSubtitleLabel = [[UILabel alloc] init];
    self.navSubtitleLabel.text = [VCGlassKit supportsNativeLiquidGlass]
        ? @"iOS 27 Liquid Glass · 声控挂机"
        : @"声控连点助手 · 画中画悬浮";
    self.navSubtitleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    self.navSubtitleLabel.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.65];
    self.navSubtitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [header addSubview:self.navSubtitleLabel];

    self.presetPickerBtn = [[VCGlassButton alloc] initWithTitle:[VCRoutineStore sharedStore].activePreset.name
                                                     symbolName:@"chevron.up.chevron.down"
                                                      tintColor:[UIColor colorWithRed:0.10 green:0.55 blue:0.95 alpha:0.35]];
    self.presetPickerBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    self.presetPickerBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [self.presetPickerBtn addTarget:self action:@selector(showPresetActionSheet) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:self.presetPickerBtn];

    // 4. Main ScrollView with iOS 26/27 soft scroll edge lensing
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

    // 5. Floating Liquid Glass bottom capsule Tab Bar
    self.glassTabBar = [[VCGlassTabBar alloc] initWithTitles:@[@"主控台", @"口令编排", @"配置向导"]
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
    };

    self.pipHUD.onPiPStateChanged = ^(BOOL active) {
        [weakSelf.pipToggleBtn updateTitle:active ? @"关闭悬浮窗" : @"开启悬浮窗"
                                symbolName:active ? @"pip.exit" : @"pip.enter"
                                 tintColor:active
                                    ? [UIColor colorWithRed:0.15 green:0.78 blue:0.48 alpha:0.45]
                                    : [UIColor colorWithRed:0.25 green:0.65 blue:1.0 alpha:0.35]];
    };

    self.pipHUD.onUserToggledPlayPauseFromPiP = ^(BOOL shouldPlay) {
        VCVoiceEngine *eng = [VCVoiceEngine sharedEngine];
        if (shouldPlay) {
            if (eng.state == VCEngineStatePaused) {
                [eng resume];
            } else if (eng.state == VCEngineStateIdle) {
                [eng startWithPreset:[VCRoutineStore sharedStore].activePreset];
            }
        } else {
            if (eng.state == VCEngineStateRunning || eng.state == VCEngineStateCountdown) {
                [eng pause];
            }
        }
    };
}

#pragma mark - Tab Switching & Content Builder

- (void)rebuildCurrentTabAnimated:(BOOL)animated {
    VCRoutinePreset *preset = [VCRoutineStore sharedStore].activePreset;
    [self.presetPickerBtn updateTitle:preset.name
                           symbolName:@"chevron.up.chevron.down"
                            tintColor:[UIColor colorWithRed:0.10 green:0.55 blue:0.95 alpha:0.35]];

    for (UIView *sub in [self.contentStack.arrangedSubviews copy]) {
        [self.contentStack removeArrangedSubview:sub];
        [sub removeFromSuperview];
    }

    if (self.currentTab == 0) {
        [self buildDashboardTabForPreset:preset];
        [self applyLiveSnapshot:[VCVoiceEngine sharedEngine].latestSnapshot];
    } else if (self.currentTab == 1) {
        [self buildRoutineStudioTabForPreset:preset];
    } else {
        [self buildSetupGuideTab];
    }

    if (animated) {
        self.contentStack.alpha = 0.0;
        self.contentStack.transform = CGAffineTransformMakeTranslation(0, 10);
        [UIView animateWithDuration:0.26 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
            self.contentStack.alpha = 1.0;
            self.contentStack.transform = CGAffineTransformIdentity;
        } completion:nil];
    }
    [self.scrollView setContentOffset:CGPointMake(0, -self.scrollView.contentInset.top) animated:NO];
}

#pragma mark - Glass Card Helper

- (UIView *)makeGlassCardWithStack:(UIStackView * __autoreleasing *)outStack tint:(nullable UIColor *)tint {
    UIVisualEffectView *card = [VCGlassKit glassSurfaceWithCornerRadius:26.0
                                                                  style:VCGlassStyleRegular
                                                              tintColor:tint
                                                            interactive:NO];
    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 12.0;
    stack.alignment = UIStackViewAlignmentFill;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [card.contentView addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:card.contentView.topAnchor constant:18],
        [stack.bottomAnchor constraintEqualToAnchor:card.contentView.bottomAnchor constant:-18],
        [stack.leadingAnchor constraintEqualToAnchor:card.contentView.leadingAnchor constant:18],
        [stack.trailingAnchor constraintEqualToAnchor:card.contentView.trailingAnchor constant:-18],
    ]];

    if (outStack) *outStack = stack;
    return card;
}

- (UIView *)makeStatTileWithTitle:(NSString *)title valueLabel:(UILabel * __autoreleasing *)outValueLabel {
    UIVisualEffectView *tile = [VCGlassKit glassSurfaceWithCornerRadius:18.0
                                                                  style:VCGlassStyleClear
                                                              tintColor:nil
                                                            interactive:NO];
    UILabel *valLbl = [[UILabel alloc] init];
    valLbl.font = [UIFont monospacedDigitSystemFontOfSize:22 weight:UIFontWeightBold];
    valLbl.textColor = [UIColor whiteColor];
    valLbl.text = @"0";

    UILabel *capLbl = [[UILabel alloc] init];
    capLbl.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightMedium];
    capLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.65];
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
    [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
    btn.backgroundColor = active
        ? [UIColor colorWithRed:0.06 green:0.58 blue:0.95 alpha:0.88]
        : [[UIColor whiteColor] colorWithAlphaComponent:0.12];
    btn.layer.cornerRadius = 14.0;
    btn.layer.cornerCurve = kCACornerCurveContinuous;
    btn.contentEdgeInsets = UIEdgeInsetsMake(7, 8, 7, 8);
    [btn addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return btn;
}

#pragma mark - Tab 0: Dashboard

- (void)buildDashboardTabForPreset:(VCRoutinePreset *)preset {
    // Card 1: Live PiP HUD Preview + Main Transport Controls
    UIStackView *heroStack = nil;
    UIView *heroCard = [self makeGlassCardWithStack:&heroStack tint:nil];

    // Live PiP preview frame (this view's AVSampleBufferDisplayLayer pops out into PiP!)
    UIView *pipWrap = [[UIView alloc] init];
    pipWrap.layer.cornerRadius = 18.0;
    pipWrap.layer.cornerCurve = kCACornerCurveContinuous;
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
    statusLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.8];
    statusLbl.textAlignment = NSTextAlignmentCenter;
    statusLbl.text = @"待机中 · 开启悬浮窗后切进游戏即可挂机";
    self.liveStatusLabel = statusLbl;
    [heroStack addArrangedSubview:statusLbl];

    // Primary Start/Pause + Stop buttons
    UIStackView *btnRow = [[UIStackView alloc] init];
    btnRow.axis = UILayoutConstraintAxisHorizontal;
    btnRow.spacing = 10.0;
    btnRow.distribution = UIStackViewDistributionFillProportionally;

    VCGlassButton *runBtn = [[VCGlassButton alloc] initWithTitle:@"开始挂机"
                                                      symbolName:@"play.fill"
                                                       tintColor:[UIColor colorWithRed:0.12 green:0.78 blue:0.45 alpha:0.55]];
    [runBtn addTarget:self action:@selector(tapPrimaryRun) forControlEvents:UIControlEventTouchUpInside];
    [runBtn.heightAnchor constraintEqualToConstant:52].active = YES;
    self.primaryRunBtn = runBtn;

    VCGlassButton *stopBtn = [[VCGlassButton alloc] initWithTitle:@"停止"
                                                       symbolName:@"stop.fill"
                                                        tintColor:[UIColor colorWithRed:0.95 green:0.25 blue:0.25 alpha:0.42]];
    [stopBtn addTarget:self action:@selector(tapStop) forControlEvents:UIControlEventTouchUpInside];
    [stopBtn.heightAnchor constraintEqualToConstant:52].active = YES;
    [stopBtn.widthAnchor constraintEqualToConstant:104].active = YES;
    self.stopBtn = stopBtn;

    [btnRow addArrangedSubview:runBtn];
    [btnRow addArrangedSubview:stopBtn];
    [heroStack addArrangedSubview:btnRow];

    // PiP floating window button
    VCGlassButton *pipBtn = [[VCGlassButton alloc] initWithTitle:self.pipHUD.isPiPActive ? @"关闭悬浮窗" : @"开启游戏画中画悬浮窗"
                                                      symbolName:self.pipHUD.isPiPActive ? @"pip.exit" : @"pip.enter"
                                                       tintColor:[UIColor colorWithRed:0.18 green:0.58 blue:1.0 alpha:0.35]];
    [pipBtn addTarget:self action:@selector(tapTogglePiP) forControlEvents:UIControlEventTouchUpInside];
    [pipBtn.heightAnchor constraintEqualToConstant:46].active = YES;
    self.pipToggleBtn = pipBtn;
    [heroStack addArrangedSubview:pipBtn];

    // Stats row (Cycles + Elapsed)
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

    // Card 2: Anti-Detection Jitter & Audio Tuning
    UIStackView *tuneStack = nil;
    UIView *tuneCard = [self makeGlassCardWithStack:&tuneStack tint:nil];

    UILabel *tuneHdr = [[UILabel alloc] init];
    tuneHdr.text = @"防检测与播报参数";
    tuneHdr.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    tuneHdr.textColor = [UIColor whiteColor];
    [tuneStack addArrangedSubview:tuneHdr];

    UILabel *jLbl = [[UILabel alloc] init];
    jLbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    jLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.85];
    jLbl.text = [NSString stringWithFormat:@"随机时间抖动: ±%.0f%%（避免固定节奏）", preset.timeJitterPercent * 100.0];
    self.jitterCaptionLabel = jLbl;
    [tuneStack addArrangedSubview:jLbl];

    UISlider *jSlider = [[UISlider alloc] init];
    jSlider.minimumValue = 0.0;
    jSlider.maximumValue = 0.40;
    jSlider.value = (float)preset.timeJitterPercent;
    jSlider.minimumTrackTintColor = [UIColor colorWithRed:0.25 green:0.82 blue:1.0 alpha:1.0];
    [jSlider addTarget:self action:@selector(jitterSliderChanged:) forControlEvents:UIControlEventValueChanged];
    [tuneStack addArrangedSubview:jSlider];

    UILabel *vLbl = [[UILabel alloc] init];
    vLbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    vLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.85];
    vLbl.text = [NSString stringWithFormat:@"口令播报音量: %.0f%%（建议外放 35%%~65%%）", preset.playbackVolume * 100.0];
    self.volumeCaptionLabel = vLbl;
    [tuneStack addArrangedSubview:vLbl];

    UISlider *vSlider = [[UISlider alloc] init];
    vSlider.minimumValue = 0.20;
    vSlider.maximumValue = 1.0;
    vSlider.value = preset.playbackVolume;
    vSlider.minimumTrackTintColor = [UIColor colorWithRed:0.19 green:0.85 blue:0.55 alpha:1.0];
    [vSlider addTarget:self action:@selector(volumeSliderChanged:) forControlEvents:UIControlEventValueChanged];
    [tuneStack addArrangedSubview:vSlider];

    UILabel *rLbl = [[UILabel alloc] init];
    rLbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    rLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.85];
    rLbl.text = [NSString stringWithFormat:@"TTS 语速: %.2f（清晰慢速识别率更高）", preset.speechRate];
    self.rateCaptionLabel = rLbl;
    [tuneStack addArrangedSubview:rLbl];

    UISlider *rSlider = [[UISlider alloc] init];
    rSlider.minimumValue = 0.32;
    rSlider.maximumValue = 0.62;
    rSlider.value = preset.speechRate;
    rSlider.minimumTrackTintColor = [UIColor colorWithRed:0.65 green:0.45 blue:1.0 alpha:1.0];
    [rSlider addTarget:self action:@selector(rateSliderChanged:) forControlEvents:UIControlEventValueChanged];
    [tuneStack addArrangedSubview:rSlider];

    [self.contentStack addArrangedSubview:tuneCard];

    // Card 3: Countdown & Auto-Stop Limits
    UIStackView *limitStack = nil;
    UIView *limitCard = [self makeGlassCardWithStack:&limitStack tint:nil];

    UILabel *limHdr = [[UILabel alloc] init];
    limHdr.text = @"切屏缓冲与定时自动停止";
    limHdr.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    limHdr.textColor = [UIColor whiteColor];
    [limitStack addArrangedSubview:limHdr];

    // Start delay chips
    UILabel *sdLbl = [[UILabel alloc] init];
    sdLbl.text = @"启动前切屏倒计时";
    sdLbl.font = [UIFont systemFontOfSize:12.5];
    sdLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.7];
    [limitStack addArrangedSubview:sdLbl];

    UIStackView *sdRow = [[UIStackView alloc] init];
    sdRow.axis = UILayoutConstraintAxisHorizontal;
    sdRow.spacing = 8.0;
    sdRow.distribution = UIStackViewDistributionFillEqually;
    for (NSNumber *s in @[@0, @3, @5, @8]) {
        NSString *t = s.integerValue == 0 ? @"立即" : [NSString stringWithFormat:@"%ld 秒", (long)s.integerValue];
        [sdRow addArrangedSubview:[self makeChipButton:t active:(preset.startDelaySeconds == s.integerValue) tag:s.integerValue action:@selector(startDelayChipTapped:)]];
    }
    [limitStack addArrangedSubview:sdRow];

    // Max cycles chips
    UILabel *mcLbl = [[UILabel alloc] init];
    mcLbl.text = @"最大循环轮数";
    mcLbl.font = [UIFont systemFontOfSize:12.5];
    mcLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.7];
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

    // Max minutes chips
    UILabel *mmLbl = [[UILabel alloc] init];
    mmLbl.text = @"定时自动停止";
    mmLbl.font = [UIFont systemFontOfSize:12.5];
    mmLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.7];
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

#pragma mark - Tab 1: Voice Routine Studio

- (void)buildRoutineStudioTabForPreset:(VCRoutinePreset *)preset {
    // Top bar: Add Step + New Preset
    UIStackView *topRow = [[UIStackView alloc] init];
    topRow.axis = UILayoutConstraintAxisHorizontal;
    topRow.spacing = 10.0;
    topRow.distribution = UIStackViewDistributionFillEqually;

    VCGlassButton *addStepBtn = [[VCGlassButton alloc] initWithTitle:@"添加口令步骤"
                                                          symbolName:@"plus.circle.fill"
                                                           tintColor:[UIColor colorWithRed:0.08 green:0.65 blue:1.0 alpha:0.45]];
    [addStepBtn.heightAnchor constraintEqualToConstant:48].active = YES;
    [addStepBtn addTarget:self action:@selector(addStepTapped) forControlEvents:UIControlEventTouchUpInside];

    VCGlassButton *newPresetBtn = [[VCGlassButton alloc] initWithTitle:@"新建方案"
                                                            symbolName:@"folder.badge.plus"
                                                             tintColor:[UIColor colorWithRed:0.52 green:0.35 blue:0.98 alpha:0.42]];
    [newPresetBtn.heightAnchor constraintEqualToConstant:48].active = YES;
    [newPresetBtn addTarget:self action:@selector(createNewPresetTapped) forControlEvents:UIControlEventTouchUpInside];

    [topRow addArrangedSubview:addStepBtn];
    [topRow addArrangedSubview:newPresetBtn];
    [self.contentStack addArrangedSubview:topRow];

    UILabel *tip = [[UILabel alloc] init];
    tip.text = @"提示：口令需与你在「语音控制」里保存的手势名称一致。推荐短英文词（go / tap / next）或直接录自己的声音。";
    tip.font = [UIFont systemFontOfSize:12.5];
    tip.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.68];
    tip.numberOfLines = 0;
    [self.contentStack addArrangedSubview:tip];

    for (NSUInteger i = 0; i < preset.steps.count; i++) {
        VCVoiceStep *step = preset.steps[i];
        BOOL isRecThis = (self.recordingStepId != nil && [self.recordingStepId isEqualToString:step.stepId]);

        UIStackView *sStack = nil;
        UIColor *cardTint = isRecThis ? [UIColor colorWithRed:1.0 green:0.22 blue:0.22 alpha:0.28] : nil;
        UIView *card = [self makeGlassCardWithStack:&sStack tint:cardTint];

        // Header line: Phrase + Switch
        UIStackView *hdr = [[UIStackView alloc] init];
        hdr.axis = UILayoutConstraintAxisHorizontal;
        hdr.alignment = UIStackViewAlignmentCenter;
        hdr.spacing = 8.0;

        UILabel *title = [[UILabel alloc] init];
        title.text = [NSString stringWithFormat:@"#%lu 「%@」", (unsigned long)(i + 1), step.commandPhrase];
        title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
        title.textColor = [UIColor whiteColor];

        UISwitch *sw = [[UISwitch alloc] init];
        sw.on = step.isEnabled;
        sw.tag = (NSInteger)i;
        sw.onTintColor = [UIColor colorWithRed:0.19 green:0.85 blue:0.52 alpha:1.0];
        [sw addTarget:self action:@selector(stepSwitchChanged:) forControlEvents:UIControlEventValueChanged];

        [hdr addArrangedSubview:title];
        [hdr addArrangedSubview:sw];
        [sStack addArrangedSubview:hdr];

        // Meta description
        NSString *srcText = (step.sourceType == VCTriggerSourceRecording && [step hasValidRecording])
            ? @"🎙 真人录音"
            : [NSString stringWithFormat:@"🔊 TTS (%@)", [step.languageCode hasPrefix:@"zh"] ? @"中文" : @"英文"];
        UILabel *meta = [[UILabel alloc] init];
        meta.text = [NSString stringWithFormat:@"%@  ·  执行后等待 %.1f 秒", srcText, step.waitAfterSeconds];
        meta.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        meta.textColor = [UIColor colorWithRed:0.35 green:0.86 blue:1.0 alpha:0.95];
        [sStack addArrangedSubview:meta];

        // Mode segmented selector: TTS vs Recording
        UISegmentedControl *srcSeg = [[UISegmentedControl alloc] initWithItems:@[@"TTS 语音", @"真人录音"]];
        srcSeg.selectedSegmentIndex = (step.sourceType == VCTriggerSourceRecording) ? 1 : 0;
        srcSeg.tag = (NSInteger)i;
        [srcSeg addTarget:self action:@selector(stepSourceSegChanged:) forControlEvents:UIControlEventValueChanged];
        [sStack addArrangedSubview:srcSeg];

        // Action pills row: Edit / Record Voice / Test / Delete
        UIStackView *actions = [[UIStackView alloc] init];
        actions.axis = UILayoutConstraintAxisHorizontal;
        actions.spacing = 8.0;
        actions.distribution = UIStackViewDistributionFillEqually;

        UIButton *editBtn = [self makeChipButton:@"改口令/间隔" active:NO tag:(NSInteger)i action:@selector(editStepTapped:)];
        UIButton *recBtn = [self makeChipButton:(isRecThis ? @"⏹ 停止录音" : @"🎙 录真人声")
                                         active:isRecThis
                                            tag:(NSInteger)i
                                         action:@selector(recordStepVoiceTapped:)];
        if (isRecThis) {
            recBtn.backgroundColor = [UIColor colorWithRed:0.95 green:0.25 blue:0.25 alpha:0.92];
        }
        UIButton *testBtn = [self makeChipButton:@"🔊 试播" active:NO tag:(NSInteger)i action:@selector(testStepTapped:)];
        [actions addArrangedSubview:editBtn];
        [actions addArrangedSubview:recBtn];
        [actions addArrangedSubview:testBtn];

        if (preset.steps.count > 1) {
            UIButton *delBtn = [self makeChipButton:@"删除" active:NO tag:(NSInteger)i action:@selector(deleteStepTapped:)];
            delBtn.backgroundColor = [UIColor colorWithRed:0.85 green:0.22 blue:0.22 alpha:0.55];
            [actions addArrangedSubview:delBtn];
        }
        [sStack addArrangedSubview:actions];

        [self.contentStack addArrangedSubview:card];
    }
}

#pragma mark - Tab 2: Setup Guide

- (void)buildSetupGuideTab {
    NSArray<NSDictionary *> *steps = @[
        @{
            @"num": @"01",
            @"title": @"打开 iOS 系统「语音控制」",
            @"body": @"前往「设置 → 辅助功能 → 语音控制」打开。建议同步在「辅助功能快捷键」勾选「语音控制」，以后连按 3 次电源键即可秒开/秒关。",
            @"color": [UIColor colorWithRed:0.08 green:0.65 blue:1.0 alpha:0.35],
        },
        @{
            @"num": @"02",
            @"title": @"在游戏内实录你的操作手势",
            @"body": @"打开目标游戏，对着手机说「开始录制手势」，直接用手指正常点一遍、滑一遍（可连做多轮），说完「停止录制手势」后起个极短英文口令名，如 go 或 tap。",
            @"color": [UIColor colorWithRed:0.52 green:0.35 blue:0.98 alpha:0.35],
        },
        @{
            @"num": @"03",
            @"title": @"在本 App 配置口令并测试",
            @"body": @"切换到「口令编排」填入同样口令（go），设置等待秒数。实测点「🎙 录真人声」录自己清晰念一遍，比 TTS 识别更稳！点「🔊 试播」确认游戏能被触发。",
            @"color": [UIColor colorWithRed:0.15 green:0.78 blue:0.52 alpha:0.35],
        },
        @{
            @"num": @"04",
            @"title": @"开启画中画悬浮窗并切回游戏",
            @"body": @"在「主控台」点「开始挂机」和「开启游戏画中画悬浮窗」，保持外放音量 35%~60%（不戴耳机），切回游戏即可全自动循环；在游戏内点悬浮窗 ▶/⏸ 可随时暂停。",
            @"color": [UIColor colorWithRed:1.0 green:0.58 blue:0.10 alpha:0.35],
        },
    ];

    for (NSDictionary *info in steps) {
        UIStackView *st = nil;
        UIView *card = [self makeGlassCardWithStack:&st tint:info[@"color"]];

        UILabel *hdr = [[UILabel alloc] init];
        hdr.text = [NSString stringWithFormat:@"STEP %@ · %@", info[@"num"], info[@"title"]];
        hdr.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
        hdr.textColor = [UIColor whiteColor];
        hdr.numberOfLines = 0;
        [st addArrangedSubview:hdr];

        UILabel *body = [[UILabel alloc] init];
        body.text = info[@"body"];
        body.font = [UIFont systemFontOfSize:13.5];
        body.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.84];
        body.numberOfLines = 0;
        [st addArrangedSubview:body];

        [self.contentStack addArrangedSubview:card];
    }

    VCGlassButton *openSettingsBtn = [[VCGlassButton alloc] initWithTitle:@"前往 iOS 系统设置"
                                                               symbolName:@"gearshape.fill"
                                                                tintColor:[UIColor colorWithRed:0.10 green:0.58 blue:1.0 alpha:0.48]];
    [openSettingsBtn.heightAnchor constraintEqualToConstant:52].active = YES;
    [openSettingsBtn addTarget:self action:@selector(openSystemSettings) forControlEvents:UIControlEventTouchUpInside];
    [self.contentStack addArrangedSubview:openSettingsBtn];
}

#pragma mark - Live UI Updates

- (void)applyLiveSnapshot:(VCEngineSnapshot *)snap {
    BOOL active = (snap.state == VCEngineStateRunning || snap.state == VCEngineStateCountdown);
    [self.auroraView setActiveAccent:active];

    if (snap.state == VCEngineStateRunning) {
        [self.primaryRunBtn updateTitle:@"暂停挂机"
                             symbolName:@"pause.fill"
                              tintColor:[UIColor colorWithRed:1.0 green:0.62 blue:0.10 alpha:0.55]];
        self.liveStatusLabel.text = [NSString stringWithFormat:@"运行中 · 下次触发「%@」倒计时 %.1fs",
                                     snap.currentPhrase, snap.countdownRemaining];
    } else if (snap.state == VCEngineStateCountdown) {
        [self.primaryRunBtn updateTitle:@"暂停倒计时"
                             symbolName:@"pause.fill"
                              tintColor:[UIColor colorWithRed:1.0 green:0.62 blue:0.10 alpha:0.55]];
        self.liveStatusLabel.text = [NSString stringWithFormat:@"%.1fs 后开始 · 请立即切回游戏", snap.countdownRemaining];
    } else if (snap.state == VCEngineStatePaused) {
        [self.primaryRunBtn updateTitle:@"继续挂机"
                             symbolName:@"play.fill"
                              tintColor:[UIColor colorWithRed:0.12 green:0.78 blue:0.45 alpha:0.55]];
        self.liveStatusLabel.text = snap.statusNote ?: @"已暂停";
    } else {
        [self.primaryRunBtn updateTitle:@"开始挂机"
                             symbolName:@"play.fill"
                              tintColor:[UIColor colorWithRed:0.12 green:0.78 blue:0.45 alpha:0.55]];
        self.liveStatusLabel.text = snap.statusNote ?: @"待机中 · 开启悬浮窗后切进游戏即可挂机";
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
        [eng startWithPreset:[VCRoutineStore sharedStore].activePreset];
    }
}

- (void)tapStop {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    [[VCVoiceEngine sharedEngine] stopWithNote:@"已手动停止"];
}

- (void)tapTogglePiP {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
    BOOL ok = [self.pipHUD togglePictureInPicture];
    if (!ok) {
        [self showAlertTitle:@"无法开启画中画" message:@"请先在「设置 → 通用 → 画中画」确认已允许自动开启画中画，并等待 1 秒后重试。"];
    }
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
    self.volumeCaptionLabel.text = [NSString stringWithFormat:@"口令播报音量: %.0f%%（建议外放 35%%~65%%）", p.playbackVolume * 100.0];
    [[VCRoutineStore sharedStore] save];
}

- (void)rateSliderChanged:(UISlider *)s {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    p.speechRate = s.value;
    self.rateCaptionLabel.text = [NSString stringWithFormat:@"TTS 语速: %.2f（清晰慢速识别率更高）", p.speechRate];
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

#pragma mark - Routine Studio Handlers

- (void)addStepTapped {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    NSArray<NSString *> *samples = @[@"go", @"tap", @"next", @"run"];
    NSString *phrase = samples[p.steps.count % samples.count];
    [p.steps addObject:[VCVoiceStep stepWithPhrase:phrase language:@"en-US" wait:6.0]];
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

- (void)stepSourceSegChanged:(UISegmentedControl *)seg {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    if (seg.tag < 0 || seg.tag >= (NSInteger)p.steps.count) return;
    VCVoiceStep *step = p.steps[seg.tag];
    if (seg.selectedSegmentIndex == 1 && ![step hasValidRecording]) {
        seg.selectedSegmentIndex = 0;
        [self showAlertTitle:@"尚未录制真人声" message:@"请先点击下方「🎙 录真人声」清晰念一遍口令，录制完成后会自动切换为真人录音模式。"];
        return;
    }
    step.sourceType = (seg.selectedSegmentIndex == 1) ? VCTriggerSourceRecording : VCTriggerSourceTTS;
    [[VCRoutineStore sharedStore] save];
    [self rebuildCurrentTabAnimated:NO];
}

- (void)editStepTapped:(UIButton *)btn {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    if (btn.tag < 0 || btn.tag >= (NSInteger)p.steps.count) return;
    VCVoiceStep *step = p.steps[btn.tag];

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"编辑触发口令"
                                                                   message:@"口令必须与「语音控制」手势名称一致；等待秒数建议大于手势执行时长"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"口令名称（如 go / 刷图）";
        tf.text = step.commandPhrase;
    }];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.placeholder = @"执行后等待秒数（如 6.0）";
        tf.keyboardType = UIKeyboardTypeDecimalPad;
        tf.text = [NSString stringWithFormat:@"%.1f", step.waitAfterSeconds];
    }];

    [alert addAction:[UIAlertAction actionWithTitle:@"切换语言 (中/英)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        step.languageCode = [step.languageCode hasPrefix:@"zh"] ? @"en-US" : @"zh-CN";
        [[VCRoutineStore sharedStore] save];
        [self rebuildCurrentTabAnimated:NO];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        NSString *phrase = [alert.textFields[0].text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        double wait = [alert.textFields[1].text doubleValue];
        if (phrase.length > 0) step.commandPhrase = phrase;
        if (wait >= 1.0 && wait <= 600.0) step.waitAfterSeconds = wait;
        [[VCRoutineStore sharedStore] save];
        [self rebuildCurrentTabAnimated:NO];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)recordStepVoiceTapped:(UIButton *)btn {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    if (btn.tag < 0 || btn.tag >= (NSInteger)p.steps.count) return;
    VCVoiceStep *step = p.steps[btn.tag];
    VCVoiceEngine *eng = [VCVoiceEngine sharedEngine];

    if (eng.isRecordingVoiceClip) {
        [eng stopRecordingClipWithCompletion:^(BOOL saved, NSString *errorMsg) {
            self.recordingStepId = nil;
            [self rebuildCurrentTabAnimated:NO];
            if (saved) {
                [VCGlassKit hapticSuccess];
                [self showAlertTitle:@"录制成功" message:@"已自动切换为「真人录音」模式，点击「🔊 试播」即可测试。"];
            } else if (errorMsg) {
                [self showAlertTitle:@"录音未保存" message:errorMsg];
            }
        }];
    } else {
        [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
        [eng startRecordingClipForStep:step completion:^(BOOL started, NSString *errorMsg) {
            if (started) {
                self.recordingStepId = step.stepId;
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
    [[VCVoiceEngine sharedEngine] testStep:p.steps[btn.tag] withPreset:p];
}

- (void)deleteStepTapped:(UIButton *)btn {
    VCRoutinePreset *p = [VCRoutineStore sharedStore].activePreset;
    if (p.steps.count <= 1 || btn.tag < 0 || btn.tag >= (NSInteger)p.steps.count) return;
    [p.steps removeObjectAtIndex:btn.tag];
    [[VCRoutineStore sharedStore] save];
    [self rebuildCurrentTabAnimated:NO];
}

#pragma mark - Preset Management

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
