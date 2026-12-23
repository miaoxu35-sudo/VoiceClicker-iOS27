//
//  VCModels.h
//  VoiceClicker
//
//  Data models for multi-step Voice Control trigger routines, TTS vs Custom
//  Voice Recording mode, anti-detection random jitter, auto-stop timers, and
//  multi-preset persistence.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, VCTriggerSource) {
    VCTriggerSourceTTS       = 0, // Built-in AVSpeechSynthesizer
    VCTriggerSourceRecording = 1, // User-recorded .m4a voice clip
};

@interface VCVoiceStep : NSObject

@property (nonatomic, copy) NSString *stepId;
@property (nonatomic, copy) NSString *commandPhrase;   // Voice Control command name, e.g. "go" or "刷图"
@property (nonatomic, copy) NSString *languageCode;    // "en-US" (highest accuracy) or "zh-CN"
@property (nonatomic, assign) VCTriggerSource sourceType;
@property (nonatomic, copy, nullable) NSString *recordingFileName; // Stored in Documents/VoiceClips/
@property (nonatomic, assign) NSTimeInterval waitAfterSeconds;     // Wait after speaking before next step
@property (nonatomic, assign) BOOL isEnabled;

+ (instancetype)stepWithPhrase:(NSString *)phrase language:(NSString *)lang wait:(NSTimeInterval)wait;
- (nullable NSURL *)recordingFileURL;
- (BOOL)hasValidRecording;
- (NSDictionary *)toDictionary;
+ (nullable instancetype)fromDictionary:(NSDictionary *)dict;

@end

@interface VCRoutinePreset : NSObject

@property (nonatomic, copy) NSString *presetId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) float speechRate;             // 0.35 .. 0.65 (default 0.48)
@property (nonatomic, assign) float playbackVolume;         // 0.2 .. 1.0 (default 0.85)
@property (nonatomic, assign) double timeJitterPercent;     // 0.0 .. 0.40 (default 0.12 = ±12%)
@property (nonatomic, assign) NSInteger startDelaySeconds;  // Countdown before starting (0..10s, default 3s)
@property (nonatomic, assign) NSInteger maxCycles;          // 0 = unlimited
@property (nonatomic, assign) NSInteger maxMinutes;         // 0 = unlimited
@property (nonatomic, strong) NSMutableArray<VCVoiceStep *> *steps;

+ (instancetype)defaultPreset;
- (NSDictionary *)toDictionary;
+ (nullable instancetype)fromDictionary:(NSDictionary *)dict;

@end

@interface VCRoutineStore : NSObject

@property (nonatomic, strong, readonly) NSMutableArray<VCRoutinePreset *> *presets;
@property (nonatomic, copy) NSString *activePresetId;
@property (nonatomic, strong, readonly) VCRoutinePreset *activePreset;

+ (instancetype)sharedStore;
+ (NSURL *)recordingsDirectoryURL;

- (void)save;
- (VCRoutinePreset *)createPresetWithName:(NSString *)name;
- (void)selectPreset:(VCRoutinePreset *)preset;
- (BOOL)deletePreset:(VCRoutinePreset *)preset;

@end

NS_ASSUME_NONNULL_END
