//
//  VCModels.m
//  VoiceClicker v1.1.0
//

#import "VCModels.h"

static inline double VCClamp(double v, double lo, double hi) {
    if (v < lo) return lo;
    if (v > hi) return hi;
    return v;
}

#pragma mark - VCVoiceStep

@implementation VCVoiceStep

- (instancetype)init {
    self = [super init];
    if (self) {
        _stepId = [[NSUUID UUID] UUIDString];
        _label = @"步骤 1";
        _recordingDuration = 0.0;
        _waitAfterSeconds = 6.0;
        _isEnabled = YES;
    }
    return self;
}

+ (instancetype)stepWithLabel:(NSString *)label wait:(NSTimeInterval)wait {
    VCVoiceStep *step = [[VCVoiceStep alloc] init];
    step.label = label.length > 0 ? label : @"步骤 1";
    step.waitAfterSeconds = VCClamp(wait, 1.0, 600.0);
    return step;
}

- (nullable NSURL *)recordingFileURL {
    if (self.recordingFileName.length == 0) return nil;
    return [[VCRoutineStore recordingsDirectoryURL] URLByAppendingPathComponent:self.recordingFileName];
}

- (BOOL)hasValidRecording {
    NSURL *url = [self recordingFileURL];
    if (!url) return NO;
    return [[NSFileManager defaultManager] fileExistsAtPath:url.path];
}

- (NSDictionary *)toDictionary {
    return @{
        @"stepId": self.stepId ?: [[NSUUID UUID] UUIDString],
        @"label": self.label ?: @"步骤",
        @"recordingFileName": self.recordingFileName ?: @"",
        @"recordingDuration": @(self.recordingDuration),
        @"waitAfterSeconds": @(self.waitAfterSeconds),
        @"isEnabled": @(self.isEnabled),
    };
}

+ (nullable instancetype)fromDictionary:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    VCVoiceStep *step = [[VCVoiceStep alloc] init];
    if ([dict[@"stepId"] isKindOfClass:[NSString class]]) step.stepId = dict[@"stepId"];

    NSString *lbl = dict[@"label"];
    if (![lbl isKindOfClass:[NSString class]] || lbl.length == 0) {
        lbl = dict[@"commandPhrase"]; // Seamless migration from v1.0
    }
    if ([lbl isKindOfClass:[NSString class]] && lbl.length > 0) {
        step.label = lbl;
    }

    if ([dict[@"recordingFileName"] isKindOfClass:[NSString class]] && [dict[@"recordingFileName"] length] > 0) {
        step.recordingFileName = dict[@"recordingFileName"];
    }
    step.recordingDuration = MAX(0.0, [dict[@"recordingDuration"] doubleValue]);
    step.waitAfterSeconds = VCClamp(dict[@"waitAfterSeconds"] ? [dict[@"waitAfterSeconds"] doubleValue] : 6.0, 1.0, 600.0);
    step.isEnabled = dict[@"isEnabled"] ? [dict[@"isEnabled"] boolValue] : YES;
    return step;
}

@end

#pragma mark - VCRoutinePreset

@implementation VCRoutinePreset

- (instancetype)init {
    self = [super init];
    if (self) {
        _presetId = [[NSUUID UUID] UUIDString];
        _name = @"游戏循环挂机";
        _playbackVolume = 0.85f;
        _timeJitterPercent = 0.12;
        _startDelaySeconds = 4;
        _maxCycles = 0;
        _maxMinutes = 0;
        _autoEnableVoiceControlOnStart = YES;
        _autoDisableVoiceControlOnStop = YES;
        _enableShortcutName = @"开启语音控制";
        _disableShortcutName = @"关闭语音控制";
        _stopVoiceClipDuration = 0.0;
        _steps = [NSMutableArray array];
    }
    return self;
}

+ (instancetype)defaultPreset {
    VCRoutinePreset *p = [[VCRoutinePreset alloc] init];
    p.name = @"游戏循环挂机";
    [p.steps addObject:[VCVoiceStep stepWithLabel:@"主手势口令" wait:6.0]];
    return p;
}

- (BOOL)hasAnyRecordedStep {
    for (VCVoiceStep *s in self.steps) {
        if (s.isEnabled && [s hasValidRecording]) return YES;
    }
    return NO;
}

- (nullable NSURL *)stopVoiceClipURL {
    if (self.stopVoiceClipFileName.length == 0) return nil;
    return [[VCRoutineStore recordingsDirectoryURL] URLByAppendingPathComponent:self.stopVoiceClipFileName];
}

- (BOOL)hasValidStopVoiceClip {
    NSURL *url = [self stopVoiceClipURL];
    if (!url) return NO;
    return [[NSFileManager defaultManager] fileExistsAtPath:url.path];
}

- (NSDictionary *)toDictionary {
    NSMutableArray *arr = [NSMutableArray arrayWithCapacity:self.steps.count];
    for (VCVoiceStep *s in self.steps) {
        [arr addObject:[s toDictionary]];
    }
    return @{
        @"presetId": self.presetId ?: [[NSUUID UUID] UUIDString],
        @"name": self.name ?: @"默认方案",
        @"playbackVolume": @(self.playbackVolume),
        @"timeJitterPercent": @(self.timeJitterPercent),
        @"startDelaySeconds": @(self.startDelaySeconds),
        @"maxCycles": @(self.maxCycles),
        @"maxMinutes": @(self.maxMinutes),
        @"autoEnableVoiceControlOnStart": @(self.autoEnableVoiceControlOnStart),
        @"autoDisableVoiceControlOnStop": @(self.autoDisableVoiceControlOnStop),
        @"enableShortcutName": self.enableShortcutName ?: @"开启语音控制",
        @"disableShortcutName": self.disableShortcutName ?: @"关闭语音控制",
        @"stopVoiceClipFileName": self.stopVoiceClipFileName ?: @"",
        @"stopVoiceClipDuration": @(self.stopVoiceClipDuration),
        @"steps": arr,
    };
}

+ (nullable instancetype)fromDictionary:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    VCRoutinePreset *p = [[VCRoutinePreset alloc] init];
    if ([dict[@"presetId"] isKindOfClass:[NSString class]]) p.presetId = dict[@"presetId"];
    if ([dict[@"name"] isKindOfClass:[NSString class]] && [dict[@"name"] length] > 0) p.name = dict[@"name"];
    p.playbackVolume = (float)VCClamp(dict[@"playbackVolume"] ? [dict[@"playbackVolume"] doubleValue] : 0.85, 0.15, 1.0);
    p.timeJitterPercent = VCClamp(dict[@"timeJitterPercent"] ? [dict[@"timeJitterPercent"] doubleValue] : 0.12, 0.0, 0.40);
    p.startDelaySeconds = MAX(0, MIN(15, dict[@"startDelaySeconds"] ? [dict[@"startDelaySeconds"] integerValue] : 4));
    p.maxCycles = MAX(0, [dict[@"maxCycles"] integerValue]);
    p.maxMinutes = MAX(0, [dict[@"maxMinutes"] integerValue]);

    p.autoEnableVoiceControlOnStart = dict[@"autoEnableVoiceControlOnStart"] ? [dict[@"autoEnableVoiceControlOnStart"] boolValue] : YES;
    p.autoDisableVoiceControlOnStop = dict[@"autoDisableVoiceControlOnStop"] ? [dict[@"autoDisableVoiceControlOnStop"] boolValue] : YES;
    if ([dict[@"enableShortcutName"] isKindOfClass:[NSString class]] && [dict[@"enableShortcutName"] length] > 0) {
        NSString *en = dict[@"enableShortcutName"];
        // Auto-migrate v1.2~1.5 legacy leading-space shortcut name
        if ([en isEqualToString:@" 开启语音控制"]) {
            en = @"开启语音控制";
        }
        p.enableShortcutName = en;
    }
    if ([dict[@"disableShortcutName"] isKindOfClass:[NSString class]] && [dict[@"disableShortcutName"] length] > 0) {
        p.disableShortcutName = dict[@"disableShortcutName"];
    }
    if ([dict[@"stopVoiceClipFileName"] isKindOfClass:[NSString class]] && [dict[@"stopVoiceClipFileName"] length] > 0) {
        p.stopVoiceClipFileName = dict[@"stopVoiceClipFileName"];
    }
    p.stopVoiceClipDuration = MAX(0.0, [dict[@"stopVoiceClipDuration"] doubleValue]);

    NSArray *raw = dict[@"steps"];
    if ([raw isKindOfClass:[NSArray class]]) {
        for (id item in raw) {
            VCVoiceStep *step = [VCVoiceStep fromDictionary:item];
            if (step) [p.steps addObject:step];
        }
    }
    if (p.steps.count == 0) {
        [p.steps addObject:[VCVoiceStep stepWithLabel:@"主手势口令" wait:6.0]];
    }
    return p;
}

@end

#pragma mark - VCRoutineStore

@interface VCRoutineStore ()
@property (nonatomic, strong, readwrite) NSMutableArray<VCRoutinePreset *> *presets;
@end

@implementation VCRoutineStore

static NSString *const kVCRoutineStorageKey = @"VoiceClicker_Presets_v1";
static NSString *const kVCOnboardingDoneKey = @"VoiceClicker_OnboardingDone_v16";
static NSString *const kVCInstalledEnableKey = @"VoiceClicker_InstalledEnable_v16";
static NSString *const kVCInstalledDisableKey = @"VoiceClicker_InstalledDisable_v16";

+ (instancetype)sharedStore {
    static VCRoutineStore *store = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        store = [[VCRoutineStore alloc] init];
    });
    return store;
}

+ (NSURL *)recordingsDirectoryURL {
    NSURL *docs = [[[NSFileManager defaultManager] URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask] firstObject];
    NSURL *dir = [docs URLByAppendingPathComponent:@"VoiceClips" isDirectory:YES];
    [[NSFileManager defaultManager] createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return dir;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _presets = [NSMutableArray array];
        [self load];
    }
    return self;
}

- (void)load {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    self.hasCompletedOnboarding = [ud boolForKey:kVCOnboardingDoneKey];
    self.installedEnableShortcut = [ud boolForKey:kVCInstalledEnableKey];
    self.installedDisableShortcut = [ud boolForKey:kVCInstalledDisableKey];

    [self.presets removeAllObjects];
    NSDictionary *saved = [ud dictionaryForKey:kVCRoutineStorageKey];
    if ([saved isKindOfClass:[NSDictionary class]]) {
        for (id d in saved[@"presets"]) {
            VCRoutinePreset *p = [VCRoutinePreset fromDictionary:d];
            if (p) [self.presets addObject:p];
        }
        if ([saved[@"activePresetId"] isKindOfClass:[NSString class]]) {
            self.activePresetId = saved[@"activePresetId"];
        }
    }
    if (self.presets.count == 0) {
        VCRoutinePreset *def = [VCRoutinePreset defaultPreset];
        [self.presets addObject:def];
        self.activePresetId = def.presetId;
        [self save];
    } else if (![self presetById:self.activePresetId]) {
        self.activePresetId = self.presets.firstObject.presetId;
    }
}

- (void)save {
    NSMutableArray *arr = [NSMutableArray arrayWithCapacity:self.presets.count];
    for (VCRoutinePreset *p in self.presets) {
        [arr addObject:[p toDictionary]];
    }
    NSDictionary *payload = @{
        @"activePresetId": self.activePresetId ?: @"",
        @"presets": arr,
    };
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setObject:payload forKey:kVCRoutineStorageKey];
    [ud setBool:self.hasCompletedOnboarding forKey:kVCOnboardingDoneKey];
    [ud setBool:self.installedEnableShortcut forKey:kVCInstalledEnableKey];
    [ud setBool:self.installedDisableShortcut forKey:kVCInstalledDisableKey];
    [ud synchronize];
}

- (nullable VCRoutinePreset *)presetById:(NSString *)pid {
    for (VCRoutinePreset *p in self.presets) {
        if ([p.presetId isEqualToString:pid]) return p;
    }
    return nil;
}

- (VCRoutinePreset *)activePreset {
    return [self presetById:self.activePresetId] ?: self.presets.firstObject;
}

- (VCRoutinePreset *)createPresetWithName:(NSString *)name {
    NSString *trimmed = [name stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        trimmed = [NSString stringWithFormat:@"方案 %lu", (unsigned long)(self.presets.count + 1)];
    }
    VCRoutinePreset *p = [VCRoutinePreset defaultPreset];
    p.name = trimmed;
    [self.presets addObject:p];
    self.activePresetId = p.presetId;
    [self save];
    return p;
}

- (void)selectPreset:(VCRoutinePreset *)preset {
    if (![self.presets containsObject:preset]) return;
    self.activePresetId = preset.presetId;
    [self save];
}

- (BOOL)deletePreset:(VCRoutinePreset *)preset {
    if (self.presets.count <= 1) return NO;
    [self.presets removeObject:preset];
    if ([self.activePresetId isEqualToString:preset.presetId]) {
        self.activePresetId = self.presets.firstObject.presetId;
    }
    [self save];
    return YES;
}

@end
