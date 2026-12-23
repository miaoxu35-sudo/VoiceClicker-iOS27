//
//  VCPiPHUDController.h
//  VoiceClicker
//
//  Picture-in-Picture (PiP) floating game HUD built on Apple's official
//  AVPictureInPictureController + AVSampleBufferDisplayLayer.
//  Floats over ANY iOS game, displays live status/countdown, and lets the user
//  pause/resume the background voice loop directly from the PiP play/pause button.
//

#import <UIKit/UIKit.h>
#import "VCVoiceEngine.h"

NS_ASSUME_NONNULL_BEGIN

@interface VCPiPHUDController : NSObject

@property (nonatomic, strong, readonly) UIView *previewContainerView;
@property (nonatomic, assign, readonly) BOOL isPiPActive;
@property (nonatomic, copy, nullable) void (^onPiPStateChanged)(BOOL active);
@property (nonatomic, copy, nullable) void (^onUserToggledPlayPauseFromPiP)(BOOL shouldPlay);

- (void)prepareIfNeeded;
- (BOOL)togglePictureInPicture;
- (void)startPictureInPictureIfPossible;
- (void)stopPictureInPicture;
- (void)renderSnapshot:(VCEngineSnapshot *)snapshot;

@end

NS_ASSUME_NONNULL_END
