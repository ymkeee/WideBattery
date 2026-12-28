#define WBArtwork WBSettingsArtwork
#import "BatteryArt.h"
#import <Preferences/PSViewController.h>

@interface WBPreview : UIView
@property(nonatomic, strong) WBArtwork *art;
@property(nonatomic, copy) NSString *number;
@end
@implementation WBPreview
- (void)drawRect:(CGRect)rect {
    if (!self.number) return;
    CGSize size = [self.art sizeForText:self.number minimum:self.art.silhouette.size];
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextTranslateCTM(ctx, CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
    CGFloat zoom = MIN(3, (self.bounds.size.width-12)/MAX(size.width,1));
    CGContextScaleCTM(ctx, zoom, zoom);
    [self.art drawText:self.number inRect:CGRectMake(-size.width/2, -size.height/2, size.width, size.height) color:UIColor.whiteColor];
}
@end

@interface WBSettingsController : PSViewController <UITextFieldDelegate>
@property(nonatomic, strong) UISwitch *toggle;
@property(nonatomic, strong) UITextField *field;
@property(nonatomic, strong) UILabel *message;
@property(nonatomic, strong) WBPreview *preview;
@end

@implementation WBSettingsController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"WideBattery";
    self.view.backgroundColor = UIColor.systemGroupedBackgroundColor;
    NSDictionary *prefs = WBRead();
    _toggle = [UISwitch new];
    _toggle.on = [prefs[@"enabled"] boolValue];
    [_toggle addTarget:self action:@selector(save) forControlEvents:UIControlEventValueChanged];
    UILabel *label = [UILabel new];
    label.text = @"Свой заряд";
    _toggle.accessibilityLabel = label.text;
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[label, _toggle]];
    row.alignment = UIStackViewAlignmentCenter;

    _preview = [WBPreview new];
    _preview.art = [[WBArtwork alloc] initWithSource:nil];
    _preview.backgroundColor = UIColor.blackColor;
    _preview.layer.cornerRadius = 18;
    _preview.clipsToBounds = YES;
    _preview.contentMode = UIViewContentModeRedraw;
    [_preview.heightAnchor constraintEqualToConstant:94].active = YES;
    _field = [UITextField new];
    _field.borderStyle = UITextBorderStyleRoundedRect;
    _field.font = [UIFont monospacedDigitSystemFontOfSize:22 weight:UIFontWeightMedium];
    _field.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
    _field.returnKeyType = UIReturnKeyDone;
    _field.clearButtonMode = UITextFieldViewModeWhileEditing;
    _field.autocorrectionType = UITextAutocorrectionTypeNo;
    _field.smartDashesType = UITextSmartDashesTypeNo;
    _field.text = prefs[@"number"];
    _field.accessibilityLabel = @"Число в батарее";
    _field.delegate = self;
    [_field addTarget:self action:@selector(updatePreview) forControlEvents:UIControlEventEditingChanged];
    _message = [UILabel new];
    _message.numberOfLines = 0;
    _message.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    UIButton *apply = [UIButton buttonWithType:UIButtonTypeSystem];
    apply.configuration = UIButtonConfiguration.filledButtonConfiguration;
    [apply setTitle:@"Применить" forState:UIControlStateNormal];
    [apply addTarget:self action:@selector(save) forControlEvents:UIControlEventTouchUpInside];
    UILabel *note = [UILabel new];
    note.numberOfLines = 0;
    note.font = _message.font;
    note.textColor = UIColor.secondaryLabelColor;
    note.text = @"Пример увеличен для удобства. Реальный заряд можно проверить в разделе «Аккумулятор». Если число не обновилось, перезапустите приложение или сделайте респринг.";
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[row, _preview, _field, _message, apply, note]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 16;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    [self.view addSubview:scroll];
    [scroll addSubview:stack];
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    UILayoutGuide *area = scroll.contentLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:area.topAnchor constant:20],
        [stack.bottomAnchor constraintEqualToAnchor:area.bottomAnchor constant:-20],
        [stack.leadingAnchor constraintEqualToAnchor:area.leadingAnchor constant:20],
        [stack.trailingAnchor constraintEqualToAnchor:area.trailingAnchor constant:-20],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-40]
    ]];
    [self updatePreview];
}
- (void)updatePreview {
    BOOL valid = WBValidString(_field.text);
    _preview.number = valid ? _field.text : nil;
    [_preview setNeedsDisplay];
    _message.text = valid ? @"До 12 цифр. Можно поставить + или - в начале." : @"Введите от 1 до 12 цифр без пробелов. Например, -12488420.";
    _message.textColor = valid ? UIColor.secondaryLabelColor : UIColor.systemRedColor;
}
- (void)save {
    if (!WBValidString(_field.text)) {
        if (_toggle.on) {
            [_toggle setOn:[WBRead()[@"enabled"] boolValue] animated:YES];
            [self updatePreview];
            return;
        }
        _field.text = WBRead()[@"number"];
    }
    [_field resignFirstResponder];
    [self updatePreview];
    NSDictionary *prefs = @{@"enabled": @(_toggle.on), @"number": _field.text};
    CFPreferencesSetAppValue(CFSTR("display"), (__bridge CFDictionaryRef)prefs, WBDomain);
    if (!CFPreferencesAppSynchronize(WBDomain)) {
        _message.text = @"Не удалось сохранить настройки.";
        _message.textColor = UIColor.systemRedColor;
        return;
    }
    int token;
    if (notify_register_check(WBStateName, &token) == NOTIFY_STATUS_OK) {
        WBPublish(token, prefs);
        notify_cancel(token);
    }
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), WBChanged, NULL, NULL, YES);
    _message.text = _toggle.on ? @"Сохранено" : @"Включён системный индикатор";
}
- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self save];
    return YES;
}
@end
