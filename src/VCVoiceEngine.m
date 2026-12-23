//
//  VCVoiceEngine.m
//  VoiceClicker
//

#import "VCVoiceEngine.h"
#import <AVFoundation/AVFoundation.h>
#import <QuartzCore/QuartzCore.h>
#import <stdlib.h>

@implementation VCEngineSnapshot
@end

@interface VCVoiceEngine () <AVSpeechSynthesizerDelegate, AVAudioRecorderDelegate>

@property (nonatomic, assign, readwrite) VCEngineState state;
@property (nonatomic, assign, readwrite) BOOL isRecordingVoiceClip;
@property (nonatomic, strong, readwrite) VCEngineSnapshot *latestSnapshot;

@property (nonatomic, strong) AVSpeechSynthesizer *synthesizer;
@property (nonatomic, strong, nullable) AVAudioPlayer *keepAlivePlayer;
@property (nonatomic, strong, nullable) AVAudioPlayer *clipPlayer;
@property (nonatomic, strong, nullable) AVAudioRecorder *clipRecorder;
@property (nonatomic, strong, nullable) VCVoiceStep *recordingTargetStep;
@property (nonatomic, copy, nullable) NSString *pendingRecordingFileName;

@property (nonatomic, strong, nullable) VCRoutinePreset *runningPreset;
@property (nonatomic, strong) NSArray<VCVoiceStep *> *activeSteps;
@property (nonatomic, assign) NSInteger stepCursor;
@property (nonatomic, assign) NSInteger completedCycles;
@property (nonatomic, assign) CFTimeInterval runStartTime;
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
        _synthesizer = [[AVSpeechSynthesizer alloc] init];
        _synthesizer.delegate = self;
        _latestSnapshot = [[VCEngineSnapshot alloc] init];
        _latestSnapshot.presetName = @"未启动";
        _latestSnapshot.currentPhrase = @"--";
        [self configurePlaybackAudioSession];
    }
    return self;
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

// Generates a 1-second silent 8kHz mono 16-bit PCM WAV buffer in memory.
- (NSData *)silentWAVData {
    uint32_t sampleRate = 8000;
    uint16_t channels = 1;
    uint16_t bitsPerSample = 16;
    uint32_t numSamples = sampleRate; // 1 second
    uint32_t dataSize = numSamples * channels * (bitsPerSample / 8);
    uint32_t chunkSize = 36 + dataSize;
    uint32_t byteRate = sampleRate * channels * (bitsPerSample / 8);
    uint16_t blockAlign = channels * (bitsPerSample / 8);
    uint16_t audioFormat = 1; // PCM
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
    [wav increaseLengthBy:dataSize]; // zero-filled silence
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

#pragma mark - Trigger Emission (TTS or Recorded Clip)

- (void)emitVoiceTriggerForStep:(VCVoiceStep *)step preset:(VCRoutinePreset *)preset {
    [self configurePlaybackAudioSession];

    if (step.sourceType == VCTriggerSourceRecording && [step hasValidRecording]) {
        NSURL *url = [step recordingFileURL];
        NSError *err = nil;
        self.clipPlayer = [[AVAudioPlayer alloc] initWithContentsOfURL:url error:&err];
        if (self.clipPlayer && !err) {
            self.clipPlayer.volume = preset ? preset.playbackVolume : 0.9f;
            [self.clipPlayer prepareToPlay];
            [self.clipPlayer play];
            return;
        }
    }

    // Fallback or default TTS playback
    if (self.synthesizer.isSpeaking) {
        [self.synthesizer stopSpeakingAtBoundary:AVSpeechBoundaryImmediate];
    }
    AVSpeechUtterance *utt = [[AVSpeechUtterance alloc] initWithString:step.commandPhrase ?: @"go"];
    AVSpeechSynthesisVoice *voice = [AVSpeechSynthesisVoice voiceWithLanguage:step.languageCode ?: @"en-US"];
    if (voice) {
        utt.voice = voice;
    }
    utt.rate = preset ? preset.speechRate : 0.48f;
    utt.volume = preset ? preset.playbackVolume : 0.9f;
    utt.pitchMultiplier = 1.0f;
    [self.synthesizer speakUtterance:utt];
}

- (void)testStep:(VCVoiceStep *)step withPreset:(VCRoutinePreset *)preset {
    [self emitVoiceTriggerForStep:step preset:preset];
}

#pragma mark - Scheduler Control

static inline NSTimeInterval VCJitteredDelay(NSTimeInterval base, double jitterPct) {
    if (base < 1.0) base = 1.0;
    if (jitterPct <= 0.001) return base;
    double unit = (double)arc4random_uniform(1000001) / 1000000.0;
    double factor = 1.0 + (unit * 2.0 - 1.0) * MIN(0.45, MAX(0.0, jitterPct));
    return MAX(1.0, base * factor);
}

- (void)startWithPreset:(VCRoutinePreset *)preset {
    [self stop];

    NSMutableArray<VCVoiceStep *> *enabled = [NSMutableArray array];
    for (VCVoiceStep *s in preset.steps) {
        if (s.isEnabled && s.commandPhrase.length > 0) {
            [enabled addObject:s];
        }
    }
    if (enabled.count == 0) {
        [self publishSnapshotWithNote:@"请至少启用一个语音触发口令"];
        return;
    }

    self.runningPreset = preset;
    self.activeSteps = enabled;
    self.stepCursor = 0;
    self.completedCycles = 0;
    self.accumulatedElapsed = 0.0;
    self.runStartTime = CACurrentMediaTime();

    [self startKeepAliveAudio];

    if (preset.startDelaySeconds > 0) {
        self.state = VCEngineStateCountdown;
        self.remainingWait = (NSTimeInterval)preset.startDelaySeconds;
        self.totalCurrentWait = self.remainingWait;
        [self publishSnapshotWithNote:@"请切回游戏，即将自动触发"];
    } else {
        self.state = VCEngineStateRunning;
        [self triggerCurrentStepAndScheduleNext];
    }

    [self startTickTimer];
}

- (void)pause {
    if (self.state != VCEngineStateRunning && self.state != VCEngineStateCountdown) return;
    self.accumulatedElapsed += (CACurrentMediaTime() - self.runStartTime);
    self.state = VCEngineStatePaused;
    [self stopTickTimer];
    [self publishSnapshotWithNote:@"已暂停（点 ▶ 继续）"];
}

- (void)resume {
    if (self.state != VCEngineStatePaused || !self.runningPreset) return;
    self.runStartTime = CACurrentMediaTime();
    self.state = VCEngineStateRunning;
    [self startKeepAliveAudio];
    [self startTickTimer];
    [self publishSnapshotWithNote:@"运行中"];
}

- (void)stop {
    [self stopWithNote:nil];
}

- (void)stopWithNote:(nullable NSString *)note {
    [self stopTickTimer];
    if (self.synthesizer.isSpeaking) {
        [self.synthesizer stopSpeakingAtBoundary:AVSpeechBoundaryImmediate];
    }
    if (self.clipPlayer.isPlaying) {
        [self.clipPlayer stop];
    }
    [self stopKeepAliveAudio];
    self.state = VCEngineStateIdle;
    self.remainingWait = 0.0;
    self.totalCurrentWait = 0.0;
    [self publishSnapshotWithNote:note ?: @"待机中"];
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

    // Check max duration limit
    if (self.runningPreset.maxMinutes > 0) {
        NSTimeInterval limitSec = (NSTimeInterval)self.runningPreset.maxMinutes * 60.0;
        if ([self currentElapsedSeconds] >= limitSec) {
            [self stopWithNote:[NSString stringWithFormat:@"已达 %ld 分钟定时，自动停止", (long)self.runningPreset.maxMinutes]];
            return;
        }
    }

    self.remainingWait -= 0.1;
    if (self.remainingWait <= 0.0) {
        if (self.state == VCEngineStateCountdown) {
            self.state = VCEngineStateRunning;
            [self triggerCurrentStepAndScheduleNext];
        } else {
            // Advance cursor
            self.stepCursor += 1;
            if (self.stepCursor >= (NSInteger)self.activeSteps.count) {
                self.stepCursor = 0;
                self.completedCycles += 1;
                if (self.runningPreset.maxCycles > 0 && self.completedCycles >= self.runningPreset.maxCycles) {
                    [self stopWithNote:[NSString stringWithFormat:@"已完成 %ld 轮循环，自动停止", (long)self.runningPreset.maxCycles]];
                    return;
                }
            }
            [self triggerCurrentStepAndScheduleNext];
        }
    } else {
        [self publishSnapshotWithNote:nil];
    }
}

- (void)triggerCurrentStepAndScheduleNext {
    if (self.activeSteps.count == 0) {
        [self stopWithNote:@"无可用口令"];
        return;
    }
    NSInteger idx = self.stepCursor % (NSInteger)self.activeSteps.count;
    VCVoiceStep *step = self.activeSteps[idx];
    [self emitVoiceTriggerForStep:step preset:self.runningPreset];

    NSTimeInterval wait = VCJitteredDelay(step.waitAfterSeconds, self.runningPreset.timeJitterPercent);
    self.remainingWait = wait;
    self.totalCurrentWait = wait;
    [self publishSnapshotWithNote:[NSString stringWithFormat:@"刚触发「%@」", step.commandPhrase]];
}

- (void)publishSnapshotWithNote:(nullable NSString *)note {
    VCEngineSnapshot *snap = [[VCEngineSnapshot alloc] init];
    snap.state = self.state;
    snap.presetName = self.runningPreset.name ?: [VCRoutineStore sharedStore].activePreset.name;
    snap.totalSteps = (NSInteger)self.activeSteps.count;
    snap.currentStepIndex = (self.activeSteps.count > 0) ? ((self.stepCursor % (NSInteger)self.activeSteps.count) + 1) : 0;
    if (self.activeSteps.count > 0) {
        snap.currentPhrase = self.activeSteps[self.stepCursor % (NSInteger)self.activeSteps.count].commandPhrase;
    } else {
        snap.currentPhrase = [VCRoutineStore sharedStore].activePreset.steps.firstObject.commandPhrase ?: @"--";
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

- (void)startRecordingClipForStep:(VCVoiceStep *)step completion:(void (^)(BOOL, NSString * _Nullable))completion {
    if (self.state == VCEngineStateRunning || self.state == VCEngineStateCountdown) {
        [self stop];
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

            NSString *fileName = [NSString stringWithFormat:@"clip_%@.m4a", step.stepId ?: [[NSUUID UUID] UUIDString]];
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

            self.recordingTargetStep = step;
            self.pendingRecordingFileName = fileName;
            self.isRecordingVoiceClip = YES;
            [self.clipRecorder prepareToRecord];
            [self.clipRecorder record];

            if (completion) completion(YES, nil);
        });
    }];
}

- (void)stopRecordingClipWithCompletion:(void (^)(BOOL, NSString * _Nullable))completion {
    if (!self.isRecordingVoiceClip || !self.clipRecorder) {
        if (completion) completion(NO, @"当前未在录音");
        return;
    }

    NSTimeInterval dur = self.clipRecorder.currentTime;
    [self.clipRecorder stop];
    self.clipRecorder = nil;
    self.isRecordingVoiceClip = NO;
    [self configurePlaybackAudioSession];

    if (dur < 0.25) {
        if (completion) completion(NO, @"录音时间太短，请清晰念出口令（约 1 秒）");
        return;
    }

    if (self.recordingTargetStep && self.pendingRecordingFileName.length > 0) {
        self.recordingTargetStep.recordingFileName = self.pendingRecordingFileName;
        self.recordingTargetStep.sourceType = VCTriggerSourceRecording;
        [[VCRoutineStore sharedStore] save];
        if (completion) completion(YES, nil);
    } else {
        if (completion) completion(NO, @"保存录音失败");
    }
}

@end
