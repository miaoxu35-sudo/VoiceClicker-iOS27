//
//  VCModels.h
//  VoiceClicker v1.1.0
//
//  Recording-only voice trigger routine models (TTS removed) plus automatic
//  Voice Control On/Off Shortcut linkage & background stop voice clip.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface VCVoiceStep : NSObject

@property (nonatomic, copy) NSString *stepId;
@property (nonatomic, copy) NSString *label;                      // Display name, e.g. "刷图" / "步骤 1"
@property (nonatomic, copy, nullable) NSString *recordingFileName; // .m4a clip in Documents/VoiceClips/
@property (nonatomic, assign) NSTimeInterval recordingDuration;
@property (nonatomic, assign) NSTimeInterval waitAfterSeconds;    // Wait after playing before next step
@property (nonatomic, assign) BOOL isEnabled;

+ (instancetype)stepWithLabel:(NSString *)label wait:(NSTimeInterval)wait;
- (nullable NSURL *)recordingFileURL;
- (BOOL)hasValidRecording;
- (NSDictionary *)toDictionary;
+ (nullable instancetype)fromDictionary:(NSDictionary *)dict;

@end

@interface VCRoutinePreset : NSObject

@property (nonatomic, copy) NSString *presetId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) float playbackVolume;         // 0.2 .. 1.0 (default 0.85)
@property (nonatomic, assign) double timeJitterPercent;     // 0.0 .. 0.40 (default 0.12 = ±12%)
@property (nonatomic, assign) NSInteger startDelaySeconds;  // Countdown before first play (default 4s)
@property (nonatomic, assign) NSInteger maxCycles;          // 0 = unlimited
@property (nonatomic, assign) NSInteger maxMinutes;         // 0 = unlimited

// Automatic Voice Control On/Off integration
@property (nonatomic, assign) BOOL autoEnableVoiceControlOnStart;
@property (nonatomic, assign) BOOL autoDisableVoiceControlOnStop;
@property (nonatomic, copy) NSString *enableShortcutName;   // Default: @"开启语音控制"
@property (nonatomic, copy) NSString *disableShortcutName;  // Default: @"关闭语音控制"
// Optional recorded clip (e.g. saying "关闭语音控制") played automatically when stopping in background
@property (nonatomic, copy, nullable) NSString *stopVoiceClipFileName;
@property (nonatomic, assign) NSTimeInterval stopVoiceClipDuration;

@property (nonatomic, strong) NSMutableArray<VCVoiceStep *> *steps;

+ (instancetype)defaultPreset;
- (BOOL)hasAnyRecordedStep;
- (nullable NSURL *)stopVoiceClipURL;
- (BOOL)hasValidStopVoiceClip;
- (NSDictionary *)toDictionary;
+ (nullable instancetype)fromDictionary:(NSDictionary *)dict;

@end

@interface VCRoutineStore : NSObject

@property (nonatomic, strong, readonly) NSMutableArray<VCRoutinePreset *> *presets;
@property (nonatomic, copy) NSString *activePresetId;
@property (nonatomic, strong, readonly) VCRoutinePreset *activePreset;
@property (nonatomic, assign) BOOL hasCompletedOnboarding;
@property (nonatomic, assign) BOOL installedEnableShortcut;
@property (nonatomic, assign) BOOL installedDisableShortcut;

+ (instancetype)sharedStore;
+ (NSURL *)recordingsDirectoryURL;

- (void)save;
- (VCRoutinePreset *)createPresetWithName:(NSString *)name;
- (void)selectPreset:(VCRoutinePreset *)preset;
- (BOOL)deletePreset:(VCRoutinePreset *)preset;

@end

NS_ASSUME_NONNULL_END
