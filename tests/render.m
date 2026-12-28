#import "../Shared.h"
#include <assert.h>
#include <stdio.h>

// Run the production UIKit renderer without SpringBoard or a jailbreak.
int main(int argc, char **argv) {
    @autoreleasepool {
        assert(argc == 2);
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
