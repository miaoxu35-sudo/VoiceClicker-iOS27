//
//  VCOnboardingViewController.h
//  VoiceClicker v1.6.1
//
//  Three-step Blue & White Liquid Glass beginner-friendly setup flow:
//  Step 1: One-tap install Enable/Disable Voice Control Shortcuts
//  Step 2: Enable Voice Control & record gesture in the game / target app
//  Step 3: Record trigger voice clip matching the saved gesture name
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface VCOnboardingViewController : UIViewController
@property (nonatomic, assign) NSInteger initialStep; // 0 = Shortcuts, 1 = Record Gesture in App, 2 = Record Voice Clip
@property (nonatomic, assign) BOOL isGestureGuideOnly; // YES = show standalone "Add New Gesture" guide sheet
@property (nonatomic, copy, nullable) void (^onCompleted)(void);
@end

NS_ASSUME_NONNULL_END
