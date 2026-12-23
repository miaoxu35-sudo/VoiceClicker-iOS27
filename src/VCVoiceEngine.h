//
//  VCVoiceEngine.h
//  VoiceClicker
//
//  Background-alive audio scheduler supporting AVSpeechSynthesizer (TTS) and
//  user-recorded .m4a voice clips, randomized anti-detection timing jitter,
//  and cycle / duration auto-stop limits.
//

#import <Foundation/Foundation.h>
#import "VCModels.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, VCEngineState) {
    VCEngineStateIdle      = 0,
    VCEngineStateCountdown = 1,
    VCEngineStateRunning   = 2,
    VCEngineStatePaused    = 3,
};

@interface VCEngineSnapshot : NSObject
@property (nonatomic, assign) VCEngineState state;
@property (nonatomic, copy) NSString *presetName;
@property (nonatomic, copy) NSString *currentPhrase;
@property (nonatomic, assign) NSInteger currentStepIndex; // 1-based
@property (nonatomic, assign) NSInteger totalSteps;
@property (nonatomic, assign) NSInteger completedCycles;
@property (nonatomic, assign) NSInteger maxCycles;
@property (nonatomic, assign) NSTimeInterval countdownRemaining;
@property (nonatomic, assign) NSTimeInterval countdownTotal;
@property (nonatomic, assign) NSTimeInterval elapsedSeconds;
@property (nonatomic, copy, nullable) NSString *statusNote;
@end

@interface VCVoiceEngine : NSObject

@property (nonatomic, assign, readonly) VCEngineState state;
@property (nonatomic, assign, readonly) BOOL isRecordingVoiceClip;
@property (nonatomic, strong, readonly) VCEngineSnapshot *latestSnapshot;
@property (nonatomic, copy, nullable) void (^onSnapshotUpdated)(VCEngineSnapshot *snapshot);

+ (instancetype)sharedEngine;

// Playback control
- (void)startWithPreset:(VCRoutinePreset *)preset;
- (void)pause;
- (void)resume;
- (void)stopWithNote:(nullable NSString *)note;
- (void)stop;

// Test a single step immediately (TTS or recorded clip)
- (void)testStep:(VCVoiceStep *)step withPreset:(VCRoutinePreset *)preset;

// Record a custom human voice clip for a specific step
- (void)startRecordingClipForStep:(VCVoiceStep *)step completion:(void (^)(BOOL started, NSString * _Nullable errorMsg))completion;
- (void)stopRecordingClipWithCompletion:(void (^)(BOOL saved, NSString * _Nullable errorMsg))completion;

@end

NS_ASSUME_NONNULL_END
