#pragma once
#import "Shared.h"
#import <QuartzCore/QuartzCore.h>

// Only the detached UIKit sample receives color and charge overrides.
@protocol WBBatterySample <NSObject>
@property(nonatomic) BOOL showsPercentage;
@property(nonatomic) CGFloat chargePercent;
@property(nonatomic) long long iconSize;
@property(nonatomic) long long sizeCategory;
@property(nonatomic) BOOL rounded;
@property(nonatomic, copy) UIColor *bodyColor, *fillColor, *pinColor;
@property(nonatomic) CGFloat bodyColorAlpha;
@property(nonatomic, readonly) UILabel *percentageLabel;
- (CGFloat)_outsideCornerRadiusForTraitCollection:(UITraitCollection *)traits;
@end

typedef UIView<WBBatterySample> WBSampleView;

@interface WBArtwork : NSObject
@property(nonatomic, strong) UIImage *silhouette;
@property(nonatomic, strong) UIFont *font;
@property(nonatomic) CGFloat terminal;
@property(nonatomic) BOOL nativeShape;
@property(nonatomic) CGFloat radius;
- (instancetype)initWithSource:(UIView *)source;
- (CGSize)sizeForText:(NSString *)text minimum:(CGSize)minimum;
- (void)drawText:(NSString *)text inRect:(CGRect)rect color:(UIColor *)ink;
@end

@implementation WBArtwork
// Copy only the alpha of the blank battery. No status bar contents, wallpaper,
// real charge data or screen captures are read or stored.
- (BOOL)acceptSilhouette:(UIImage *)image {
    size_t w = CGImageGetWidth(image.CGImage), h = CGImageGetHeight(image.CGImage);
    if (!w || !h || w > 256 || h > 128) return NO;
    unsigned char *alpha = calloc(w*h, 1);
    if (!alpha) return NO;
    CGContextRef ctx = CGBitmapContextCreate(alpha, w, h, 8, w, NULL, kCGImageAlphaOnly);
    if (!ctx) { free(alpha); return NO; }
    CGContextDrawImage(ctx, CGRectMake(0,0,w,h), image.CGImage);
    CGContextRelease(ctx);
    size_t first=h, last=0;
    for (size_t y=0; y<h; y++) {
        if (alpha[y*w+w/2] > 45) {
            first = MIN(first,y);
            last = y;
        }
    }
    // Reject empty, outlined or inward-inset samples. On the 14 Pro Max
    // the outer silhouette covers ~15 pt, including the perimeter.
    CGFloat height = ((CGFloat)last + 1 - first) / image.scale;
    unsigned char *middle = alpha + (h/2)*w;
    size_t edge = w/2;
    while (edge<w && middle[edge] > 160) ++edge;
    BOOL valid = height >= 14.5 && height <= 16.5 && edge > w*0.78 && edge<w;
    if (valid) _terminal = (w-edge)/image.scale;
    free(alpha);
    if (valid) _silhouette = image;
    return valid;
}

- (instancetype)initWithSource:(UIView *)source {
    if (!(self = [super init])) return nil;
    _terminal = 2.5;
    _radius = 5.2;
    _font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightBold];
    CGFloat scale = source.window.screen.scale ?: UIScreen.mainScreen.scale;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = scale;
    format.opaque = NO;
    WBSampleView *live = (WBSampleView *)source;
    WBSampleView *sample = [[NSClassFromString(@"_UIBatteryView") alloc] initWithFrame:CGRectZero];
    if ([sample respondsToSelector:@selector(setShowsPercentage:)] &&
        [sample respondsToSelector:@selector(setChargePercent:)] &&
        [sample respondsToSelector:@selector(setBodyColor:)] &&
        [sample respondsToSelector:@selector(setFillColor:)] &&
        [sample respondsToSelector:@selector(setPinColor:)]) {
        if ([live respondsToSelector:@selector(sizeCategory)] && [sample respondsToSelector:@selector(setSizeCategory:)])
            sample.sizeCategory = live.sizeCategory;
        if ([live respondsToSelector:@selector(iconSize)] && [sample respondsToSelector:@selector(setIconSize:)])
            sample.iconSize = live.iconSize;
        if ([sample respondsToSelector:@selector(setRounded:)])
            sample.rounded = [live respondsToSelector:@selector(rounded)] ? live.rounded : YES;
        sample.showsPercentage = YES;
        sample.chargePercent = 0.18;
        sample.bodyColor = sample.fillColor = sample.pinColor = UIColor.whiteColor;
        CGSize s = sample.intrinsicContentSize;
        if (s.width >= 24 && s.width <= 38 && s.height >= 12 && s.height <= 24) {
            sample.frame = (CGRect){CGPointZero,s};
            [sample setNeedsLayout];
            [sample layoutIfNeeded];
            if ([sample respondsToSelector:@selector(percentageLabel)]) {
                UIFont *font = sample.percentageLabel.font;
                if (font.pointSize >= 11.5 && font.pointSize <= 14) _font = font;
            }
            if ([sample respondsToSelector:@selector(_outsideCornerRadiusForTraitCollection:)]) {
                CGFloat radius = [sample _outsideCornerRadiusForTraitCollection:sample.traitCollection];
                if (radius >= 4.9 && radius <= 5.5) _radius = radius;
            }
            sample.chargePercent = 1;
            if ([sample respondsToSelector:@selector(setBodyColorAlpha:)]) sample.bodyColorAlpha = 1;
            [sample setNeedsLayout];
            [sample layoutIfNeeded];
            if ([sample respondsToSelector:@selector(percentageLabel)]) sample.percentageLabel.hidden = YES;
            UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:s format:format];
            UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
                [sample.layer renderInContext:ctx.CGContext];
            }];
            _nativeShape = [self acceptSilhouette:image];
        }
    }
    if (!_nativeShape) {
        // Measured outer dimensions for the iOS 16 percentage indicator.
        // Keep this fallback independent of the text and inner body rect.
        CGSize size = CGSizeMake(31, round(15.333333*scale)/scale);
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:size format:format];
        _silhouette = [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
            CGRect body = CGRectMake(0,0,size.width-self.terminal,size.height);
            [UIColor.whiteColor setFill];
            [[UIBezierPath bezierPathWithRoundedRect:body cornerRadius:self.radius] fill];
            CGFloat x = size.width-1.6, y = size.height/2;
            UIBezierPath *pin = [UIBezierPath bezierPath];
            [pin moveToPoint:CGPointMake(x,y-2.5)];
            [pin addCurveToPoint:CGPointMake(x,y+2.5) controlPoint1:CGPointMake(x+2.1,y-1.8)
                   controlPoint2:CGPointMake(x+2.1,y+1.8)];
            [pin closePath];
            [[UIColor.whiteColor colorWithAlphaComponent:0.45] setFill];
            [pin fill];
        }];
    }
    return self;
}

- (CGSize)sizeForText:(NSString *)text minimum:(CGSize)minimum {
    CGFloat width = [text sizeWithAttributes:@{NSFontAttributeName:self.font}].width;
    CGFloat native = MAX(minimum.width,self.silhouette.size.width);
    minimum.width = ceil(WBWidth(native,width,15.333333));
    return minimum;
}

- (void)drawText:(NSString *)text inRect:(CGRect)rect color:(UIColor *)ink {
    if (rect.size.width < 12 || !text.length) return;
    UIImage *blank = self.silhouette;
    CGFloat scale = blank.scale;
    CGFloat left = floor(blank.size.width/2);
    CGFloat right = blank.size.width - left - 1;
    // Stretch a single point in the solid middle. The original ends and
    // terminal stay at 1:1, including the native antialiased boundary.
    UIImage *tinted = [blank imageWithTintColor:ink renderingMode:UIImageRenderingModeAlwaysOriginal];
    UIImage *strip = [tinted resizableImageWithCapInsets:UIEdgeInsetsMake(0,left,0,right)
                                           resizingMode:UIImageResizingModeStretch];
    CGFloat w = MAX(rect.size.width,blank.size.width);
    CGRect frame = CGRectMake(CGRectGetMaxX(rect)-w,
        round((CGRectGetMidY(rect)-blank.size.height/2)*scale)/scale,w,blank.size.height);
    [strip drawInRect:frame];
    CGRect body = frame;
    body.size.width -= self.terminal;
    CGFloat r=1,g=1,b=1;
    [ink getRed:&r green:&g blue:&b alpha:NULL];
    UIColor *contrast = (0.299*r+0.587*g+0.114*b > 0.55) ? UIColor.blackColor : UIColor.whiteColor;
    NSDictionary *attrs = @{NSFontAttributeName:self.font,NSForegroundColorAttributeName:contrast};
    CGSize size = [text sizeWithAttributes:attrs];
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSaveGState(ctx);
    CGContextTranslateCTM(ctx,CGRectGetMidX(body),CGRectGetMidY(body));
    CGContextScaleCTM(ctx,MIN(1,MAX(1,body.size.width-7)/MAX(1,size.width)),1);
    [text drawAtPoint:CGPointMake(-size.width/2,self.font.capHeight/2-self.font.ascender) withAttributes:attrs];
    CGContextRestoreGState(ctx);
}
@end
