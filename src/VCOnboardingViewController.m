//
//  VCOnboardingViewController.m
//  VoiceClicker v1.6.0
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
@property (nonatomic, strong) UIView *progressBar1;
@property (nonatomic, strong) UIView *progressBar2;
@property (nonatomic, strong) UIStackView *stageStack;
@property (nonatomic, assign) BOOL isRecording;
@end

@implementation VCOnboardingViewController

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleDarkContent;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.94 green:0.97 blue:1.00 alpha:1.0];
    self.currentStep = (self.initialStep == 1) ? 1 : 0;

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

    UIButton *skipBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [skipBtn setTitle:@"跳过" forState:UIControlStateNormal];
    [skipBtn setTitleColor:[VCGlassKit secondarySlateText] forState:UIControlStateNormal];
    skipBtn.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    skipBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [skipBtn addTarget:self action:@selector(skipTapped) forControlEvents:UIControlEventTouchUpInside];
    [topBar addSubview:skipBtn];

    UIStackView *progRow = [[UIStackView alloc] init];
    progRow.axis = UILayoutConstraintAxisHorizontal;
    progRow.spacing = 8.0;
    progRow.distribution = UIStackViewDistributionFillEqually;
    progRow.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:progRow];

    self.progressBar1 = [[UIView alloc] init];
    self.progressBar1.layer.cornerRadius = 3.0;
    self.progressBar2 = [[UIView alloc] init];
    self.progressBar2.layer.cornerRadius = 3.0;
    [progRow addArrangedSubview:self.progressBar1];
    [progRow addArrangedSubview:self.progressBar2];

    self.stageStack = [[UIStackView alloc] init];
    self.stageStack.axis = UILayoutConstraintAxisVertical;
    self.stageStack.spacing = 18.0;
    self.stageStack.alignment = UIStackViewAlignmentFill;
    self.stageStack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.stageStack];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [topBar.topAnchor constraintEqualToAnchor:safe.topAnchor constant:12],
        [topBar.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:24],
        [topBar.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-24],
        [topBar.heightAnchor constraintEqualToConstant:32],

        [self.stepBadgeLabel.centerYAnchor constraintEqualToAnchor:topBar.centerYAnchor],
        [self.stepBadgeLabel.leadingAnchor constraintEqualToAnchor:topBar.leadingAnchor],

        [skipBtn.centerYAnchor constraintEqualToAnchor:topBar.centerYAnchor],
        [skipBtn.trailingAnchor constraintEqualToAnchor:topBar.trailingAnchor],

        [progRow.topAnchor constraintEqualToAnchor:topBar.bottomAnchor constant:10],
        [progRow.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:24],
        [progRow.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-24],
        [progRow.heightAnchor constraintEqualToConstant:6],

        [self.stageStack.centerYAnchor constraintEqualToAnchor:safe.centerYAnchor constant:10],
        [self.stageStack.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:22],
        [self.stageStack.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-22],
    ]];

    [self rebuildStageAnimated:NO];
}

- (UIView *)makeGlassCardWithStack:(UIStackView * __autoreleasing *)outStack {
    UIView *shadowWrap = [[UIView alloc] init];
    shadowWrap.layer.shadowColor = [UIColor colorWithRed:0.06 green:0.24 blue:0.62 alpha:1.0].CGColor;
    shadowWrap.layer.shadowOpacity = 0.09;
    shadowWrap.layer.shadowRadius = 18.0;
    shadowWrap.layer.shadowOffset = CGSizeMake(0, 6);

    UIVisualEffectView *card = [VCGlassKit glassSurfaceWithCornerRadius:26.0
                                                                  style:VCGlassStyleRegular
                                                              tintColor:[UIColor colorWithRed:0.95 green:0.98 blue:1.00 alpha:0.84]
                                                            interactive:NO];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    [shadowWrap addSubview:card];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 14.0;
    stack.alignment = UIStackViewAlignmentFill;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [card.contentView addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [card.topAnchor constraintEqualToAnchor:shadowWrap.topAnchor],
        [card.bottomAnchor constraintEqualToAnchor:shadowWrap.bottomAnchor],
        [card.leadingAnchor constraintEqualToAnchor:shadowWrap.leadingAnchor],
        [card.trailingAnchor constraintEqualToAnchor:shadowWrap.trailingAnchor],

        [stack.topAnchor constraintEqualToAnchor:card.contentView.topAnchor constant:22],
        [stack.bottomAnchor constraintEqualToAnchor:card.contentView.bottomAnchor constant:-22],
        [stack.leadingAnchor constraintEqualToAnchor:card.contentView.leadingAnchor constant:20],
        [stack.trailingAnchor constraintEqualToAnchor:card.contentView.trailingAnchor constant:-20],
    ]];

    if (outStack) *outStack = stack;
    return shadowWrap;
}

- (UIView *)makeHeroIconWithSymbol:(NSString *)symbol tint:(UIColor *)tint {
    UIView *wrap = [[UIView alloc] init];
    UIView *circle = [[UIView alloc] init];
    circle.backgroundColor = [tint colorWithAlphaComponent:0.13];
    circle.layer.cornerRadius = 22.0;
    circle.layer.cornerCurve = kCACornerCurveContinuous;
    circle.translatesAutoresizingMaskIntoConstraints = NO;
    [wrap addSubview:circle];

    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:34 weight:UIImageSymbolWeightBold];
    UIImageView *iv = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbol withConfiguration:cfg]];
    iv.tintColor = tint;
    iv.contentMode = UIViewContentModeScaleAspectFit;
    iv.translatesAutoresizingMaskIntoConstraints = NO;
    [circle addSubview:iv];

    [NSLayoutConstraint activateConstraints:@[
        [wrap.heightAnchor constraintEqualToConstant:72],
        [circle.widthAnchor constraintEqualToConstant:72],
        [circle.heightAnchor constraintEqualToConstant:72],
        [circle.centerXAnchor constraintEqualToAnchor:wrap.centerXAnchor],
        [circle.centerYAnchor constraintEqualToAnchor:wrap.centerYAnchor],
        [iv.centerXAnchor constraintEqualToAnchor:circle.centerXAnchor],
        [iv.centerYAnchor constraintEqualToAnchor:circle.centerYAnchor],
    ]];
    return wrap;
}

- (void)rebuildStageAnimated:(BOOL)animated {
    for (UIView *v in [self.stageStack.arrangedSubviews copy]) {
        [self.stageStack removeArrangedSubview:v];
        [v removeFromSuperview];
    }

    self.stepBadgeLabel.text = [NSString stringWithFormat:@"准备步骤 %ld / 2", (long)(self.currentStep + 1)];
    self.progressBar1.backgroundColor = [VCGlassKit primaryBlue];
    self.progressBar2.backgroundColor = (self.currentStep >= 1)
        ? [VCGlassKit primaryBlue]
        : [[VCGlassKit primaryBlue] colorWithAlphaComponent:0.18];

    if (self.currentStep == 0) {
        [self buildStep1Shortcuts];
    } else {
        [self buildStep2RecordVoice];
    }

    if (animated) {
        self.stageStack.alpha = 0.0;
        self.stageStack.transform = CGAffineTransformMakeTranslation(0, 12);
        [UIView animateWithDuration:0.25 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
            self.stageStack.alpha = 1.0;
            self.stageStack.transform = CGAffineTransformIdentity;
        } completion:nil];
    }
}

- (void)buildStep1Shortcuts {
    VCRoutineStore *store = [VCRoutineStore sharedStore];

    [self.stageStack addArrangedSubview:[self makeHeroIconWithSymbol:@"bolt.circle.fill" tint:[VCGlassKit primaryBlue]]];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"安装快捷指令";
    title.font = [UIFont systemFontOfSize:26 weight:UIFontWeightBold];
    title.textColor = [VCGlassKit deepNavyText];
    title.textAlignment = NSTextAlignmentCenter;
    [self.stageStack addArrangedSubview:title];

    UILabel *sub = [[UILabel alloc] init];
    sub.text = @"先添加两条指令，用于自动开关语音控制";
    sub.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    sub.textColor = [VCGlassKit secondarySlateText];
    sub.textAlignment = NSTextAlignmentCenter;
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
            tintColor:(store.installedDisableShortcut ? doneGreen : [UIColor colorWithWhite:1.0 alpha:0.92])
      foregroundColor:(store.installedDisableShortcut ? [UIColor whiteColor] : [VCGlassKit primaryBlue])];
    [disableBtn.heightAnchor constraintEqualToConstant:50].active = YES;
    [disableBtn addTarget:self action:@selector(tapInstallDisable) forControlEvents:UIControlEventTouchUpInside];
    [cardStack addArrangedSubview:disableBtn];

    [self.stageStack addArrangedSubview:card];

    VCGlassButton *nextBtn = [[VCGlassButton alloc] initWithTitle:@"下一步：录制声音"
                                                       symbolName:@"arrow.right.circle.fill"
                                                        tintColor:[VCGlassKit primaryBlue]
                                                  foregroundColor:[UIColor whiteColor]];
    [nextBtn.heightAnchor constraintEqualToConstant:52].active = YES;
    [nextBtn addTarget:self action:@selector(tapNextToRecord) forControlEvents:UIControlEventTouchUpInside];
    [self.stageStack addArrangedSubview:nextBtn];
}

- (void)buildStep2RecordVoice {
    VCRoutinePreset *preset = [VCRoutineStore sharedStore].activePreset;
    VCVoiceStep *step = preset.steps.firstObject;
    BOOL hasRec = step ? [step hasValidRecording] : NO;
    UIColor *accent = self.isRecording
        ? [UIColor colorWithRed:0.92 green:0.22 blue:0.22 alpha:1.0]
        : [VCGlassKit primaryBlue];

    [self.stageStack addArrangedSubview:[self makeHeroIconWithSymbol:(self.isRecording ? @"waveform.circle.fill" : @"mic.circle.fill") tint:accent]];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"录制开始声音";
    title.font = [UIFont systemFontOfSize:26 weight:UIFontWeightBold];
    title.textColor = [VCGlassKit deepNavyText];
    title.textAlignment = NSTextAlignmentCenter;
    [self.stageStack addArrangedSubview:title];

    UILabel *sub = [[UILabel alloc] init];
    sub.text = @"念出你在语音控制里保存的手势名称";
    sub.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    sub.textColor = [VCGlassKit secondarySlateText];
    sub.textAlignment = NSTextAlignmentCenter;
    [self.stageStack addArrangedSubview:sub];

    UIStackView *cardStack = nil;
    UIView *card = [self makeGlassCardWithStack:&cardStack];

    UILabel *status = [[UILabel alloc] init];
    status.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    status.textAlignment = NSTextAlignmentCenter;
    if (self.isRecording) {
        status.text = @"正在录音… 请清晰念出口令";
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
                                                            tintColor:[UIColor colorWithWhite:1.0 alpha:0.92]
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
                                                        tintColor:[UIColor colorWithWhite:1.0 alpha:0.90]
                                                  foregroundColor:[VCGlassKit primaryBlue]];
    [backBtn.heightAnchor constraintEqualToConstant:50].active = YES;
    [backBtn.widthAnchor constraintEqualToConstant:112].active = YES;
    [backBtn addTarget:self action:@selector(tapBackToStep1) forControlEvents:UIControlEventTouchUpInside];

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

- (void)tapNextToRecord {
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    self.currentStep = 1;
    [self rebuildStageAnimated:YES];
}

- (void)tapBackToStep1 {
    if (self.isRecording) return;
    [VCGlassKit hapticImpact:UIImpactFeedbackStyleLight];
    self.currentStep = 0;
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

- (void)tapFinish {
    [VCGlassKit hapticSuccess];
    VCRoutineStore *store = [VCRoutineStore sharedStore];
    store.hasCompletedOnboarding = YES;
    [store save];
    [self dismissViewControllerAnimated:YES completion:^{
        if (self.onCompleted) self.onCompleted();
    }];
}

- (void)skipTapped {
    [self tapFinish];
}

@end
