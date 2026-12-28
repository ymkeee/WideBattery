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

static inline UIFont *WBFont(void) {
    return [UIFont systemFontOfSize:11 weight:UIFontWeightBold];
}

static inline CGFloat WBPreferredWidth(NSString *number, CGFloat native, CGFloat screen) {
    CGFloat text = ceil([number sizeWithAttributes:@{NSFontAttributeName: WBFont()}].width);
    return WBWidth(native, text, screen);
}

// Draw the same shape in Settings and in the status bar. Only the text is
// compressed horizontally, so the baseline stays stable across values.
static inline void WBDraw(NSString *number, CGRect rect, UIColor *ink) {
    if (rect.size.width < 10 || rect.size.height < 6) return;
    CGFloat height = MIN(13, rect.size.height);
    CGRect body = CGRectMake(rect.origin.x, CGRectGetMidY(rect) - height / 2,
                             rect.size.width - 2, height);
    [ink setFill];
    [[UIBezierPath bezierPathWithRoundedRect:body cornerRadius:height * 0.39] fill];
    [[ink colorWithAlphaComponent:0.5] setFill];
    [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(CGRectGetMaxX(body)+0.6,
        CGRectGetMidY(body)-2, 1.4, 4) cornerRadius:0.7] fill];
    CGFloat r = 1, g = 1, b = 1;
    [ink getRed:&r green:&g blue:&b alpha:NULL];
    UIColor *contrast = (0.299*r + 0.587*g + 0.114*b > 0.55) ? UIColor.blackColor : UIColor.whiteColor;
    NSDictionary *attrs = @{NSFontAttributeName: WBFont(), NSForegroundColorAttributeName: contrast};
    CGSize size = [number sizeWithAttributes:attrs];
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSaveGState(ctx);
    CGContextTranslateCTM(ctx, CGRectGetMidX(body), CGRectGetMidY(body));
    CGContextScaleCTM(ctx, MIN(1, (body.size.width-6)/MAX(size.width, 1)), MIN(1, height/12));
    [number drawAtPoint:CGPointMake(-size.width/2, -size.height/2) withAttributes:attrs];
    CGContextRestoreGState(ctx);
}
