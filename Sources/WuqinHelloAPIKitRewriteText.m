#import "WuqinHelloAPIKitRewriteConfig.h"
#import "WuqinHelloAPIKitRewritePreferences.h"

// Local copy is the only action with a NULL selector. Preserve original whitespace.
static void wuqin_helloapikitrewrite_process(UIViewController *panel, UITextView *editor, SEL selector) {
    if (!panel.viewIfLoaded.window || panel.isBeingDismissed || editor.markedTextRange ||
        editor.isSecureTextEntry || !UIApplication.sharedApplication.isProtectedDataAvailable) return;
    NSString *source = [editor.text copy];
    if (![source stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length) {
        wuqin_helloapikitrewrite_notice(@"请先输入或粘贴文本。");
        return;
    }
    if (!selector) {
        UIPasteboard.generalPasteboard.string = source;
        [panel dismissViewControllerAnimated:YES completion:nil];
        return;
    }
    if (!wuqin_helloapikitrewrite_keyboard(selector)) {
        wuqin_helloapikitrewrite_notice(@"当前进程没有可用的 Hello 接口，文本仍保留在这里。");
        return;
    }
    [editor resignFirstResponder];
    [panel dismissViewControllerAnimated:YES completion:^{
        if (!UIApplication.sharedApplication.isProtectedDataAvailable) return;
        id<WuqinHelloAPIKitRewriteKeyboard> kb = wuqin_helloapikitrewrite_keyboard(selector);
        if (!kb) {
            wuqin_helloapikitrewrite_notice(@"Hello 接口不可用，未提交文本。");
            return;
        }
        @try {
            if (selector == @selector(sendTextToAI:prompt:)) {
                [kb sendTextToAI:source prompt:WuqinHelloAPIKitRewriteTextPrompt];
            } else if (selector == @selector(showTokenSelectionPopup:)) {
                [kb showTokenSelectionPopup:source];
            } else if (selector == @selector(performCopyTokenActionWithText:actionIndex:)) {
                [kb performCopyTokenActionWithText:source actionIndex:1];
            }
        } @catch (NSException *error) {
            NSLog(@"[WuqinHelloAPIKitRewrite] Text call stopped (%@)", error.name);
            wuqin_helloapikitrewrite_notice(@"Hello 调用出现异常，未自动重试。");
        }
    }];
}

static UIAction *wuqin_helloapikitrewrite_choice(NSString *title, NSString *symbol, SEL selector,
                                                UIViewController *panel, UITextView *editor) {
    __weak UIViewController *owner = panel;
    __weak UITextView *field = editor;
    UIAction *action = [UIAction actionWithTitle:title image:[UIImage systemImageNamed:symbol]
        identifier:nil handler:^(UIAction *sender) {
            (void)sender;
            wuqin_helloapikitrewrite_process(owner, field, selector);
        }];
    if (selector && !wuqin_helloapikitrewrite_supports(selector)) action.attributes = UIMenuElementAttributesDisabled;
    return action;
}

void wuqin_helloapikitrewrite_text(void) {
    static __weak UIViewController *visible;
    if (visible) return;
    UIViewController *host = wuqin_helloapikitrewrite_presenter();
    if (!host) return;
    UIViewController *panel = [UIViewController new];
    visible = panel;
    panel.modalPresentationStyle = UIModalPresentationPageSheet;
    panel.sheetPresentationController.prefersGrabberVisible = YES;
    panel.view.backgroundColor = UIColor.systemBackgroundColor;

    UILabel *title = [UILabel new];
    title.text = @"Hello 文本";
    title.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle2];
    title.adjustsFontForContentSizeCategory = YES;
    __weak UIViewController *owner = panel;
    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    [close setTitle:@"取消" forState:UIControlStateNormal];
    [close addAction:[UIAction actionWithHandler:^(UIAction *sender) {
        (void)sender;
        [owner dismissViewControllerAnimated:YES completion:nil];
    }] forControlEvents:UIControlEventTouchUpInside];
    UIStackView *top = [[UIStackView alloc] initWithArrangedSubviews:@[title, close]];
    top.alignment = UIStackViewAlignmentCenter;

    UILabel *hint = [UILabel new];
    hint.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    hint.textColor = UIColor.secondaryLabelColor;
    hint.numberOfLines = 0;
    hint.text = @"输入或粘贴后再选择操作。AI 翻译会把全文交给 Hello 配置的服务。灰色项表示当前进程没有对应接口。";
    UITextView *editor = [UITextView new];
    editor.accessibilityLabel = @"待处理文本";
    editor.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    editor.adjustsFontForContentSizeCategory = YES;
    editor.backgroundColor = UIColor.secondarySystemBackgroundColor;
    editor.textContainerInset = UIEdgeInsetsMake(12, 8, 12, 8);
    editor.layer.cornerRadius = 12;
    editor.allowsEditingTextAttributes = NO;
    UIPasteControl *paste = [[UIPasteControl alloc] initWithConfiguration:[UIPasteControlConfiguration new]];
    paste.target = editor;

    UIButton *choose = [UIButton buttonWithType:UIButtonTypeSystem];
    UIButtonConfiguration *style = [UIButtonConfiguration filledButtonConfiguration];
    style.title = @"选择操作";
    style.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
    choose.configuration = style;
    choose.showsMenuAsPrimaryAction = YES;
    choose.menu = [UIMenu menuWithChildren:@[
        wuqin_helloapikitrewrite_choice(@"AI 翻译成中文", @"globe", @selector(sendTextToAI:prompt:), panel, editor),
        wuqin_helloapikitrewrite_choice(@"分词", @"text.word.spacing", @selector(showTokenSelectionPopup:), panel, editor),
        wuqin_helloapikitrewrite_choice(@"选择 Hello 预设", @"list.bullet", @selector(performCopyTokenActionWithText:actionIndex:), panel, editor),
        wuqin_helloapikitrewrite_choice(@"仅复制全文", @"doc.on.doc", NULL, panel, editor)
    ]];
    UIStackView *bottom = [[UIStackView alloc] initWithArrangedSubviews:@[paste, choose]];
    bottom.distribution = UIStackViewDistributionFillEqually;
    bottom.spacing = 12;
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[top, hint, editor, bottom]];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 12;
    [panel.view addSubview:stack];
    UILayoutGuide *guide = panel.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:guide.topAnchor constant:22],
        [stack.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor constant:18],
        [stack.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor constant:-18],
        [stack.bottomAnchor constraintEqualToAnchor:panel.view.keyboardLayoutGuide.topAnchor constant:-12],
        [bottom.heightAnchor constraintEqualToConstant:46]
    ]];
    [host presentViewController:panel animated:YES completion:nil];
}
