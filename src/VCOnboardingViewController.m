//
//  VCOnboardingViewController.m
//  VoiceClicker v1.6.1
//
//  Zero-barrier 3-step Blue & White Liquid Glass setup flow:
//  1/3: Install Enable & Disable Voice Control Shortcuts
//  2/3: Turn on Voice Control & record custom gesture inside game/target app
//  3/3: Record trigger voice clip with the same gesture name
//

#import "VCOnboardingViewController.h"
#import "VCGlassKit.h"
#import "VCModels.h"
#import "VCVoiceEngine.h"

static NSString *const kVCEnableShortcutURL  = @"https://www.icloud.com/shortcuts/941cfd995cbf41c1bda3d0bfb773710e";
static NSString *const kVCDisableShortcutURL = @"https://www.icloud.com/shortcuts/ad465a6d3f284de7875fc8ddb1ee29a9";

@interface VCOnboardingViewController ()
@property (nonatomic, strong) VCAuroraBackgroundView *auroraView;
@property (nonatomic, assign) NSInteger currentStep;
@property (nonatomic, strong) UILabel *stepBadgeLabel;
@property (nonatomic, strong) UIButton *skipBtn;
@property (nonatomic, strong) UIView *progressBar1;
@property (nonatomic, strong) UIView *progressBar2;
@property (nonatomic, strong) UIView *progressBar3;
@property (nonatomic, strong) UIStackView *progRow;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *stageStack;
@property (nonatomic, assign) BOOL isRecording;
@property (nonatomic, assign) BOOL didTriggerVoiceControlInStep2;
@end

@implementation VCOnboardingViewController

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleDarkContent;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.94 green:0.97 blue:1.00 alpha:1.0];
    if (self.isGestureGuideOnly) {
        self.currentStep = 1;
    } else {
        self.currentStep = MAX(0, MIN(2, self.initialStep));
    }

    self.auroraView = [[VCAuroraBackgroundView alloc] initWithFrame:self.view.bounds];
    self.auroraView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.auroraView];

    UIView *topBar = [[UIView alloc] init];
    topBar.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:topBar];

    self.stepBadgeLabel = [[UILabel alloc] init];
    self.stepBadgeLabel.font = [UIFont monospacedDigitSystemFontOfSize:13 weight:UIFontWeightBold];
    self.stepBadgeLabel.textColor = [VCGlassKit primaryBlue];
    self.stepBadgeLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [topBar addSubview:self.stepBadgeLabel];

    self.skipBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.skipBtn setTitle:(self.isGestureGuideOnly ? @"关闭" : @"跳过") forState:UIControlStateNormal];
    [self.skipBtn setTitleColor:[VCGlassKit secondarySlateText] forState:UIControlStateNormal];
    self.skipBtn.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    self.skipBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [self.skipBtn addTarget:self action:@selector(skipTapped) forControlEvents:UIControlEventTouchUpInside];
    [topBar addSubview:self.skipBtn];

    self.progRow = [[UIStackView alloc] init];
    self.progRow.axis = UILayoutConstraintAxisHorizontal;
    self.progRow.spacing = 8.0;
    self.progRow.distribution = UIStackViewDistributionFillEqually;
    self.progRow.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.progRow];

    self.progressBar1 = [[UIView alloc] init];
    self.progressBar1.layer.cornerRadius = 3.0;
    self.progressBar2 = [[UIView alloc] init];
    self.progressBar2.layer.cornerRadius = 3.0;
    self.progressBar3 = [[UIView alloc] init];
    self.progressBar3.layer.cornerRadius = 3.0;
    [self.progRow addArrangedSubview:self.progressBar1];
    [self.progRow addArrangedSubview:self.progressBar2];
    [self.progRow addArrangedSubview:self.progressBar3];
    self.progRow.hidden = self.isGestureGuideOnly;

    self.scrollView = [[UIScrollView alloc] init];
    self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.showsVerticalScrollIndicator = NO;
    [VCGlassKit applyModernScrollEdgeEffects:self.scrollView];
    [self.view addSubview:self.scrollView];

    self.stageStack = [[UIStackView alloc] init];
    self.stageStack.axis = UILayoutConstraintAxisVertical;
    self.stageStack.spacing = 15.0;
    self.stageStack.alignment = UIStackViewAlignmentFill;
    self.stageStack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.scrollView addSubview:self.stageStack];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [topBar.topAnchor constraintEqualToAnchor:safe.topAnchor constant:12],
        [topBar.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:24],
        [topBar.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-24],
        [topBar.heightAnchor constraintEqualToConstant:32],

        [self.stepBadgeLabel.centerYAnchor constraintEqualToAnchor:topBar.centerYAnchor],
        [self.stepBadgeLabel.leadingAnchor constraintEqualToAnchor:topBar.leadingAnchor],

        [self.skipBtn.centerYAnchor constraintEqualToAnchor:topBar.centerYAnchor],
        [self.skipBtn.trailingAnchor constraintEqualToAnchor:topBar.trailingAnchor],

        [self.progRow.topAnchor constraintEqualToAnchor:topBar.bottomAnchor constant:10],
        [self.progRow.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:24],
        [self.progRow.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-24],
        [self.progRow.heightAnchor constraintEqualToConstant:6],

        [self.scrollView.topAnchor constraintEqualToAnchor:self.progRow.bottomAnchor constant:8],
        [self.scrollView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.scrollView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.scrollView.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],

        [self.stageStack.topAnchor constraintEqualToAnchor:self.scrollView.topAnchor constant:18],
        [self.stageStack.leadingAnchor constraintEqualToAnchor:self.scrollView.leadingAnchor constant:20],
        [self.stageStack.trailingAnchor constraintEqualToAnchor:self.scrollView.trailingAnchor constant:-20],
        [self.stageStack.bottomAnchor constraintEqualToAnchor:self.scrollView.bottomAnchor constant:-26],
        [self.stageStack.widthAnchor constraintEqualToAnchor:self.scrollView.widthAnchor constant:-40],
    ]];

    [self rebuildStageAnimated:NO];
}

#pragma mark - Reusable Glass Building Blocks

- (UIView *)makeGlassCardWithStack:(UIStackView * __autoreleasing *)outStack {
    UIView *shadowWrap = [[UIView alloc] init];
    shadowWrap.layer.shadowColor = [UIColor colorWithRed:0.06 green:0.24 blue:0.62 alpha:1.0].CGColor;
    shadowWrap.layer.shadowOpacity = 0.09;
    shadowWrap.layer.shadowRadius = 18.0;
    shadowWrap.layer.shadowOffset = CGSizeMake(0, 6);

    UIVisualEffectView *card = [VCGlassKit glassSurfaceWithCornerRadius:26.0
                                                                  style:VCGlassStyleRegular
                                                              tintColor:[UIColor colorWithRed:0.95 green:0.98 blue:1.00 alpha:0.86]
                                                            interactive:NO];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    [shadowWrap addSubview:card];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 13.0;
    stack.alignment = UIStackViewAlignmentFill;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [card.contentView addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [card.topAnchor constraintEqualToAnchor:shadowWrap.topAnchor],
        [card.bottomAnchor constraintEqualToAnchor:shadowWrap.bottomAnchor],
        [card.leadingAnchor constraintEqualToAnchor:shadowWrap.leadingAnchor],
        [card.trailingAnchor constraintEqualToAnchor:shadowWrap.trailingAnchor],

        [stack.topAnchor constraintEqualToAnchor:card.contentView.topAnchor constant:20],
        [stack.bottomAnchor constraintEqualToAnchor:card.contentView.bottomAnchor constant:-20],
        [stack.leadingAnchor constraintEqualToAnchor:card.contentView.leadingAnchor constant:18],
        [stack.trailingAnchor constraintEqualToAnchor:card.contentView.trailingAnchor constant:-18],
    ]];

    if (outStack) *outStack = stack;
    return shadowWrap;
}

- (UIView *)makeHeroIconWithSymbol:(NSString *)symbol tint:(UIColor *)tint {
    UIView *wrap = [[UIView alloc] init];
    UIView *circle = [[UIView alloc] init];
    circle.backgroundColor = [tint colorWithAlphaComponent:0.13];
    circle.layer.cornerRadius = 21.0;
    circle.layer.cornerCurve = kCACornerCurveContinuous;
    circle.translatesAutoresizingMaskIntoConstraints = NO;
    [wrap addSubview:circle];

    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:32 weight:UIImageSymbolWeightBold];
    UIImageView *iv = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbol withConfiguration:cfg]];
    iv.tintColor = tint;
    iv.contentMode = UIViewContentModeScaleAspectFit;
    iv.translatesAutoresizingMaskIntoConstraints = NO;
    [circle addSubview:iv];

    [NSLayoutConstraint activateConstraints:@[
        [wrap.heightAnchor constraintEqualToConstant:66],
        [circle.widthAnchor constraintEqualToConstant:66],
        [circle.heightAnchor constraintEqualToConstant:66],
        [circle.centerXAnchor constraintEqualToAnchor:wrap.centerXAnchor],
        [circle.centerYAnchor constraintEqualToAnchor:wrap.centerYAnchor],
        [iv.centerXAnchor constraintEqualToAnchor:circle.centerXAnchor],
        [iv.centerYAnchor constraintEqualToAnchor:circle.centerYAnchor],
    ]];
    return wrap;
}

- (UIView *)makeNumberedGuideRow:(NSString *)num title:(NSString *)title detail:(NSString *)detail {
    UIView *badge = [[UIView alloc] init];
    badge.backgroundColor = [VCGlassKit primaryBlue];
    badge.layer.cornerRadius = 13.0;
    badge.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *nLbl = [[UILabel alloc] init];
    nLbl.text = num;
    nLbl.font = [UIFont monospacedDigitSystemFontOfSize:13 weight:UIFontWeightBold];
    nLbl.textColor = [UIColor whiteColor];
    nLbl.textAlignment = NSTextAlignmentCenter;
    nLbl.translatesAutoresizingMaskIntoConstraints = NO;
    [badge addSubview:nLbl];

    [NSLayoutConstraint activateConstraints:@[
        [badge.widthAnchor constraintEqualToConstant:26],
        [badge.heightAnchor constraintEqualToConstant:26],
        [nLbl.centerXAnchor constraintEqualToAnchor:badge.centerXAnchor],
        [nLbl.centerYAnchor constraintEqualToAnchor:badge.centerYAnchor],
    ]];

    UILabel *tLbl = [[UILabel alloc] init];
    tLbl.text = title;
    tLbl.font = [UIFont systemFontOfSize:14.5 weight:UIFontWeightBold];
    tLbl.textColor = [VCGlassKit deepNavyText];
    tLbl.numberOfLines = 0;

    UILabel *dLbl = [[UILabel alloc] init];
    dLbl.text = detail;
    dLbl.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightRegular];
    dLbl.textColor = [VCGlassKit secondarySlateText];
    dLbl.numberOfLines = 0;

    UIStackView *txt = [[UIStackView alloc] initWithArrangedSubviews:@[tLbl, dLbl]];
    txt.axis = UILayoutConstraintAxisVertical;
    txt.spacing = 2.5;

    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[badge, txt]];
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentTop;
    row.spacing = 11.0;
    return row;
}

#pragma mark - Stage Rendering

- (void)rebuildStageAnimated:(BOOL)animated {
    for (UIView *v in [self.stageStack.arrangedSubviews copy]) {
        [self.stageStack removeArrangedSubview:v];
        [v removeFromSuperview];
    }

    if (self.isGestureGuideOnly) {
        self.stepBadgeLabel.text = @"新手势录制指引";
    } else {
        self.stepBadgeLabel.text = [NSString stringWithFormat:@"准备步骤 %ld / 3", (long)(self.currentStep + 1)];
    }

    UIColor *activeBlue = [VCGlassKit primaryBlue];
    UIColor *inactiveBlue = [activeBlue colorWithAlphaComponent:0.18];
    self.progressBar1.backgroundColor = activeBlue;
    self.progressBar2.backgroundColor = (self.currentStep >= 1) ? activeBlue : inactiveBlue;
    self.progressBar3.backgroundColor = (self.currentStep >= 2) ? activeBlue : inactiveBlue;

    if (self.currentStep == 0) {
        [self buildStep1Shortcuts];
    } else if (self.currentStep == 1) {
        [self buildStep2RecordGestureInGame];
    } else {
        [self buildStep3RecordVoice];
    }

    [self.scrollView setContentOffset:CGPointZero animated:NO];

    if (animated) {
        self.stageStack.alpha = 0.0;
        self.stageStack.transform = CGAffineTransformMakeTranslation(0, 12);
        [UIView animateWithDuration:0.24 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
            self.stageStack.alpha = 1.0;
            self.stageStack.transform = CGAffineTransformIdentity;
        } completion:nil];
    }
}

#pragma mark - Step 1 / 3: Install Shortcuts

- (void)buildStep1Shortcuts {
    VCRoutineStore *store = [VCRoutineStore sharedStore];

    [self.stageStack addArrangedSubview:[self makeHeroIconWithSymbol:@"bolt.circle.fill" tint:[VCGlassKit primaryBlue]]];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"安装快捷指令";
    title.font = [UIFont systemFontOfSize:25 weight:UIFontWeightBold];
    title.textColor = [VCGlassKit deepNavyText];
    title.textAlignment = NSTextAlignmentCenter;
    [self.stageStack addArrangedSubview:title];

    UILabel *sub = [[UILabel alloc] init];
    sub.text = @"先添加两条指令，用于一键开关「语音控制」";
    sub.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightMedium];
    sub.textColor = [VCGlassKit secondarySlateText];
    sub.textAlignment = NSTextAlignmentCenter;
    sub.numberOfLines = 0;
    [self.stageStack addArrangedSubview:sub];

    UIStackView *cardStack = nil;
    UIView *card = [self makeGlassCardWithStack:&cardStack];

    UIColor *doneGreen = [UIColor colorWithRed:0.10 green:0.68 blue:0.36 alpha:1.0];

    VCGlassButton *enableBtn = [[VCGlassButton alloc]
        initWithTitle:(store.installedEnableShortcut ? @"已添加「开启语音控制」" : @"添加「开启语音控制」")
           symbolName:(store.installedEnableShortcut ? @"checkmark.circle.fill" : @"plus.app.fill")
            tintColor:(store.installedEnableShortcut ? doneGreen : [VCGlassKit primaryBlue])
      foregroundColor:[UIColor whiteColor]];
    [enableBtn.heightAnchor constraintEqualToConstant:50].active = YES;
    [enableBtn addTarget:self action:@selector(tapInstallEnable) forControlEvents:UIControlEventTouchUpInside];
    [cardStack addArrangedSubview:enableBtn];

    VCGlassButton *disableBtn = [[VCGlassButton alloc]
        initWithTitle:(store.installedDisableShortcut ? @"已添加「关闭语音控制」" : @"添加「关闭语音控制」")
           symbolName:(store.installedDisableShortcut ? @"checkmark.circle.fill" : @"plus.app.fill")
            tintColor:(store.installedDisableShortcut ? doneGreen : [UIColor colorWithWhite:1.0 alpha:0.94])
      foregroundColor:(store.installedDisableShortcut ? [UIColor whiteColor] : [VCGlassKit primaryBlue])];
    [disableBtn.heightAnchor constraintEqualToConstant:50].active = YES;
    [disableBtn addTarget:self action:@selector(tapInstallDisable) forControlEvents:UIControlEventTouchUpInside];
    [cardStack addArrangedSubview:disableBtn];

    [self.stageStack addArrangedSubview:card];

    VCGlassButton *nextBtn = [[VCGlassButton alloc] initWithTitle:@"下一步：去游戏录手势"
                                                       symbolName:@"arrow.right.circle.fill"
                                                        tintColor:[VCGlassKit primaryBlue]
                                                  foregroundColor:[UIColor whiteColor]];
    [nextBtn.heightAnchor constraintEqualToConstant:52].active = YES;
    [nextBtn addTarget:self action:@selector(tapNextToStep2) forControlEvents:UIControlEventTouchUpInside];
    [self.stageStack addArrangedSubview:nextBtn];
}

#pragma mark - Step 2 / 3: Beginner Guide to Record Gesture in Game/App

- (void)buildStep2RecordGestureInGame {
    [self.stageStack addArrangedSubview:[self makeHeroIconWithSymbol:@"hand.tap.fill" tint:[VCGlassKit primaryBlue]]];

    UILabel *title = [[UILabel alloc] init];
    title.text = self.isGestureGuideOnly ? @"添加新手势录制" : @"去游戏里录手势";
    title.font = [UIFont systemFontOfSize:25 weight:UIFontWeightBold];
    title.textColor = [VCGlassKit deepNavyText];
    title.textAlignment = NSTextAlignmentCenter;
    [self.stageStack addArrangedSubview:title];

    UILabel *sub = [[UILabel alloc] init];
    sub.text = @"前提：先开启「语音控制」，才能在游戏画面直接录手势";
    sub.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
    sub.textColor = [VCGlassKit primaryBlue];
    sub.textAlignment = NSTextAlignmentCenter;
    sub.numberOfLines = 0;
    [self.stageStack addArrangedSubview:sub];

    UIStackView *cardStack = nil;
    UIView *card = [self makeGlassCardWithStack:&cardStack];

    [cardStack addArrangedSubview:[self makeNumberedGuideRow:@"1"
                                                       title:@"先开启「语音控制」"
                                                      detail:@"点下方蓝色按钮，屏幕顶部出现蓝色麦克风即已开启（首次使用需在系统设置打开一次等待下载语音包）"]];

    [cardStack addArrangedSubview:[self makeNumberedGuideRow:@"2"
                                                       title:@"切到游戏或目标 App 页面"
                                                      detail:@"打开你要自动点击的画面，对准按钮位置"]];

    [cardStack addArrangedSubview:[self makeNumberedGuideRow:@"3"
                                                       title:@"说「开始录制手势」→ 点击屏幕"
                                                      detail:@"依次点击要连点的位置，点完后说「停止录制手势」"]];

    [cardStack addArrangedSubview:[self makeNumberedGuideRow:@"4"
                                                       title:@"起个短名字并点「存储」"
                                                      detail:@"例如起名「攻击」或「点击」，存好后切回本 App"]];

    UIColor *doneGreen = [UIColor colorWithRed:0.10 green:0.68 blue:0.36 alpha:1.0];
    VCGlassButton *enableVCBtn = [[VCGlassButton alloc]
        initWithTitle:(self.didTriggerVoiceControlInStep2 ? @"已触发开启，切去游戏录制" : @"先开启语音控制，去游戏录制")
           symbolName:(self.didTriggerVoiceControlInStep2 ? @"checkmark.circle.fill" : @"mic.badge.plus")
            tintColor:(self.didTriggerVoiceControlInStep2 ? doneGreen : [VCGlassKit primaryBlue])
      foregroundColor:[UIColor whiteColor]];
    [enableVCBtn.heightAnchor constraintEqualToConstant:48].active = YES;
    [enableVCBtn addTarget:self action:@selector(tapEnableVoiceControlForRecording) forControlEvents:UIControlEventTouchUpInside];
    [cardStack addArrangedSubview:enableVCBtn];

    VCGlassButton *manualBtn = [[VCGlassButton alloc] initWithTitle:@"备选：在系统设置里手动新建手势"
                                                         symbolName:@"gearshape.fill"
                                                          tintColor:[UIColor colorWithWhite:1.0 alpha:0.94]
                                                    foregroundColor:[VCGlassKit primaryBlue]];
    manualBtn.titleLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
    [manualBtn.heightAnchor constraintEqualToConstant:42].active = YES;
    [manualBtn addTarget:self action:@selector(tapShowManualSettingsPath) forControlEvents:UIControlEventTouchUpInside];
    [cardStack addArrangedSubview:manualBtn];

    [self.stageStack addArrangedSubview:card];

    if (self.isGestureGuideOnly) {
        VCGlassButton *doneBtn = [[VCGlassButton alloc] initWithTitle:@"已录好手势，返回添加口令"
                                                           symbolName:@"checkmark.circle.fill"
                                                            tintColor:[VCGlassKit primaryBlue]
                                                      foregroundColor:[UIColor whiteColor]];
        [doneBtn.heightAnchor constraintEqualToConstant:50].active = YES;
        [doneBtn addTarget:self action:@selector(tapDismissGuideOnly) forControlEvents:UIControlEventTouchUpInside];
        [self.stageStack addArrangedSubview:doneBtn];
    } else {
        UIStackView *navRow = [[UIStackView alloc] init];
        navRow.axis = UILayoutConstraintAxisHorizontal;
        navRow.spacing = 10.0;
        navRow.distribution = UIStackViewDistributionFillProportionally;

        VCGlassButton *backBtn = [[VCGlassButton alloc] initWithTitle:@"上一步"
                                                           symbolName:@"chevron.left"
                                                            tintColor:[UIColor colorWithWhite:1.0 alpha:0.92]
                                                      foregroundColor:[VCGlassKit primaryBlue]];
        [backBtn.heightAnchor constraintEqualToConstant:50].active = YES;
        [backBtn.widthAnchor constraintEqualToConstant:106].active = YES;
        [backBtn addTarget:self action:@selector(tapBackToStep1) forControlEvents:UIControlEventTouchUpInside];

        VCGlassButton *nextBtn = [[VCGlassButton alloc] initWithTitle:@"已录好，去录声音"
                                                           symbolName:@"arrow.right.circle.fill"
                                                            tintColor:[VCGlassKit primaryBlue]
                                                      foregroundColor:[UIColor whiteColor]];
        [nextBtn.heightAnchor constraintEqualToConstant:50].active = YES;
        [nextBtn addTarget:self action:@selector(tapNextToStep3) forControlEvents:UIControlEventTouchUpInside];

        [navRow addArrangedSubview:backBtn];
        [navRow addArrangedSubview:nextBtn];
        [self.stageStack addArrangedSubview:navRow];
    }
}

#pragma mark - Step 3 / 3: Record Trigger Voice Clip

- (void)buildStep3RecordVoice {
    VCRoutinePreset *preset = [VCRoutineStore sharedStore].activePreset;
    VCVoiceStep *step = preset.steps.firstObject;
    BOOL hasRec = step ? [step hasValidRecording] : NO;
    UIColor *accent = self.isRecording
        ? [UIColor colorWithRed:0.92 green:0.22 blue:0.22 alpha:1.0]
        : [VCGlassKit primaryBlue];

    [self.stageStack addArrangedSubview:[self makeHeroIconWithSymbol:(self.isRecording ? @"waveform.circle.fill" : @"mic.circle.fill") tint:accent]];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"录制开始声音";
    title.font = [UIFont systemFontOfSize:25 weight:UIFontWeightBold];
    title.textColor = [VCGlassKit deepNavyText];
    title.textAlignment = NSTextAlignmentCenter;
    [self.stageStack addArrangedSubview:title];

    UILabel *sub = [[UILabel alloc] init];
    sub.text = @"念出你刚才给手势起的名字（如「攻击」），挂机时会自动循环播报";
    sub.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightMedium];
    sub.textColor = [VCGlassKit secondarySlateText];
    sub.textAlignment = NSTextAlignmentCenter;
    sub.numberOfLines = 0;
    [self.stageStack addArrangedSubview:sub];

    UIStackView *cardStack = nil;
    UIView *card = [self makeGlassCardWithStack:&cardStack];

    UILabel *status = [[UILabel alloc] init];
    status.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    status.textAlignment = NSTextAlignmentCenter;
    if (self.isRecording) {
        status.text = @"正在录音… 请清晰念出手势名字";
        status.textColor = [UIColor colorWithRed:0.88 green:0.18 blue:0.18 alpha:1.0];
    } else if (hasRec) {
        status.text = [NSString stringWithFormat:@"已录制 %.1f 秒", MAX(0.3, step.recordingDuration)];
        status.textColor = [UIColor colorWithRed:0.10 green:0.64 blue:0.34 alpha:1.0];
    } else {
        status.text = @"尚未录制";
        status.textColor = [VCGlassKit secondarySlateText];
    }
    [cardStack addArrangedSubview:status];

    VCGlassButton *recBtn = [[VCGlassButton alloc]
        initWithTitle:(self.isRecording ? @"停止并保存" : (hasRec ? @"重新录制" : @"点击开始录制"))
           symbolName:(self.isRecording ? @"stop.circle.fill" : @"mic.circle.fill")
            tintColor:accent
      foregroundColor:[UIColor whiteColor]];
    [recBtn.heightAnchor constraintEqualToConstant:52].active = YES;
    [recBtn addTarget:self action:@selector(tapRecordPrimary) forControlEvents:UIControlEventTouchUpInside];
    [cardStack addArrangedSubview:recBtn];

    if (hasRec && !self.isRecording) {
        VCGlassButton *playBtn = [[VCGlassButton alloc] initWithTitle:@"试播确认"
                                                           symbolName:@"speaker.wave.2.fill"
                                                            tintColor:[UIColor colorWithWhite:1.0 alpha:0.94]
                                                      foregroundColor:[VCGlassKit primaryBlue]];
        [playBtn.heightAnchor constraintEqualToConstant:44].active = YES;
        [playBtn addTarget:self action:@selector(tapTestPrimary) forControlEvents:UIControlEventTouchUpInside];
        [cardStack addArrangedSubview:playBtn];
    }

    [self.stageStack addArrangedSubview:card];

    UIStackView *navRow = [[UIStackView alloc] init];
    navRow.axis = UILayoutConstraintAxisHorizontal;
    navRow.spacing = 10.0;
    navRow.distribution = UIStackViewDistributionFillProportionally;

    VCGlassButton *backBtn = [[VCGlassButton alloc] initWithTitle:@"上一步"
                                                       symbolName:@"chevron.left"
                                                        tintColor:[UIColor colorWithWhite:1.0 alpha:0.92]
                                                  foregroundColor:[VCGlassKit primaryBlue]];
    [backBtn.heightAnchor constraintEqualToConstant:50].active = YES;
    [backBtn.widthAnchor constraintEqualToConstant:106].active = YES;
    [backBtn addTarget:self action:@selector(tapBackToStep2) forControlEvents:UIControlEventTouchUpInside];

    VCGlassButton *doneBtn = [[VCGlassButton alloc] initWithTitle:@"完成，进入主控台"
                                                       symbolName:@"checkmark.circle.fill"
                                                        tintColor:[VCGlassKit primaryBlue]
                                                  foregroundColor:[UIColor whiteColor]];
    [doneBtn.heightAnchor constraintEqualToConstant:50].active = YES;
    [doneBtn addTarget:self action:@selector(tapFinish) forControlEvents:UIControlEventTouchUpInside];

    [navRow addArrangedSubview:backBtn];
    [navRow addArrangedSubview:doneBtn];
    [self.stageStack addArrangedSubview:navRow];
}

#pragma mark - Actions

- (void)tapInstallEnable {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
    VCRoutineStore *store = [VCRoutineStore sharedStore];
    store.activePreset.enableShortcutName = @"开启语音控制";
    store.installedEnableShortcut = YES;
    [store save];
    [self rebuildStageAnimated:NO];
    NSURL *url = [NSURL URLWithString:kVCEnableShortcutURL];
    if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

- (void)tapInstallDisable {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
    VCRoutineStore *store = [VCRoutineStore sharedStore];
    store.activePreset.disableShortcutName = @"关闭语音控制";
    store.installedDisableShortcut = YES;
    [store save];
    [self rebuildStageAnimated:NO];
    NSURL *url = [NSURL URLWithString:kVCDisableShortcutURL];
    if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

- (void)tapEnableVoiceControlForRecording {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
    self.didTriggerVoiceControlInStep2 = YES;
    [self rebuildStageAnimated:NO];
    NSString *name = [VCRoutineStore sharedStore].activePreset.enableShortcutName ?: @"开启语音控制";
    [[VCVoiceEngine sharedEngine] runAppleShortcutNamed:name];
}

- (void)tapShowManualSettingsPath {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"系统设置手动新建手势"
                                                               message:@"1. 打开「设置 → 辅助功能 → 语音控制」并开启\n2. 点「命令 → 自定 → 创建新命令」\n3. 输入简短口令（如「攻击」）\n4. 操作选「运行自定手势」，点击屏幕对应位置并点「存储」\n5. 返回本 App 录制相同名字的声音即可"
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"去打开系统设置" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        NSURL *u = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
        if (u) [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:nil];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)tapNextToStep2 {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    self.currentStep = 1;
    [self rebuildStageAnimated:YES];
}

- (void)tapBackToStep1 {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    self.currentStep = 0;
    [self rebuildStageAnimated:YES];
}

- (void)tapNextToStep3 {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    self.currentStep = 2;
    [self rebuildStageAnimated:YES];
}

- (void)tapBackToStep2 {
    if (self.isRecording) return;
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    self.currentStep = 1;
    [self rebuildStageAnimated:YES];
}

- (void)tapRecordPrimary {
    VCRoutinePreset *preset = [VCRoutineStore sharedStore].activePreset;
    VCVoiceStep *step = preset.steps.firstObject;
    if (!step) return;
    VCVoiceEngine *eng = [VCVoiceEngine sharedEngine];

    if (eng.isRecordingVoiceClip) {
        [eng stopRecordingClipWithCompletion:^(BOOL saved, NSTimeInterval duration, NSString *errorMsg) {
            self.isRecording = NO;
            [self rebuildStageAnimated:NO];
            if (saved) {
                [VCGlassKit hapticSuccess];
            } else if (errorMsg) {
                UIAlertController *a = [UIAlertController alertControllerWithTitle:@"录音未保存" message:errorMsg preferredStyle:UIAlertControllerStyleAlert];
                [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
                [self presentViewController:a animated:YES completion:nil];
            }
        }];
    } else {
        [VCGlassKit hapticImpact:UIImpactFeedbackStyleMedium];
        [eng startRecordingClipForStep:step completion:^(BOOL started, NSString *errorMsg) {
            if (started) {
                self.isRecording = YES;
                [self rebuildStageAnimated:NO];
            } else if (errorMsg) {
                UIAlertController *a = [UIAlertController alertControllerWithTitle:@"无法录音" message:errorMsg preferredStyle:UIAlertControllerStyleAlert];
                [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
                [self presentViewController:a animated:YES completion:nil];
            }
        }];
    }
}

- (void)tapTestPrimary {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    VCRoutinePreset *preset = [VCRoutineStore sharedStore].activePreset;
    if (preset.steps.firstObject) {
        [[VCVoiceEngine sharedEngine] testStep:preset.steps.firstObject withPreset:preset];
    }
}

- (void)tapDismissGuideOnly {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    [self dismissViewControllerAnimated:YES completion:^{
        if (self.onCompleted) self.onCompleted();
    }];
}

- (void)tapFinish {
    if (self.isRecording && [VCVoiceEngine sharedEngine].isRecordingVoiceClip) {
        self.isRecording = NO;
        [[VCVoiceEngine sharedEngine] stopRecordingClipWithCompletion:^(BOOL saved, NSTimeInterval duration, NSString * _Nullable errorMsg) {}];
    }
    [VCGlassKit hapticSuccess];
    VCRoutineStore *store = [VCRoutineStore sharedStore];
    store.hasCompletedOnboarding = YES;
    [store save];
    [self dismissViewControllerAnimated:YES completion:^{
        if (self.onCompleted) self.onCompleted();
    }];
}

- (void)skipTapped {
    if (self.isGestureGuideOnly) {
        [self tapDismissGuideOnly];
    } else {
        [self tapFinish];
    }
}

@end
