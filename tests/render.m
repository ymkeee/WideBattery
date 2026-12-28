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
        NSData *png = UIImagePNGRepresentation(image);
        assert([png writeToFile:[NSString stringWithUTF8String:argv[1]] atomically:YES]);
    }
    return 0;
}
