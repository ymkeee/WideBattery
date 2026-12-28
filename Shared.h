#pragma once
#import <UIKit/UIKit.h>
#import <notify.h>
#import "Number.h"

#define WBDomain CFSTR("io.github.ymkeee.widebattery")
#define WBChanged CFSTR("io.github.ymkeee.widebattery.changed")
#define WBStateName "io.github.ymkeee.widebattery.display"
#define WBExample @"-12488420"

static inline BOOL WBValidString(NSString *value) {
    return [value isKindOfClass:NSString.class] && value.length <= 13 &&
           WBValid(value.UTF8String, [value lengthOfBytesUsingEncoding:NSUTF8StringEncoding]);
}

static inline NSDictionary *WBRead(void) {
    CFPreferencesAppSynchronize(WBDomain);
    id stored = CFBridgingRelease(CFPreferencesCopyAppValue(CFSTR("display"), WBDomain));
    if ([stored isKindOfClass:NSDictionary.class] && WBValidString(stored[@"number"]) &&
        [stored[@"enabled"] isKindOfClass:NSNumber.class]) return stored;
    return @{@"number": WBExample, @"enabled": @YES};
}

// Only the visible number is shared with other processes. Never use this
// public notification state for secrets or as a source of saved preferences.
static inline void WBPublish(int token, NSDictionary *prefs) {
    NSString *text = prefs[@"number"];
    if (token >= 0 && WBValidString(text)) {
        notify_set_state(token, WBPack(text.UTF8String, text.length, [prefs[@"enabled"] boolValue]));
    }
}
