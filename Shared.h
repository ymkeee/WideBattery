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

static inline UIFont *WBFont(CGFloat height) {
    return [UIFont systemFontOfSize:height * 0.815 weight:UIFontWeightBold];
}

static inline CGSize WBPreferredSize(NSString *number, CGSize native, CGFloat bodyHeight) {
    CGFloat text = [number sizeWithAttributes:@{NSFontAttributeName: WBFont(bodyHeight)}].width;
    CGFloat width = WBWidth(native.width, text, bodyHeight);
    if (width > native.width) native.width = ceil(width);
    return native;
}

// rect is the visible battery, not the status bar's padded layout box.
static inline void WBDraw(NSString *number, CGRect rect, UIColor *ink) {
    if (rect.size.width < 10 || rect.size.height < 6) return;
    CGFloat height = rect.size.height;
    CGFloat terminal = height * 0.16;
    CGRect body = rect;
    body.size.width -= terminal;
    [ink setFill];
    [[UIBezierPath bezierPathWithRoundedRect:body cornerRadius:height * 0.41] fill];
    [[ink colorWithAlphaComponent:0.5] setFill];
    CGFloat pinX = CGRectGetMaxX(body) + terminal * 0.35;
    CGFloat midY = CGRectGetMidY(body);
    UIBezierPath *pin = [UIBezierPath bezierPath];
    [pin moveToPoint:CGPointMake(pinX, midY - 0.16*height)];
    [pin addCurveToPoint:CGPointMake(pinX, midY + 0.16*height)
           controlPoint1:CGPointMake(pinX + 0.86*terminal, midY - 0.12*height)
           controlPoint2:CGPointMake(pinX + 0.86*terminal, midY + 0.12*height)];
    [pin closePath];
    [pin fill];
    CGFloat r = 1, g = 1, b = 1;
    [ink getRed:&r green:&g blue:&b alpha:NULL];
    UIColor *contrast = (0.299*r + 0.587*g + 0.114*b > 0.55) ? UIColor.blackColor : UIColor.whiteColor;
    UIFont *font = WBFont(height);
    NSDictionary *attrs = @{NSFontAttributeName: font, NSForegroundColorAttributeName: contrast};
    CGSize size = [number sizeWithAttributes:attrs];
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSaveGState(ctx);
    CGContextTranslateCTM(ctx, CGRectGetMidX(body), CGRectGetMidY(body));
    // UIKit can compress the entire right group in a crowded status bar.
    // Only then reduce glyph width. Never scale the vertical axis.
    CGFloat available = MAX(1, body.size.width - 0.56*height);
    CGContextScaleCTM(ctx, MIN(1, available/MAX(size.width, 1)), 1);
    [number drawAtPoint:CGPointMake(-size.width/2, font.capHeight/2 - font.ascender) withAttributes:attrs];
    CGContextRestoreGState(ctx);
}
