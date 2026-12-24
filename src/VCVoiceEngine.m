//
//  VCVoiceEngine.m
//  VoiceClicker v1.1.0
//

#import "VCVoiceEngine.h"
#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <QuartzCore/QuartzCore.h>
#import <stdlib.h>

@implementation VCEngineSnapshot
@end

@interface VCVoiceEngine () <AVAudioRecorderDelegate>

@property (nonatomic, assign, readwrite) VCEngineState state;
@property (nonatomic, assign, readwrite) BOOL isRecordingVoiceClip;
@property (nonatomic, strong, readwrite) VCEngineSnapshot *latestSnapshot;

@property (nonatomic, strong, nullable) AVAudioPlayer *keepAlivePlayer;
@property (nonatomic, strong, nullable) AVAudioPlayer *clipPlayer;
@property (nonatomic, strong, nullable) AVAudioRecorder *clipRecorder;

@property (nonatomic, strong, nullable) VCVoiceStep *recordingTargetStep;
@property (nonatomic, strong, nullable) VCRoutinePreset *recordingTargetStopPreset;
@property (nonatomic, copy, nullable) NSString *pendingRecordingFileName;

@property (nonatomic, strong, nullable) VCRoutinePreset *runningPreset;
@property (nonatomic, strong) NSArray<VCVoiceStep *> *activeSteps;
@property (nonatomic, assign) NSInteger stepCursor;
@property (nonatomic, assign) NSInteger completedCycles;
@property (nonatomic, assign) CFTimeInterval runStartTime;
@property (nonatomic, assign) CFTimeInterval nextFireMediaTime;
@property (nonatomic, assign) BOOL pausedFromCountdown;
@property (nonatomic, assign) NSTimeInterval accumulatedElapsed;
@property (nonatomic, assign) NSTimeInterval remainingWait;
@property (nonatomic, assign) NSTimeInterval totalCurrentWait;

@property (nonatomic, strong, nullable) dispatch_source_t tickTimer;

@end

@implementation VCVoiceEngine

+ (instancetype)sharedEngine {
    static VCVoiceEngine *engine = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        engine = [[VCVoiceEngine alloc] init];
    });
    return engine;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _state = VCEngineStateIdle;
        VCRoutinePreset *active = [VCRoutineStore sharedStore].activePreset;
        _latestSnapshot = [[VCEngineSnapshot alloc] init];
        _latestSnapshot.presetName = (active.name.length > 0) ? active.name : @"默认方案";
        _latestSnapshot.currentPhrase = active.steps.firstObject.label ?: @"主手势";
        [self configurePlaybackAudioSession];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleAudioInterruption:)
                                                     name:AVAudioSessionInterruptionNotification
                                                   object:nil];
    }
    return self;
}

- (void)handleAudioInterruption:(NSNotification *)note {
    NSUInteger type = [note.userInfo[AVAudioSessionInterruptionTypeKey] unsignedIntegerValue];
    if (type == AVAudioSessionInterruptionTypeEnded) {
        if (self.state == VCEngineStateRunning || self.state == VCEngineStateCountdown) {
            [self startKeepAliveAudio];
        }
    }
}

#pragma mark - Audio Session & Silent Background Keep-Alive

- (void)configurePlaybackAudioSession {
    AVAudioSession *session = [AVAudioSession sharedInstance];
    NSError *err = nil;
    [session setCategory:AVAudioSessionCategoryPlayback
             withOptions:AVAudioSessionCategoryOptionMixWithOthers
                   error:&err];
    [session setActive:YES error:&err];
}

// 1-second silent 8kHz mono 16-bit PCM WAV buffer in memory to keep background execution alive
- (NSData *)silentWAVData {
    uint32_t sampleRate = 8000;
    uint16_t channels = 1;
    uint16_t bitsPerSample = 16;
    uint32_t numSamples = sampleRate;
    uint32_t dataSize = numSamples * channels * (bitsPerSample / 8);
    uint32_t chunkSize = 36 + dataSize;
    uint32_t byteRate = sampleRate * channels * (bitsPerSample / 8);
    uint16_t blockAlign = channels * (bitsPerSample / 8);
    uint16_t audioFormat = 1;
    uint32_t subchunk1Size = 16;

    NSMutableData *wav = [NSMutableData dataWithCapacity:44 + dataSize];
    [wav appendBytes:"RIFF" length:4];
    [wav appendBytes:&chunkSize length:4];
    [wav appendBytes:"WAVE" length:4];
    [wav appendBytes:"fmt " length:4];
    [wav appendBytes:&subchunk1Size length:4];
    [wav appendBytes:&audioFormat length:2];
    [wav appendBytes:&channels length:2];
    [wav appendBytes:&sampleRate length:4];
    [wav appendBytes:&byteRate length:4];
    [wav appendBytes:&blockAlign length:2];
    [wav appendBytes:&bitsPerSample length:2];
    [wav appendBytes:"data" length:4];
    [wav appendBytes:&dataSize length:4];
    [wav increaseLengthBy:dataSize];
    return wav;
}

- (void)startKeepAliveAudio {
    [self configurePlaybackAudioSession];
    if (!self.keepAlivePlayer) {
        NSError *err = nil;
        self.keepAlivePlayer = [[AVAudioPlayer alloc] initWithData:[self silentWAVData] error:&err];
        self.keepAlivePlayer.numberOfLoops = -1;
        self.keepAlivePlayer.volume = 0.01f;
        [self.keepAlivePlayer prepareToPlay];
    }
    if (!self.keepAlivePlayer.isPlaying) {
        [self.keepAlivePlayer play];
    }
}

- (void)stopKeepAliveAudio {
    if (self.keepAlivePlayer.isPlaying) {
        [self.keepAlivePlayer stop];
    }
}

#pragma mark - Apple Shortcuts Linkage (Auto Voice Control On/Off)

- (void)openShortcutURLWhenActive:(NSURL *)url attemptsLeft:(NSInteger)attempts {
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([UIApplication sharedApplication].applicationState == UIApplicationStateActive || attempts <= 0) {
            [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
            return;
        }
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.18 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self openShortcutURLWhenActive:url attemptsLeft:(attempts - 1)];
        });
    });
}

- (void)runAppleShortcutNamed:(NSString *)shortcutName {
    NSString *trimmed = [shortcutName stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) return;

    NSURLComponents *comps = [[NSURLComponents alloc] init];
    comps.scheme = @"shortcuts";
    comps.host = @"run-shortcut";
    comps.queryItems = @[
        [NSURLQueryItem queryItemWithName:@"name" value:trimmed]
    ];
    NSURL *url = comps.URL;
    if (!url) return;

    [self openShortcutURLWhenActive:url attemptsLeft:5];
}

#pragma mark - Recorded Clip Playback

- (BOOL)playClipAtURL:(nullable NSURL *)url volume:(float)volume {
    if (!url || ![[NSFileManager defaultManager] fileExistsAtPath:url.path]) {
        return NO;
    }
    [self configurePlaybackAudioSession];
    NSError *err = nil;
    self.clipPlayer = [[AVAudioPlayer alloc] initWithContentsOfURL:url error:&err];
    if (!self.clipPlayer || err) {
        return NO;
    }
    self.clipPlayer.volume = MAX(0.15f, MIN(1.0f, volume));
    [self.clipPlayer prepareToPlay];
    return [self.clipPlayer play];
}

- (BOOL)testStep:(VCVoiceStep *)step withPreset:(VCRoutinePreset *)preset {
    return [self playClipAtURL:[step recordingFileURL] volume:(preset ? preset.playbackVolume : 0.85f)];
}

- (BOOL)testStopClipForPreset:(VCRoutinePreset *)preset {
    return [self playClipAtURL:[preset stopVoiceClipURL] volume:(preset ? preset.playbackVolume : 0.85f)];
}

#pragma mark - Scheduler Control

static inline NSTimeInterval VCJitteredDelay(NSTimeInterval base, double jitterPct) {
    if (base < 1.0) base = 1.0;
    if (jitterPct <= 0.001) return base;
    double unit = (double)arc4random_uniform(1000001) / 1000000.0;
    double factor = 1.0 + (unit * 2.0 - 1.0) * MIN(0.45, MAX(0.0, jitterPct));
    return MAX(1.0, base * factor);
}

- (BOOL)startWithPreset:(VCRoutinePreset *)preset errorReason:(NSString **)errorReason {
    // Stop any previous run without triggering auto-off since we are starting fresh
    [self stopWithNote:nil triggerVoiceControlOff:NO];

    NSMutableArray<VCVoiceStep *> *playable = [NSMutableArray array];
    for (VCVoiceStep *s in preset.steps) {
        if (s.isEnabled && [s hasValidRecording]) {
            [playable addObject:s];
        }
    }
    if (playable.count == 0) {
        if (errorReason) {
            *errorReason = @"请先在「口令录音」页面为至少一个启用步骤录制真人声音";
        }
        return NO;
    }

    self.runningPreset = preset;
    self.activeSteps = playable;
    self.stepCursor = 0;
    self.completedCycles = 0;
    self.accumulatedElapsed = 0.0;
    self.pausedFromCountdown = NO;
    self.runStartTime = CACurrentMediaTime();

    [self startKeepAliveAudio];

    // If auto-enable Voice Control is enabled, ensure at least 3s countdown so Shortcut completes smoothly
    NSInteger delaySec = preset.startDelaySeconds;
    if (preset.autoEnableVoiceControlOnStart && delaySec < 3) {
        delaySec = 3;
    }

    if (delaySec > 0) {
        self.state = VCEngineStateCountdown;
        self.remainingWait = (NSTimeInterval)delaySec;
        self.totalCurrentWait = self.remainingWait;
        self.nextFireMediaTime = CACurrentMediaTime() + self.remainingWait;
        [self publishSnapshotWithNote:preset.autoEnableVoiceControlOnStart
            ? @"正在自动开启语音控制，请切回游戏"
            : @"请切回游戏，即将开始播报录音"];
    } else {
        self.state = VCEngineStateRunning;
        [self triggerCurrentStepAndScheduleNext];
    }

    [self startTickTimer];

    // Automatically invoke "开启语音控制" Shortcut right after keep-alive & Dynamic Island request
    if (preset.autoEnableVoiceControlOnStart && preset.enableShortcutName.length > 0) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.30 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            if (self.state == VCEngineStateCountdown || self.state == VCEngineStateRunning) {
                [self runAppleShortcutNamed:preset.enableShortcutName];
            }
        });
    }

    return YES;
}

- (void)pause {
    if (self.state != VCEngineStateRunning && self.state != VCEngineStateCountdown) return;
    CFTimeInterval now = CACurrentMediaTime();
    self.pausedFromCountdown = (self.state == VCEngineStateCountdown);
    self.accumulatedElapsed += MAX(0.0, now - self.runStartTime);
    self.remainingWait = MAX(0.0, self.nextFireMediaTime - now);
    self.state = VCEngineStatePaused;
    [self stopTickTimer];
    [self publishSnapshotWithNote:@"已暂停（点 ▶ 继续）"];
}

- (void)resume {
    if (self.state != VCEngineStatePaused || !self.runningPreset) return;
    CFTimeInterval now = CACurrentMediaTime();
    self.runStartTime = now;
    self.nextFireMediaTime = now + MAX(0.1, self.remainingWait);
    self.state = self.pausedFromCountdown ? VCEngineStateCountdown : VCEngineStateRunning;
    self.pausedFromCountdown = NO;
    [self startKeepAliveAudio];
    [self startTickTimer];
    [self publishSnapshotWithNote:(self.state == VCEngineStateCountdown ? @"倒计时继续" : @"运行中")];
}

- (void)stop {
    [self stopWithNote:@"已停止挂机" triggerVoiceControlOff:YES];
}

- (void)stopWithNote:(nullable NSString *)note triggerVoiceControlOff:(BOOL)triggerOff {
    VCRoutinePreset *finishedPreset = self.runningPreset ?: [VCRoutineStore sharedStore].activePreset;

    [self stopTickTimer];
    if (self.clipPlayer.isPlaying) {
        [self.clipPlayer stop];
    }

    self.state = VCEngineStateIdle;
    self.pausedFromCountdown = NO;
    self.remainingWait = 0.0;
    self.totalCurrentWait = 0.0;
    self.nextFireMediaTime = 0.0;

    [self stopKeepAliveAudio];

    BOOL shouldTurnOffVC = (triggerOff && finishedPreset && finishedPreset.autoDisableVoiceControlOnStop && finishedPreset.disableShortcutName.length > 0);
    [self publishSnapshotWithNote:note ?: (shouldTurnOffVC ? @"已停止" : @"待机中")];

    if (shouldTurnOffVC) {
        [self runAppleShortcutNamed:finishedPreset.disableShortcutName];
    }
}

- (void)startTickTimer {
    [self stopTickTimer];
    self.tickTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_timer(self.tickTimer,
                              dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)),
                              (uint64_t)(0.1 * NSEC_PER_SEC),
                              (uint64_t)(0.02 * NSEC_PER_SEC));
    __weak typeof(self) weakSelf = self;
    dispatch_source_set_event_handler(self.tickTimer, ^{
        [weakSelf handleTick];
    });
    dispatch_resume(self.tickTimer);
}

- (void)stopTickTimer {
    if (self.tickTimer) {
        dispatch_source_cancel(self.tickTimer);
        self.tickTimer = nil;
    }
}

- (NSTimeInterval)currentElapsedSeconds {
    if (self.state == VCEngineStateRunning || self.state == VCEngineStateCountdown) {
        return self.accumulatedElapsed + (CACurrentMediaTime() - self.runStartTime);
    }
    return self.accumulatedElapsed;
}

- (void)handleTick {
    if (self.state != VCEngineStateRunning && self.state != VCEngineStateCountdown) return;

    if (self.runningPreset.maxMinutes > 0) {
        NSTimeInterval limitSec = (NSTimeInterval)self.runningPreset.maxMinutes * 60.0;
        if ([self currentElapsedSeconds] >= limitSec) {
            NSString *msg = [NSString stringWithFormat:@"已达 %ld 分钟定时，已停止并关闭语音控制", (long)self.runningPreset.maxMinutes];
            [self stopWithNote:msg triggerVoiceControlOff:YES];
            return;
        }
    }

    CFTimeInterval now = CACurrentMediaTime();
    self.remainingWait = MAX(0.0, self.nextFireMediaTime - now);
    if (self.remainingWait <= 0.02) {
        if (self.state == VCEngineStateCountdown) {
            self.state = VCEngineStateRunning;
            self.stepCursor = 0;
            [self triggerCurrentStepAndScheduleNext];
        } else {
            if (self.runningPreset.maxCycles > 0 && self.completedCycles >= self.runningPreset.maxCycles) {
                NSString *msg = [NSString stringWithFormat:@"已完成 %ld 轮，已停止并关闭语音控制", (long)self.runningPreset.maxCycles];
                [self stopWithNote:msg triggerVoiceControlOff:YES];
                return;
            }
            self.stepCursor += 1;
            if (self.stepCursor >= (NSInteger)self.activeSteps.count) {
                self.stepCursor = 0;
            }
            [self triggerCurrentStepAndScheduleNext];
        }
    } else {
        [self publishSnapshotWithNote:nil];
    }
}

- (void)triggerCurrentStepAndScheduleNext {
    if (self.activeSteps.count == 0) {
        [self stopWithNote:@"无可用录音步骤" triggerVoiceControlOff:YES];
        return;
    }
    NSInteger idx = self.stepCursor % (NSInteger)self.activeSteps.count;
    VCVoiceStep *step = self.activeSteps[idx];
    [self playClipAtURL:[step recordingFileURL] volume:self.runningPreset.playbackVolume];

    if (idx == (NSInteger)self.activeSteps.count - 1) {
        self.completedCycles += 1;
    }

    NSTimeInterval wait = VCJitteredDelay(step.waitAfterSeconds, self.runningPreset.timeJitterPercent);
    self.remainingWait = wait;
    self.totalCurrentWait = wait;
    self.nextFireMediaTime = CACurrentMediaTime() + wait;
    [self publishSnapshotWithNote:[NSString stringWithFormat:@"已播报录音「%@」", step.label]];
}

- (void)publishSnapshotWithNote:(nullable NSString *)note {
    VCEngineSnapshot *snap = [[VCEngineSnapshot alloc] init];
    snap.state = self.state;
    snap.presetName = self.runningPreset.name ?: [VCRoutineStore sharedStore].activePreset.name;
    snap.totalSteps = (NSInteger)self.activeSteps.count;
    snap.currentStepIndex = (self.activeSteps.count > 0) ? ((self.stepCursor % (NSInteger)self.activeSteps.count) + 1) : 0;
    if (self.activeSteps.count > 0) {
        snap.currentPhrase = self.activeSteps[self.stepCursor % (NSInteger)self.activeSteps.count].label;
    } else {
        snap.currentPhrase = [VCRoutineStore sharedStore].activePreset.steps.firstObject.label ?: @"未录音";
    }
    snap.completedCycles = self.completedCycles;
    snap.maxCycles = self.runningPreset.maxCycles;
    snap.countdownRemaining = MAX(0.0, self.remainingWait);
    snap.countdownTotal = MAX(0.1, self.totalCurrentWait);
    snap.elapsedSeconds = [self currentElapsedSeconds];
    snap.statusNote = note ?: self.latestSnapshot.statusNote;

    self.latestSnapshot = snap;
    if (self.onSnapshotUpdated) {
        self.onSnapshotUpdated(snap);
    }
}

#pragma mark - Custom Voice Recording

- (void)beginRecordingToFileName:(NSString *)fileName completion:(void (^)(BOOL, NSString * _Nullable))completion {
    if (self.state == VCEngineStateRunning || self.state == VCEngineStateCountdown) {
        [self stopWithNote:nil triggerVoiceControlOff:NO];
    }

    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session requestRecordPermission:^(BOOL granted) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!granted) {
                if (completion) completion(NO, @"请在系统设置中允许麦克风权限后再录制口令");
                return;
            }

            NSError *err = nil;
            [session setCategory:AVAudioSessionCategoryPlayAndRecord
                     withOptions:AVAudioSessionCategoryOptionDefaultToSpeaker
                           error:&err];
            [session setActive:YES error:&err];

            NSURL *fileURL = [[VCRoutineStore recordingsDirectoryURL] URLByAppendingPathComponent:fileName];
            NSDictionary *settings = @{
                AVFormatIDKey: @(kAudioFormatMPEG4AAC),
                AVSampleRateKey: @(44100.0),
                AVNumberOfChannelsKey: @(1),
                AVEncoderAudioQualityKey: @(AVAudioQualityHigh),
            };

            self.clipRecorder = [[AVAudioRecorder alloc] initWithURL:fileURL settings:settings error:&err];
            if (!self.clipRecorder || err) {
                [self configurePlaybackAudioSession];
                if (completion) completion(NO, err.localizedDescription ?: @"无法启动录音");
                return;
            }

            self.pendingRecordingFileName = fileName;
            self.isRecordingVoiceClip = YES;
            [self.clipRecorder prepareToRecord];
            [self.clipRecorder record];

            if (completion) completion(YES, nil);
        });
    }];
}

- (void)startRecordingClipForStep:(VCVoiceStep *)step completion:(void (^)(BOOL, NSString * _Nullable))completion {
    self.recordingTargetStep = step;
    self.recordingTargetStopPreset = nil;
    NSString *fileName = [NSString stringWithFormat:@"clip_%@.m4a", step.stepId ?: [[NSUUID UUID] UUIDString]];
    [self beginRecordingToFileName:fileName completion:completion];
}

- (void)startRecordingStopClipForPreset:(VCRoutinePreset *)preset completion:(void (^)(BOOL, NSString * _Nullable))completion {
    self.recordingTargetStep = nil;
    self.recordingTargetStopPreset = preset;
    NSString *fileName = [NSString stringWithFormat:@"stop_vc_%@.m4a", preset.presetId ?: [[NSUUID UUID] UUIDString]];
    [self beginRecordingToFileName:fileName completion:completion];
}

- (void)stopRecordingClipWithCompletion:(void (^)(BOOL, NSTimeInterval, NSString * _Nullable))completion {
    if (!self.isRecordingVoiceClip || !self.clipRecorder) {
        if (completion) completion(NO, 0.0, @"当前未在录音");
        return;
    }

    NSTimeInterval dur = self.clipRecorder.currentTime;
    [self.clipRecorder stop];
    self.clipRecorder = nil;
    self.isRecordingVoiceClip = NO;
    [self configurePlaybackAudioSession];

    if (dur < 0.25) {
        if (completion) completion(NO, dur, @"录音时间太短，请清晰念出口令（约 1 秒）");
        return;
    }

    if (self.recordingTargetStep && self.pendingRecordingFileName.length > 0) {
        self.recordingTargetStep.recordingFileName = self.pendingRecordingFileName;
        self.recordingTargetStep.recordingDuration = dur;
        [[VCRoutineStore sharedStore] save];
        self.recordingTargetStep = nil;
        if (completion) completion(YES, dur, nil);
    } else if (self.recordingTargetStopPreset && self.pendingRecordingFileName.length > 0) {
        self.recordingTargetStopPreset.stopVoiceClipFileName = self.pendingRecordingFileName;
        self.recordingTargetStopPreset.stopVoiceClipDuration = dur;
        [[VCRoutineStore sharedStore] save];
        self.recordingTargetStopPreset = nil;
        if (completion) completion(YES, dur, nil);
    } else {
        if (completion) completion(NO, dur, @"保存录音失败");
    }
}

@end
