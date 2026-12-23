//
//  VCPiPHUDController.m
//  VoiceClicker
//

#import "VCPiPHUDController.h"
#import <AVKit/AVKit.h>
#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>

@interface VCSampleBufferPreviewView : UIView
@property (nonatomic, readonly) AVSampleBufferDisplayLayer *displayLayer;
@end

@implementation VCSampleBufferPreviewView

+ (Class)layerClass {
    return [AVSampleBufferDisplayLayer class];
}

- (AVSampleBufferDisplayLayer *)displayLayer {
    return (AVSampleBufferDisplayLayer *)self.layer;
}

@end

@interface VCPiPHUDController () <AVPictureInPictureControllerDelegate, AVPictureInPictureSampleBufferPlaybackDelegate>

@property (nonatomic, strong) UIView *containerView;
@property (nonatomic, strong) VCSampleBufferPreviewView *bufferView;
@property (nonatomic, strong) UILabel *inlineStatusBadge;
@property (nonatomic, strong) UILabel *inlineCycleLabel;
@property (nonatomic, strong) UILabel *inlinePhraseLabel;
@property (nonatomic, strong) UILabel *inlineSubLabel;
@property (nonatomic, strong) UIProgressView *inlineProgressView;

@property (nonatomic, strong, nullable) AVPictureInPictureController *pipController;
@property (nonatomic, assign, readwrite) BOOL isPiPActive;
@property (nonatomic, assign) BOOL isCurrentlyPlaying;
@property (nonatomic, assign) CFTimeInterval lastRenderTime;
@property (nonatomic, strong, nullable) VCEngineSnapshot *lastSnapshot;

@end

@implementation VCPiPHUDController

static const int kHUDWidth  = 440;
static const int kHUDHeight = 190;

- (instancetype)init {
    self = [super init];
    if (self) {
        _containerView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kHUDWidth, kHUDHeight)];
        _containerView.backgroundColor = [UIColor colorWithRed:0.93 green:0.97 blue:1.00 alpha:1.0];

        _bufferView = [[VCSampleBufferPreviewView alloc] initWithFrame:_containerView.bounds];
        _bufferView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _bufferView.backgroundColor = [UIColor colorWithRed:0.93 green:0.97 blue:1.00 alpha:1.0];
        _bufferView.displayLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;
        [self configureDisplayLayerTimebase];
        [_containerView addSubview:_bufferView];

        // Crisp native Retina HUD overlay inside the in-app preview box (PiP still uses bufferView)
        [self setupInlinePreviewOverlay];
        _isCurrentlyPlaying = NO;
    }
    return self;
}

- (void)configureDisplayLayerTimebase {
    CMTimebaseRef tb = NULL;
    if (CMTimebaseCreateWithSourceClock(kCFAllocatorDefault, CMClockGetHostTimeClock(), &tb) == noErr && tb) {
        CMTimebaseSetTime(tb, CMClockGetTime(CMClockGetHostTimeClock()));
        CMTimebaseSetRate(tb, 1.0);
        self.bufferView.displayLayer.controlTimebase = tb;
        CFRelease(tb);
    }
}

- (void)setupInlinePreviewOverlay {
    UIView *overlay = [[UIView alloc] init];
    overlay.backgroundColor = [UIColor colorWithRed:0.95 green:0.98 blue:1.00 alpha:0.96];
    overlay.translatesAutoresizingMaskIntoConstraints = NO;
    [self.containerView addSubview:overlay];

    self.inlineStatusBadge = [[UILabel alloc] init];
    self.inlineStatusBadge.font = [UIFont systemFontOfSize:12 weight:UIFontWeightBold];
    self.inlineStatusBadge.textAlignment = NSTextAlignmentCenter;
    self.inlineStatusBadge.layer.cornerRadius = 11.0;
    self.inlineStatusBadge.layer.masksToBounds = YES;
    self.inlineStatusBadge.translatesAutoresizingMaskIntoConstraints = NO;

    self.inlineCycleLabel = [[UILabel alloc] init];
    self.inlineCycleLabel.font = [UIFont monospacedDigitSystemFontOfSize:13 weight:UIFontWeightBold];
    self.inlineCycleLabel.textColor = [UIColor colorWithRed:0.06 green:0.11 blue:0.22 alpha:1.0];
    self.inlineCycleLabel.textAlignment = NSTextAlignmentRight;
    self.inlineCycleLabel.translatesAutoresizingMaskIntoConstraints = NO;

    self.inlinePhraseLabel = [[UILabel alloc] init];
    self.inlinePhraseLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightBold];
    self.inlinePhraseLabel.textColor = [UIColor colorWithRed:0.06 green:0.11 blue:0.22 alpha:1.0];
    self.inlinePhraseLabel.translatesAutoresizingMaskIntoConstraints = NO;

    self.inlineSubLabel = [[UILabel alloc] init];
    self.inlineSubLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    self.inlineSubLabel.textColor = [UIColor colorWithRed:0.32 green:0.41 blue:0.55 alpha:1.0];
    self.inlineSubLabel.translatesAutoresizingMaskIntoConstraints = NO;

    self.inlineProgressView = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleBar];
    self.inlineProgressView.layer.cornerRadius = 3.5;
    self.inlineProgressView.clipsToBounds = YES;
    self.inlineProgressView.trackTintColor = [UIColor colorWithRed:0.00 green:0.48 blue:1.00 alpha:0.14];
    self.inlineProgressView.progressTintColor = [UIColor colorWithRed:0.00 green:0.48 blue:1.00 alpha:1.0];
    self.inlineProgressView.translatesAutoresizingMaskIntoConstraints = NO;

    [overlay addSubview:self.inlineStatusBadge];
    [overlay addSubview:self.inlineCycleLabel];
    [overlay addSubview:self.inlinePhraseLabel];
    [overlay addSubview:self.inlineSubLabel];
    [overlay addSubview:self.inlineProgressView];

    [NSLayoutConstraint activateConstraints:@[
        [overlay.topAnchor constraintEqualToAnchor:self.containerView.topAnchor],
        [overlay.bottomAnchor constraintEqualToAnchor:self.containerView.bottomAnchor],
        [overlay.leadingAnchor constraintEqualToAnchor:self.containerView.leadingAnchor],
        [overlay.trailingAnchor constraintEqualToAnchor:self.containerView.trailingAnchor],

        [self.inlineStatusBadge.topAnchor constraintEqualToAnchor:overlay.topAnchor constant:12],
        [self.inlineStatusBadge.leadingAnchor constraintEqualToAnchor:overlay.leadingAnchor constant:14],
        [self.inlineStatusBadge.heightAnchor constraintEqualToConstant:22],
        [self.inlineStatusBadge.widthAnchor constraintGreaterThanOrEqualToConstant:84],

        [self.inlineCycleLabel.centerYAnchor constraintEqualToAnchor:self.inlineStatusBadge.centerYAnchor],
        [self.inlineCycleLabel.trailingAnchor constraintEqualToAnchor:overlay.trailingAnchor constant:-14],

        [self.inlinePhraseLabel.topAnchor constraintEqualToAnchor:self.inlineStatusBadge.bottomAnchor constant:10],
        [self.inlinePhraseLabel.leadingAnchor constraintEqualToAnchor:overlay.leadingAnchor constant:14],
        [self.inlinePhraseLabel.trailingAnchor constraintEqualToAnchor:overlay.trailingAnchor constant:-14],

        [self.inlineSubLabel.topAnchor constraintEqualToAnchor:self.inlinePhraseLabel.bottomAnchor constant:4],
        [self.inlineSubLabel.leadingAnchor constraintEqualToAnchor:overlay.leadingAnchor constant:14],
        [self.inlineSubLabel.trailingAnchor constraintEqualToAnchor:overlay.trailingAnchor constant:-14],

        [self.inlineProgressView.bottomAnchor constraintEqualToAnchor:overlay.bottomAnchor constant:-12],
        [self.inlineProgressView.leadingAnchor constraintEqualToAnchor:overlay.leadingAnchor constant:14],
        [self.inlineProgressView.trailingAnchor constraintEqualToAnchor:overlay.trailingAnchor constant:-14],
        [self.inlineProgressView.heightAnchor constraintEqualToConstant:7],
    ]];
}

- (void)updateInlineOverlayWithSnapshot:(VCEngineSnapshot *)snap {
    UIColor *accent = [UIColor colorWithRed:0.00 green:0.48 blue:1.00 alpha:1.0];
    NSString *statusText = @"  ● 待机中  ";
    if (snap.state == VCEngineStateRunning) {
        accent = [UIColor colorWithRed:0.04 green:0.66 blue:0.42 alpha:1.0];
        statusText = @"  ● 声控运行中  ";
    } else if (snap.state == VCEngineStateCountdown) {
        accent = [UIColor colorWithRed:0.00 green:0.48 blue:1.00 alpha:1.0];
        statusText = @"  ● 即将启动  ";
    } else if (snap.state == VCEngineStatePaused) {
        accent = [UIColor colorWithRed:0.92 green:0.46 blue:0.05 alpha:1.0];
        statusText = @"  ⏸ 已暂停  ";
    }

    self.inlineStatusBadge.text = statusText;
    self.inlineStatusBadge.textColor = accent;
    self.inlineStatusBadge.backgroundColor = [accent colorWithAlphaComponent:0.13];

    self.inlineCycleLabel.text = snap.maxCycles > 0
        ? [NSString stringWithFormat:@"%ld / %ld 轮", (long)snap.completedCycles, (long)snap.maxCycles]
        : [NSString stringWithFormat:@"第 %ld 轮", (long)snap.completedCycles];

    self.inlinePhraseLabel.text = [NSString stringWithFormat:@"录音 「%@」", snap.currentPhrase ?: @"主手势口令"];

    if (snap.state == VCEngineStateCountdown) {
        self.inlineSubLabel.text = [NSString stringWithFormat:@"请切回游戏 · %.1f 秒后自动播报", snap.countdownRemaining];
    } else if (snap.state == VCEngineStateRunning) {
        self.inlineSubLabel.text = [NSString stringWithFormat:@"下次触发 %.1f 秒 · 画中画可直接暂停", snap.countdownRemaining];
    } else if (snap.state == VCEngineStatePaused) {
        self.inlineSubLabel.text = @"已暂停 · 点继续或画中画播放键恢复";
    } else {
        self.inlineSubLabel.text = @"画中画悬浮窗预览 · 点开始后自动开启语音控制";
    }

    float progress = 0.0f;
    if (snap.state == VCEngineStateRunning || snap.state == VCEngineStateCountdown) {
        progress = 1.0f - (float)(snap.countdownRemaining / MAX(0.1, snap.countdownTotal));
        progress = MAX(0.04f, MIN(1.0f, progress));
    }
    self.inlineProgressView.progressTintColor = accent;
    self.inlineProgressView.progress = progress;
}

- (UIView *)previewContainerView {
    return self.containerView;
}

- (void)prepareIfNeeded {
    if (self.pipController) return;
    if (![AVPictureInPictureController isPictureInPictureSupported]) return;

    [self renderSnapshot:[VCVoiceEngine sharedEngine].latestSnapshot force:YES];

    AVPictureInPictureControllerContentSource *source =
        [[AVPictureInPictureControllerContentSource alloc]
            initWithSampleBufferDisplayLayer:self.bufferView.displayLayer
                            playbackDelegate:self];

    self.pipController = [[AVPictureInPictureController alloc] initWithContentSource:source];
    self.pipController.delegate = self;
    self.pipController.canStartPictureInPictureAutomaticallyFromInline = YES;
    self.pipController.requiresLinearPlayback = YES;
}

- (BOOL)togglePictureInPicture {
    [self prepareIfNeeded];
    if (!self.pipController) return NO;
    if (self.pipController.isPictureInPictureActive) {
        [self.pipController stopPictureInPicture];
        return YES;
    }
    if (self.pipController.isPictureInPicturePossible) {
        [self renderSnapshot:self.lastSnapshot ?: [VCVoiceEngine sharedEngine].latestSnapshot force:YES];
        [self.pipController startPictureInPicture];
        return YES;
    }
    return NO;
}

- (void)startPictureInPictureIfPossible {
    [self prepareIfNeeded];
    if (self.pipController && !self.pipController.isPictureInPictureActive && self.pipController.isPictureInPicturePossible) {
        [self renderSnapshot:self.lastSnapshot ?: [VCVoiceEngine sharedEngine].latestSnapshot force:YES];
        [self.pipController startPictureInPicture];
    }
}

- (void)stopPictureInPicture {
    if (self.pipController.isPictureInPictureActive) {
        [self.pipController stopPictureInPicture];
    }
}

- (void)renderSnapshot:(VCEngineSnapshot *)snapshot {
    [self renderSnapshot:snapshot force:NO];
}

- (void)renderSnapshot:(VCEngineSnapshot *)snapshot force:(BOOL)force {
    if (!snapshot) return;
    [self updateInlineOverlayWithSnapshot:snapshot];

    CFTimeInterval now = CACurrentMediaTime();
    BOOL stateChanged = (self.lastSnapshot == nil || self.lastSnapshot.state != snapshot.state ||
                         self.lastSnapshot.completedCycles != snapshot.completedCycles);
    if (!force && !stateChanged && (now - self.lastRenderTime) < 0.24) {
        return;
    }
    self.lastRenderTime = now;
    self.lastSnapshot = snapshot;

    BOOL nowPlaying = (snapshot.state == VCEngineStateRunning || snapshot.state == VCEngineStateCountdown);
    if (nowPlaying != self.isCurrentlyPlaying) {
        self.isCurrentlyPlaying = nowPlaying;
        [self.pipController invalidatePlaybackState];
    }

    CMSampleBufferRef sample = [self createSampleBufferForSnapshot:snapshot];
    if (!sample) return;

    AVSampleBufferDisplayLayer *layer = self.bufferView.displayLayer;
    if (layer.status == AVQueuedSampleBufferRenderingStatusFailed) {
        [layer flush];
    }
    if (layer.isReadyForMoreMediaData) {
        [layer enqueueSampleBuffer:sample];
    }
    CFRelease(sample);
}

#pragma mark - HUD Frame Drawing (CoreGraphics -> CVPixelBuffer -> CMSampleBuffer)

- (nullable CMSampleBufferRef)createSampleBufferForSnapshot:(VCEngineSnapshot *)snap {
    NSDictionary *attrs = @{
        (NSString *)kCVPixelBufferCGImageCompatibilityKey: @YES,
        (NSString *)kCVPixelBufferCGBitmapContextCompatibilityKey: @YES,
        (NSString *)kCVPixelBufferIOSurfacePropertiesKey: @{},
    };

    CVPixelBufferRef pixelBuffer = NULL;
    CVReturn status = CVPixelBufferCreate(kCFAllocatorDefault,
                                          kHUDWidth,
                                          kHUDHeight,
                                          kCVPixelFormatType_32BGRA,
                                          (__bridge CFDictionaryRef)attrs,
                                          &pixelBuffer);
    if (status != kCVReturnSuccess || !pixelBuffer) return NULL;

    CVPixelBufferLockBaseAddress(pixelBuffer, 0);
    void *baseAddr = CVPixelBufferGetBaseAddress(pixelBuffer);
    size_t bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer);
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGBitmapInfo bitmapInfo = kCGBitmapByteOrder32Little | kCGImageAlphaPremultipliedFirst;

    CGContextRef ctx = CGBitmapContextCreate(baseAddr, kHUDWidth, kHUDHeight, 8, bytesPerRow, cs, bitmapInfo);
    if (ctx) {
        // Flip to UIKit top-left coordinates so NSString drawInRect renders right-side up
        CGContextTranslateCTM(ctx, 0, kHUDHeight);
        CGContextScaleCTM(ctx, 1.0, -1.0);

        UIGraphicsPushContext(ctx);
        [self drawHUDInRect:CGRectMake(0, 0, kHUDWidth, kHUDHeight) snapshot:snap];
        UIGraphicsPopContext();

        CGContextRelease(ctx);
    }
    CGColorSpaceRelease(cs);
    CVPixelBufferUnlockBaseAddress(pixelBuffer, 0);

    CMVideoFormatDescriptionRef fmtDesc = NULL;
    OSStatus fmtStatus = CMVideoFormatDescriptionCreateForImageBuffer(kCFAllocatorDefault, pixelBuffer, &fmtDesc);
    if (fmtStatus != noErr || !fmtDesc) {
        CVPixelBufferRelease(pixelBuffer);
        return NULL;
    }

    CMSampleTimingInfo timing = {
        .duration = CMTimeMake(1, 4),
        .presentationTimeStamp = CMClockGetTime(CMClockGetHostTimeClock()),
        .decodeTimeStamp = kCMTimeInvalid,
    };

    CMSampleBufferRef sampleBuffer = NULL;
    OSStatus sbStatus = CMSampleBufferCreateReadyWithImageBuffer(kCFAllocatorDefault,
                                                                 pixelBuffer,
                                                                 fmtDesc,
                                                                 &timing,
                                                                 &sampleBuffer);
    CFRelease(fmtDesc);
    CVPixelBufferRelease(pixelBuffer);

    if (sbStatus != noErr || !sampleBuffer) return NULL;

    CFArrayRef attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, true);
    if (attachments && CFArrayGetCount(attachments) > 0) {
        CFMutableDictionaryRef dict = (CFMutableDictionaryRef)CFArrayGetValueAtIndex(attachments, 0);
        CFDictionarySetValue(dict, kCMSampleAttachmentKey_DisplayImmediately, kCFBooleanTrue);
    }
    return sampleBuffer;
}

- (void)drawHUDInRect:(CGRect)rect snapshot:(VCEngineSnapshot *)snap {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();

    // Crisp porcelain-white to soft sky-blue Liquid Glass HUD background
    NSArray *bgColors = @[
        (id)[UIColor colorWithRed:0.97 green:0.99 blue:1.00 alpha:1.0].CGColor,
        (id)[UIColor colorWithRed:0.87 green:0.94 blue:1.00 alpha:1.0].CGColor,
    ];
    CGGradientRef grad = CGGradientCreateWithColors(cs, (__bridge CFArrayRef)bgColors, NULL);
    CGContextDrawLinearGradient(ctx, grad, CGPointZero, CGPointMake(rect.size.width, rect.size.height), 0);
    CGGradientRelease(grad);
    CGColorSpaceRelease(cs);

    // Subtle blue specular border
    UIBezierPath *border = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(rect, 6, 6) cornerRadius:22];
    [[UIColor colorWithRed:0.00 green:0.48 blue:1.00 alpha:0.24] setStroke];
    border.lineWidth = 1.8;
    [border stroke];

    UIColor *navyText = [UIColor colorWithRed:0.06 green:0.11 blue:0.22 alpha:1.0];
    UIColor *slateText = [UIColor colorWithRed:0.30 green:0.41 blue:0.56 alpha:1.0];

    // Status pill color & title
    UIColor *accent = [UIColor colorWithRed:0.00 green:0.48 blue:1.00 alpha:1.0];
    NSString *statusTitle = @"待机中";
    if (snap.state == VCEngineStateRunning) {
        accent = [UIColor colorWithRed:0.04 green:0.66 blue:0.42 alpha:1.0];
        statusTitle = @"● 声控运行中";
    } else if (snap.state == VCEngineStateCountdown) {
        accent = [UIColor colorWithRed:0.00 green:0.48 blue:1.00 alpha:1.0];
        statusTitle = @"● 即将启动";
    } else if (snap.state == VCEngineStatePaused) {
        accent = [UIColor colorWithRed:0.92 green:0.46 blue:0.05 alpha:1.0];
        statusTitle = @"⏸ 已暂停";
    }

    // Status pill badge top-left
    CGRect pillRect = CGRectMake(20, 18, 156, 32);
    UIBezierPath *pill = [UIBezierPath bezierPathWithRoundedRect:pillRect cornerRadius:16];
    [[accent colorWithAlphaComponent:0.14] setFill];
    [pill fill];
    [statusTitle drawInRect:CGRectMake(32, 24, 140, 24)
             withAttributes:@{
                 NSFontAttributeName: [UIFont boldSystemFontOfSize:15],
                 NSForegroundColorAttributeName: accent,
             }];

    // Cycles badge top-right
    NSString *cycleText = snap.maxCycles > 0
        ? [NSString stringWithFormat:@"%ld / %ld 轮", (long)snap.completedCycles, (long)snap.maxCycles]
        : [NSString stringWithFormat:@"第 %ld 轮", (long)snap.completedCycles];
    NSMutableParagraphStyle *rightAlign = [[NSMutableParagraphStyle alloc] init];
    rightAlign.alignment = NSTextAlignmentRight;
    [cycleText drawInRect:CGRectMake(190, 23, rect.size.width - 212, 26)
           withAttributes:@{
               NSFontAttributeName: [UIFont monospacedDigitSystemFontOfSize:17 weight:UIFontWeightBold],
               NSForegroundColorAttributeName: navyText,
               NSParagraphStyleAttributeName: rightAlign,
           }];

    // Main Phrase
    NSString *phraseLine = [NSString stringWithFormat:@"录音 「%@」", snap.currentPhrase ?: @"--"];
    [phraseLine drawInRect:CGRectMake(22, 66, rect.size.width - 44, 42)
            withAttributes:@{
                NSFontAttributeName: [UIFont boldSystemFontOfSize:28],
                NSForegroundColorAttributeName: navyText,
            }];

    // Countdown subtitle
    NSString *subText = nil;
    if (snap.state == VCEngineStateCountdown) {
        subText = [NSString stringWithFormat:@"切回游戏 · %.1f 秒后开始", snap.countdownRemaining];
    } else if (snap.state == VCEngineStateRunning) {
        subText = [NSString stringWithFormat:@"下次触发 %.1f 秒 · 点悬浮窗 ▶/⏸ 可控", snap.countdownRemaining];
    } else if (snap.state == VCEngineStatePaused) {
        subText = @"点下方播放键恢复声控循环";
    } else {
        subText = @"点「开始挂机」自动开启语音控制";
    }
    [subText drawInRect:CGRectMake(22, 114, rect.size.width - 44, 24)
         withAttributes:@{
             NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightMedium],
             NSForegroundColorAttributeName: slateText,
         }];

    // Progress bar at bottom
    CGRect trackRect = CGRectMake(22, 152, rect.size.width - 44, 12);
    UIBezierPath *track = [UIBezierPath bezierPathWithRoundedRect:trackRect cornerRadius:6];
    [[UIColor colorWithRed:0.00 green:0.48 blue:1.00 alpha:0.14] setFill];
    [track fill];

    CGFloat progress = 0.0;
    if (snap.state == VCEngineStateRunning || snap.state == VCEngineStateCountdown) {
        progress = 1.0 - (CGFloat)(snap.countdownRemaining / MAX(0.1, snap.countdownTotal));
        progress = MAX(0.04, MIN(1.0, progress));
    }
    if (progress > 0.0) {
        CGRect fillRect = CGRectMake(trackRect.origin.x, trackRect.origin.y, trackRect.size.width * progress, trackRect.size.height);
        UIBezierPath *fill = [UIBezierPath bezierPathWithRoundedRect:fillRect cornerRadius:6];
        [accent setFill];
        [fill fill];
    }
}

#pragma mark - AVPictureInPictureControllerDelegate

- (void)pictureInPictureControllerDidStartPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    self.isPiPActive = YES;
    if (self.onPiPStateChanged) self.onPiPStateChanged(YES);
}

- (void)pictureInPictureControllerDidStopPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    self.isPiPActive = NO;
    if (self.onPiPStateChanged) self.onPiPStateChanged(NO);
}

#pragma mark - AVPictureInPictureSampleBufferPlaybackDelegate

- (void)pictureInPictureController:(AVPictureInPictureController *)pictureInPictureController setPlaying:(BOOL)playing {
    self.isCurrentlyPlaying = playing;
    if (self.onUserToggledPlayPauseFromPiP) {
        self.onUserToggledPlayPauseFromPiP(playing);
    }
    [pictureInPictureController invalidatePlaybackState];
}

- (CMTimeRange)pictureInPictureControllerTimeRangeForPlayback:(AVPictureInPictureController *)pictureInPictureController {
    return CMTimeRangeMake(kCMTimeZero, kCMTimePositiveInfinity);
}

- (BOOL)pictureInPictureControllerIsPlaybackPaused:(AVPictureInPictureController *)pictureInPictureController {
    return !self.isCurrentlyPlaying;
}

- (void)pictureInPictureController:(AVPictureInPictureController *)pictureInPictureController didTransitionToRenderSize:(CMVideoDimensions)newRenderSize {
    [self renderSnapshot:self.lastSnapshot ?: [VCVoiceEngine sharedEngine].latestSnapshot force:YES];
}

- (void)pictureInPictureController:(AVPictureInPictureController *)pictureInPictureController skipByInterval:(CMTime)skipInterval completionHandler:(void (^)(void))completionHandler {
    if (completionHandler) completionHandler();
}

@end
