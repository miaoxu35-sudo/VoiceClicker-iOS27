//
//  VCVoiceEngine.h
//  VoiceClicker v1.1.0
//
//  Pure recorded-voice loop engine (TTS removed) with silent background audio
//  keep-alive, randomized anti-detection timing jitter, and automatic Voice
//  Control On/Off integration (via Shortcuts URL + background stop voice clip).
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

// Start / Pause / Resume / Stop
- (BOOL)startWithPreset:(VCRoutinePreset *)preset errorReason:(NSString * _Nullable * _Nullable)errorReason;
- (void)pause;
- (void)resume;
- (void)stopWithNote:(nullable NSString *)note triggerVoiceControlOff:(BOOL)triggerOff;
- (void)stop;

// Trigger a Shortcuts workflow by name via shortcuts://run-shortcut
- (void)runAppleShortcutNamed:(NSString *)shortcutName;

// Test recorded clips immediately
- (BOOL)testStep:(VCVoiceStep *)step withPreset:(VCRoutinePreset *)preset;
- (BOOL)testStopClipForPreset:(VCRoutinePreset *)preset;

// Record custom human voice clip for a step OR for the preset's background stop clip
- (void)startRecordingClipForStep:(VCVoiceStep *)step completion:(void (^)(BOOL started, NSString * _Nullable errorMsg))completion;
- (void)startRecordingStopClipForPreset:(VCRoutinePreset *)preset completion:(void (^)(BOOL started, NSString * _Nullable errorMsg))completion;
- (void)stopRecordingClipWithCompletion:(void (^)(BOOL saved, NSTimeInterval duration, NSString * _Nullable errorMsg))completion;

@end

NS_ASSUME_NONNULL_END
