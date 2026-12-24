//
//  VCPlatformCompat.m
//  VoiceClickerWidget v1.6.2
//
//  Provides LLVM compiler-rt __isPlatformVersionAtLeast via official Foundation
//  NSProcessInfo so Swift #available(iOS 27.0, *) links cleanly on Linux.
//

#import <Foundation/Foundation.h>
#include <stdint.h>

int32_t __isPlatformVersionAtLeast(uint32_t platform, uint32_t major, uint32_t minor, uint32_t subminor) {
    (void)platform;
    NSOperatingSystemVersion ver = { (NSInteger)major, (NSInteger)minor, (NSInteger)subminor };
    return [[NSProcessInfo processInfo] isOperatingSystemAtLeastVersion:ver] ? 1 : 0;
}
