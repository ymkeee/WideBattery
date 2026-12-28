#import "../BatteryArt.h"
#include <assert.h>
#include <stdio.h>
#import <QuartzCore/QuartzCore.h>

// Verify the same caps and baseline across a stock-sized and a narrow box.
int main(int argc, char **argv) {
    @autoreleasepool {
        assert(argc == 2);
        NSString *file = [NSString stringWithUTF8String:argv[1]];
        WBArtwork *art = [[WBArtwork alloc] initWithSource:nil];
        NSLog(@"source=%@ canvas=%@ scale=%g font=%@ terminal=%g",
              art.nativeShape ? @"UIKit" : @"measured",NSStringFromCGSize(art.silhouette.size),
              art.silhouette.scale,art.font,art.terminal);
        assert([UIImagePNGRepresentation(art.silhouette) writeToFile:
            [[file stringByDeletingLastPathComponent] stringByAppendingPathComponent:@"template.png"] atomically:YES]);
        NSArray *values = @[@"18",@"1800000",@"1000000000",@"-7284936274",@"+123456789012"];
        UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
        format.scale = 3;
        format.opaque = NO;
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc]
            initWithSize:CGSizeMake(160,160) format:format];
        UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
            for (NSUInteger i=0; i<values.count; i++) {
                NSString *text = values[i];
                CGSize size = [art sizeForText:text minimum:CGSizeMake(31,16)];
                assert(size.height == 16 && size.width <= 145);
                if (i==2) size.width = 86; // constrained 10-digit case
                CGRect rect = CGRectMake(149-size.width,8+32*i,size.width,16);
                [art drawText:text inRect:rect color:UIColor.whiteColor];
                printf("%s width %.1f pt\n",text.UTF8String,size.width);
            }
        }];
        assert([UIImagePNGRepresentation(image) writeToFile:file atomically:YES]);
        unsigned char alpha[480][480] = {0};
        CGContextRef mask = CGBitmapContextCreate(alpha,480,480,8,480,NULL,kCGImageAlphaOnly);
        assert(mask);
        CGContextDrawImage(mask,CGRectMake(0,0,480,480),image.CGImage);
        CGContextRelease(mask);
        int start=0,end=0,edge=0,origin=0;
        for (int i=0; i<5; i++) {
            int left=480,right=-1,top=480,bottom=-1;
            for (int y=i*96; y<(i+1)*96; ++y) {
                for (int x=0; x<480; ++x) {
                    if (alpha[y][x] < 60) continue;
                    left=MIN(left,x); right=MAX(right,x);
                    top=MIN(top,y); bottom=MAX(bottom,y);
                }
            }
            printf("Rendered %d x %d pixels, y=%d, right=%d\n",right-left+1,bottom-top+1,top-96*i,right);
            assert(bottom-top+1 >= 43 && bottom-top+1 <= 51);
            if (!i) {start=top; end=bottom; edge=right; origin=left;}
            assert(top-96*i==start && bottom-96*i==end && edge==right);
            for (int y=start; y<=end; ++y) {
                for (int x=0; x<24; ++x) {
                    assert(abs(alpha[y+i*96][left+x]-alpha[y][origin+x]) <= 3);
                    assert(abs(alpha[y+i*96][right-x]-alpha[y][edge-x]) <= 3);
                }
            }
        }

    }
    return 0;
}
