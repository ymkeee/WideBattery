#import "BatteryArt.h"
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>

@interface _UIBatteryView : UIView
@end
@interface _UIStatusBar : UIView
@property(nonatomic, readonly) UIColor *foregroundColor;
@end

@interface WBFace : UIView
@property(nonatomic, copy) NSString *number;
@property(nonatomic, strong) WBArtwork *art;
@property(nonatomic, strong) UIColor *ink;
@property(nonatomic, strong) NSHashTable<CALayer *> *suppressed;
@property(nonatomic, strong) NSLayoutConstraint *preferredWidth;
@end

@implementation WBFace
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.opaque = NO;
        self.userInteractionEnabled = NO;
        self.isAccessibilityElement = NO;
        self.contentMode = UIViewContentModeRedraw;
        _suppressed = [NSHashTable weakObjectsHashTable];
    }
    return self;
}
- (void)drawRect:(CGRect)rect {
    [self.art drawText:self.number inRect:self.bounds color:self.ink];
}
@end

static char faceKey, itemKey;
static NSHashTable<UIView *> *batteries;
static NSString *number;
static Class barClass, batteryClass;
static int stateToken = -1;
static BOOL isSpringBoard;

static _UIStatusBar *WBBar(UIView *view) {
    for (UIView *p = view.superview; p; p = p.superview)
        if ([p isKindOfClass:barClass]) return (_UIStatusBar *)p;
    return nil;
}

static void WBRefresh(void) {
    uint64_t state = 0;
    char text[14];
    if (!isSpringBoard && stateToken >= 0 && notify_get_state(stateToken, &state) == NOTIFY_STATUS_OK &&
        WBUnpack(state, text)) {
        number = text[0] ? [NSString stringWithUTF8String:text] : nil;
    } else {
        NSDictionary *prefs = WBRead();
        number = [prefs[@"enabled"] boolValue] ? prefs[@"number"] : nil;
        if (isSpringBoard) WBPublish(stateToken, prefs);
    }
    for (UIView *battery in batteries.allObjects) {
        [battery invalidateIntrinsicContentSize];
        [battery setNeedsLayout];
        [battery.superview setNeedsLayout];
        [WBBar(battery) setNeedsLayout];
    }
}

static void WBSettingsChanged(CFNotificationCenterRef center, void *observer, CFStringRef name,
                              const void *object, CFDictionaryRef userInfo) {
    dispatch_async(dispatch_get_main_queue(), ^{ WBRefresh(); });
}

static void WBUpdate(_UIBatteryView *view) {
    _UIStatusBar *bar = WBBar(view);
    WBFace *face = objc_getAssociatedObject(view, &faceKey);
    if (bar) [batteries addObject:view];
    if (!number || !bar || view.bounds.size.width < 10 || view.bounds.size.height < 6) {
        if (face) {
            face.preferredWidth.active = NO;
            for (CALayer *layer in face.suppressed)
                if (layer.superlayer == view.layer) layer.hidden = NO;
            [face removeFromSuperview];
            objc_setAssociatedObject(view, &faceKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return;
    }
    if (!face) {
        face = [[WBFace alloc] initWithFrame:view.bounds];
        face.art = [[WBArtwork alloc] initWithSource:view];
        objc_setAssociatedObject(view, &faceKey, face, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [view addSubview:face];
        // Request space in the same layout as Wi-Fi and cellular. A required
        // system constraint still wins when the status bar runs out of room.
        face.preferredWidth = [view.widthAnchor constraintEqualToConstant:0];
        face.preferredWidth.priority = UILayoutPriorityRequired - 1;
        face.preferredWidth.identifier = @"WideBattery.textWidth";
        [view invalidateIntrinsicContentSize];
    }
    // A wide item can receive a different layout box. Always center the
    // full stock canvas vertically; never shrink it to the inner body path.
    CGRect visible = view.bounds;
    CGFloat h = face.art.silhouette.size.height;
    CGFloat scale = face.art.silhouette.scale;
    visible.origin.y = round((CGRectGetMidY(visible) - h/2)*scale)/scale;
    visible.size.height = h;
    face.frame = visible;
    CGFloat preferred = view.intrinsicContentSize.width;
    if (preferred > 0 && preferred != face.preferredWidth.constant)
        face.preferredWidth.constant = preferred;
    face.preferredWidth.active = preferred > 0 && !view.translatesAutoresizingMaskIntoConstraints;
    // Leave UIKit's geometry and actual charge data intact.
    for (CALayer *layer in view.layer.sublayers) {
        if (layer != face.layer && !layer.hidden) {
            [face.suppressed addObject:layer];
            layer.hidden = YES;
        }
    }
    UIColor *ink = [bar respondsToSelector:@selector(foregroundColor)] ? bar.foregroundColor : nil;
    ink = ink ?: UIColor.labelColor;
    if (![face.number isEqualToString:number] || ![face.ink isEqual:ink]) {
        face.number = number;
        face.ink = ink;
        [face setNeedsDisplay];
    }
}

%group StatusBattery
%hook _UIStatusBarBatteryItem
- (id)viewForIdentifier:(id)identifier {
    id view = %orig;
    // The status bar can request intrinsic size before attaching the view.
    if ([view isKindOfClass:batteryClass] && !objc_getAssociatedObject(view, &itemKey)) {
        objc_setAssociatedObject(view, &itemKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [batteries addObject:view];
        [view invalidateIntrinsicContentSize];
    }
    return view;
}
%end

%hook _UIBatteryView
- (CGSize)intrinsicContentSize {
    CGSize size = %orig;
    if (number && size.width > 0 && (objc_getAssociatedObject(self, &itemKey) || WBBar(self))) {
        WBFace *face = objc_getAssociatedObject(self, &faceKey);
        if (face.art) {
            size = [face.art sizeForText:number minimum:size];
        } else {
            // Reserve room before the first layout without creating views
            // during an intrinsic-size query.
            UIFont *font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightBold];
            CGFloat text = [number sizeWithAttributes:@{NSFontAttributeName:font}].width;
            size.width = ceil(WBWidth(size.width,text,15.333333));
        }
    }
    return size;
}

- (void)layoutSubviews {
    %orig;
    WBUpdate(self);
}
- (void)setBodyColor:(UIColor *)color {
    %orig;
    if (objc_getAssociatedObject(self, &faceKey)) [self setNeedsLayout];
}
%end
%end

%ctor {
    @autoreleasepool {
        barClass = NSClassFromString(@"_UIStatusBar");
        batteryClass = NSClassFromString(@"_UIBatteryView");
        if (barClass && batteryClass && NSClassFromString(@"_UIStatusBarBatteryItem") &&
            NSProcessInfo.processInfo.operatingSystemVersion.majorVersion == 16 &&
            ![NSBundle.mainBundle.bundlePath hasSuffix:@".appex"]) {
            batteries = [NSHashTable weakObjectsHashTable];
            isSpringBoard = [NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"];
            if (notify_register_check(WBStateName, &stateToken) != NOTIFY_STATUS_OK) stateToken = -1;
            WBRefresh();
            CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                &faceKey, WBSettingsChanged, WBChanged, NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
            %init(StatusBattery);
        }
    }
}
