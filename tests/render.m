#import "../Shared.h"
#include <assert.h>
#include <stdio.h>
#import <QuartzCore/QuartzCore.h>

@interface WBProbe : UIView
@property(nonatomic) BOOL showsPercentage;
@property(nonatomic) CGFloat chargePercent;
@property(nonatomic) long long iconSize;
@property(nonatomic) long long sizeCategory;
@property(nonatomic) BOOL rounded;
@property(nonatomic, strong) UIColor *bodyColor, *fillColor, *pinColor;
@property(nonatomic, strong) UILabel *percentageLabel;
- (CGRect)_bodyRectForTraitCollection:(UITraitCollection *)traits;
@end

static void inspect(NSString *directory) {
    Class cls = NSClassFromString(@"_UIBatteryView");
    if (!cls) return;
    for (int i=0; i<4; i++) {
        WBProbe *p = [[cls alloc] initWithFrame:CGRectZero];
        if (i && [p respondsToSelector:@selector(setIconSize:)]) p.iconSize = i-1;
        if ([p respondsToSelector:@selector(setShowsPercentage:)]) p.showsPercentage = YES;
        p.chargePercent = 0.18;
        p.bodyColor = UIColor.whiteColor;
        p.fillColor = UIColor.yellowColor;
        p.pinColor = UIColor.whiteColor;
        CGSize size = p.intrinsicContentSize;
        NSLog(@"probe %d size %@",i,NSStringFromCGSize(size));
        if (size.width < 5 || size.height < 5 || size.width > 80 || size.height > 60) continue;
        p.frame = (CGRect){CGPointZero,size};
        [p setNeedsLayout];
        [p layoutIfNeeded];
        if ([p respondsToSelector:@selector(_bodyRectForTraitCollection:)])
            NSLog(@"body %@",NSStringFromCGRect([p _bodyRectForTraitCollection:p.traitCollection]));
        if ([p respondsToSelector:@selector(percentageLabel)]) NSLog(@"font %@ label %@",p.percentageLabel.font,p.percentageLabel);
        for (CALayer *layer in p.layer.sublayers) NSLog(@"layer %@",layer);
        UIGraphicsImageRendererFormat *f = [UIGraphicsImageRendererFormat defaultFormat];
        f.scale=3;
        UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:size format:f];
        UIImage *im = [r imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
            [p.layer renderInContext:ctx.CGContext];
        }];
        [UIImagePNGRepresentation(im) writeToFile:[directory stringByAppendingPathComponent:[NSString stringWithFormat:@"probe%d.png",i]] atomically:YES];
    }
}

// Run the production UIKit renderer without SpringBoard or a jailbreak.
int main(int argc, char **argv) {
    @autoreleasepool {
        assert(argc == 2);
        inspect([[NSString stringWithUTF8String:argv[1]] stringByDeletingLastPathComponent]);
        NSArray *values = @[@"76", @"-12488420", @"-7284936274", @"+123456789012"];
        UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
        format.scale = 3;
        format.opaque = NO;
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc]
            initWithSize:CGSizeMake(150, 128) format:format];
        UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
            CGFloat lastWidth = 0;
            for (NSUInteger i=0; i<values.count; i++) {
                NSString *text = values[i];
                CGSize size = WBPreferredSize(text, CGSizeMake(27, 16), 13);
                assert(size.height == 16 && size.width > lastWidth);
                assert(size.width <= 130);
                lastWidth = size.width;
                CGRect rect = CGRectMake(139 - size.width, 9 + 32*i, size.width, 13);
                WBDraw(text, rect, UIColor.whiteColor);
                printf("%s %.1f x %.1f pt\n", text.UTF8String, size.width, rect.size.height);
            }
        }];
        // Inspect the actual coverage, independent of the requested frames.
        // Every row must span 13 pt at 3x, with the terminal on the right.
        unsigned char alpha[384][450] = {0};
        CGContextRef mask = CGBitmapContextCreate(alpha, 450, 384, 8, 450, NULL, kCGImageAlphaOnly);
        assert(mask);
        CGContextDrawImage(mask, CGRectMake(0, 0, 450, 384), image.CGImage);
        CGContextRelease(mask);
        int previous = 0;
        for (int i=0; i<4; i++) {
            int left=450, right=-1, top=384, bottom=-1;
            for (int y=i*96; y<(i+1)*96; ++y) {
                for (int x=0; x<450; ++x) {
                    if (alpha[y][x] < 60) continue;
                    left=MIN(left, x); right=MAX(right, x);
                    top=MIN(top, y); bottom=MAX(bottom, y);
                }
            }
            printf("Rendered %d x %d pixels\n", right-left+1, bottom-top+1);
            assert(bottom-top+1 == 39 && right-left+1 > previous);
            previous = right-left+1;
        }
        NSData *png = UIImagePNGRepresentation(image);
        assert([png writeToFile:[NSString stringWithUTF8String:argv[1]] atomically:YES]);
    }
    return 0;
}
