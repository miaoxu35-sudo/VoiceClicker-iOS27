//
//  VCOnboardingViewController.h
//  VoiceClicker v1.6.0
//
//  Two-step Blue & White Liquid Glass pre-start setup flow:
//  Step 1: One-tap install Enable/Disable Voice Control Shortcuts
//  Step 2: Record primary gesture trigger voice clip
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface VCOnboardingViewController : UIViewController
@property (nonatomic, assign) NSInteger initialStep; // 0 = Shortcuts, 1 = Record Voice
@property (nonatomic, copy, nullable) void (^onCompleted)(void);
@end

NS_ASSUME_NONNULL_END
