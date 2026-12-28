"""Static contract checks. Optional argument: unmodified HelloKbAI-API directory."""
import json
import plistlib
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
name = 'WuqinHelloAPIKitRewrite'
meta = json.loads((root / 'tweak.json').read_text())
plist = plistlib.loads((root / (name + '.plist')).read_bytes())
control = dict(line.split(': ', 1) for line in (root / 'control').read_text().splitlines() if line)
files = {p.stem[len(name):]: p.read_text() for d in ('Headers','Hooks','Sources')
         for p in (root / d).glob(name + '*') if p.suffix in ('.h','.xm','.m') and p.stem != name + 'Config'}
all_code = '\n'.join(files.values()) + ''.join(p.read_text() for p in (root / 'Sources').glob(name + 'Config.*'))
shell, main, paths = files['Shell'], files['Main'], files['Paths']
screen, text, runtime = files['Screens'], files['Text'], files['Runtime']
count = 0

def check(ok, label):
    global count
    if not ok:
        raise SystemExit('FAIL: ' + label)
    count += 1
    print('  OK ' + label)

native, url, commands = files['Native'], files['URL'], files['Commands']
hosts = ['com.apple.springboard', 'com.apple.Preferences']
start = main.split('static void wuqin_helloapikitrewrite_start(void) {', 1)[1]
check(plist == {'Filter': {'Bundles': hosts}} and [meta['bundle']] + meta['additional_bundles'] == hosts and
      start.index('if ([host isEqualToString:@"com.apple.Preferences"])') < start.index('installCommands();') <
      start.index('if (![host isEqualToString:@"com.apple.springboard"])') <
      start.index('installURL();') < start.index('wuqin_helloapikitrewrite_observeShellLoad();') <
      start.index('wuqin_helloapikitrewrite_registerShellWhenReady())'),
      'Settings copies only; SpringBoard retries SHELLX registration after late bundle load')
check('NSBundleDidLoadNotification' in main and
      'if (!wuqin_helloapikitrewrite_shell()) return NO;' in main and
      'wuqin_helloapikitrewrite_removeShellObserver();' in main and
      'static const NSTimeInterval WuqinHelloAPIKitRewriteShellRetryDelays[] = {1, 2, 5, 12, 30};' in main and
      'WuqinHelloAPIKitRewriteShellRetryIndex++' in main and
      'wuqin_helloapikitrewrite_scheduleShellRetry();' in main,
      'bundle-event plus five bounded retries; stop after actual registration')
check(meta['package'] == control['Package'] and '@"' + control['Package'] + '"' in paths,
      'consistent independent package')
check({'com.iosdump.shellx','cn.zqbb.hello.keyboard.ai','firmware (>= 16.0)'} <=
      set(control['Depends'].split(', ')), 'unversioned plugin dependencies')
suffixes = re.findall(r'Domain @"([.][^"]+)"', paths)
check(len(suffixes) == 7 and set(suffixes) == {'.shellx.open','.shellx.text','.shellx.cjt','.toolbar.size',
      '.toolbar.describe','.toolbar.ocr','.toolbar.translate'}, 'seven unique namespaced identifiers')
check('dispatch_get_main_queue()' in main and 'dispatch_after' in main and
      'static const NSTimeInterval WuqinHelloAPIKitRewriteShellRetryDelays[] = {1, 2, 5, 12, 30};' in main and
      'removeObserver:' in main and '__block __weak id token' in main,
      'main-queue registration with bounded retry and observer cleanup')
legacy_items = shell.split('@interface WuqinHelloAPIKitRewriteItem : NSObject', 1)[1].split(
    '// CJT has its own concrete class', 1)[0].rstrip()
import hashlib
legacy_classes_unchanged = hashlib.sha256(legacy_items.encode()).hexdigest() == \
    '3ef9762ca4c78a9946ca91e977df58bb4b55cf6663e16da82e87622f79f04ffe'
registration = shell.split('BOOL wuqin_helloapikitrewrite_shell(void) {', 1)[1]
check(legacy_classes_unchanged and 'return @"Ntonia 长截图";' in shell and
      'registerEntries(manager, @[[WuqinHelloAPIKitRewriteItem new],\n                                                           [WuqinHelloAPIKitRewriteTextItem new]])' in registration and
      registration.index('registerEntries(manager, @[[WuqinHelloAPIKitRewriteItem new]') <
      registration.index('dispatch_async(dispatch_get_main_queue()') <
      registration.index('registerEntries(manager, @[[WuqinHelloAPIKitRewriteCJTItem new]])'),
      'preserve release-5.3.0-4 legacy menu classes and defer isolated CJT registration')

check('BOOL wuqin_helloapikitrewrite_registerEntries(' in native and
      'NSSet<NSString *> *finalIDs = wuqin_helloapikitrewrite_ids([manager plugins]);' in native and
      'if (![finalIDs containsObject:key]) return NO;' in native and
      '@selector(syncPluginsToSettings), "v"' in native,
      'manager reports ready only after bottom IDs are visible')
check('cn.zqbb.snapper3.plugin.ai.action.%d' in native and 'native ? 4u' in native and
      'i - bottom.count) + 1' in native and '@[@"TBPJTG", @"NYIBQT"]' in native and
      'mySnapperAction_] != slot' in native and '[key isEqual:[item pluginIdentifier]]' in native,
      'four native slots: exact ID, class allowlist and action read-back')
check('@selector(processImage:), "v@"' in native and ' processImage:' not in all_code and
      '@selector(shouldRegister), @encode(BOOL)' in native and '![item shouldRegister]' in native and
      '@selector(syncPluginsToSettings), "v"' in native, 'native handoff, registration gate and settings sync')
tap = shell.split('- (void)bottomPluginActionTapped {', 1)[1].split('\n}', 1)[0]
request = shell.split('void wuqin_helloapikitrewrite_requestScreenshot(void) {', 1)[1].split('\n}', 1)[0]
shot = shell.split('static void wuqin_helloapikitrewrite_screenshotOnMain(void) {', 1)[1].split('\n}', 1)[0]
text_timer = shell.split('static void wuqin_helloapikitrewrite_scheduleText(void) {', 1)[1].split('\n}', 1)[0]
check(shell.count('wuqin_helloapikitrewrite_acceptTap(') == 1 and shell.count('static double nextTap;') == 1 and
      shell.count('if (!wuqin_helloapikitrewrite_beginAction()) return;') == 2 and
      'isProtectedDataAvailable &&' in shell and 'if (!UIApplication.sharedApplication.isProtectedDataAvailable)' in shell,
      'shared protected-data and tap guard; recheck delayed actions')
route = url.split('static BOOL wuqin_helloapikitrewrite_route(id url) {', 1)[1].split('\n}', 1)[0]
check(route.count('wuqin_helloapikitrewrite_requestScreenshot();') == 1 and
      'else wuqin_helloapikitrewrite_requestScreenshot();' in tap and 'dispatch_' not in tap + route,
      'URL and SHELLX call the same screenshot entry directly')
check('if (NSThread.isMainThread) { wuqin_helloapikitrewrite_screenshotOnMain();' in ' '.join(request.split()) and
      request.count('dispatch_async(dispatch_get_main_queue(),') == 1 and request.count('screenshotOnMain();') == 2 and
      'dispatch_' not in shot.split('notify_post(', 1)[0] and
      shot.index('beginAction()') < shot.index('notify_post(') < shot.index('toolbar();'),
      'main thread posts inline before toolbar; one hop off-main')
check('scheduleText();' in tap and 'scheduleText' not in request + shot + url and
      shell.count('dispatch_after(') == text_timer.count('dispatch_after(') == 1 and
      '350 * NSEC_PER_MSEC' in text_timer and 'wuqin_helloapikitrewrite_text();' in text_timer and
      'screenshot' not in text_timer.lower() and 'notify_post(' not in text_timer,
      'only the text panel retains the transition delay')
cjt = shell.split('void wuqin_helloapikitrewrite_openCJT(void) {', 1)[1].split('\n}', 1)[0]
check('FOUNDATION_EXPORT void wuqin_helloapikitrewrite_openCJT(void);' in all_code and
      'wuqin_helloapikitrewrite_acceptTap(' not in cjt and 'static double nextTap;' not in cjt and
      'wuqin_helloapikitrewrite_matches(app, selector, "v@@?")' in cjt and
      '[app openURL:url options:@{} completionHandler:' in cjt and
      'WuqinHelloAPIKitRewriteCJTURLString "ntonia://cjt"' in files['Rules'] and
      'isProtectedDataAvailable' in cjt and
      cjt.index('isProtectedDataAvailable') < cjt.index('[app openURL:url options:@{} completionHandler:'),
      'CJT opens exact URL immediately without a tap cooldown')

check(not re.search(r'%hook|%new|class_addProtocol|class_replaceMethod|method_exchangeImplementations|Snapper3Plugin|@"translate"', all_code)
      and all_code.count('MSHookMessageEx(') == url.count('MSHookMessageEx(') + commands.count('MSHookMessageEx(') == 6,
      'hooks limited to URL and copy sheet, no replacement of native translation')
check('@"applicationOpenURL:"' in url and '@"applicationOpenURL:publicURLsOnly:"' in url and
      all('"' + sig + '"' in url for sig in ('B@', 'v@', 'B@B', 'v@B')) and
      url.count('publicOnly);') == 2 and 'matchesURL(bytes.bytes, bytes.length)' in url and
      'requestScreenshot();' in url and 'requestScreenshot(void) {' in shell and 'notify_post(' not in url,
      'two ABI-guarded URL routes, public flag passed through and shared screenshot post')
check('@"SSAreaSettingsController"' in commands and '@"showURLSchemes"' in commands and
      '@"调用指令"' in commands and 'hasSuffix:url' in commands and
      'UIAlertActionStyleCancel' in commands and 'NSBundleDidLoadNotification' in commands and
      'removeObserver:' in commands and 'openURL' not in commands and 'requestScreenshot' not in commands and
      commands.count('UIPasteboard.generalPasteboard.string = url;') == 1 and
      commands.count('wuqin_helloapikitrewrite_command(sheet, owner,') == 2 and
      commands.count('OriginalAdd(sheet, cmd, hello)') == 1 and
      commands.count('OriginalAdd(sheet, cmd, longScreenshot)') == 1 and
      commands.index('OriginalAdd(sheet, cmd, hello)') < commands.index('OriginalAdd(sheet, cmd, longScreenshot)') <
      commands.index('OriginalAdd(sheet, cmd, action)'),
      'copy-only Hello and Ntonia long screenshot rows; preserve cancel and avoid duplicate commands')
topic = 'cn.zqbb.hello.keyboard.ai.screenshot.notif'
check(topic in paths and all_code.count('notify_post(') == 1 and 'status != NOTIFY_STATUS_OK' in shell,
      'one notification call site; only error feedback')
check('NSClassFromString(@"HelloKbAIScreenshotButtons")' in screen and
      '"B@@@Q?"' in screen and 'locations:WuqinHelloAPIKitRewriteBoth' in screen and
      'if (accepted) registered |=' in screen, 'runtime toolbar, verified signature and accepted actions')
check('UIAlertActionStyleCancel' in screen and screen.index('发送图片') < screen.index('[kb sendImageToAI:') and
      screen.count('[kb sendImageToAI:') == 1 and 'isProtectedDataAvailable' in screen,
      'image call in user-confirmation path')
check('UISceneActivationStateForegroundActive' in files['Host'] and
      'isProtectedDataAvailable' in files['Host'] and 'makeKeyAndVisible' not in all_code,
      'foreground presentation; no overlay window')
check('UIPasteControl' in text and 'editor.isSecureTextEntry' in text and 'editor.markedTextRange' in text
      and 'actionIndex:1]' in text and 'UIMenuElementAttributesDisabled' in text,
      'user-driven paste, text guards and preset chooser')
check(all_code.count('UIPasteboard') == 3 and all_code.count('UIPasteboard.generalPasteboard.string = ') == 3
      and 'UIPasteboard' not in main + shell + runtime + native + url,
      'only explicit text, dimensions and command writes; no clipboard read')
check('NSClassFromString(@"UIKeyboardImpl")' in runtime and 'method_getArgumentType(' in runtime and
      'method_getReturnType(' in runtime and 'wuqin_helloapikitrewrite_matches(kb,' in runtime,
      'keyboard lookup, encoding check and instance recheck')
check(not re.search(r'NSURLSession|NSURLConnection|dlopen\(|CFPreferences|NSUserDefaults|writeToFile:', all_code),
      'no direct HTTP, library loader or preferences storage')
if len(sys.argv) == 2:
    api = Path(sys.argv[1])
    toolbar = (api / 'include/HelloKbAIScreenshotButtons.h').read_text()
    keyboard = (api / 'include/UIKeyboardImpl+HelloKbAI.h').read_text()
    readme = (api / 'README.md').read_text()
    check(topic in (api / 'examples/OpenScreenshot.m').read_text(), 'upstream screenshot topic')
    check('NS_OPTIONS(NSUInteger' in toolbar and '(BOOL)registerButtonWithIdentifier:' in toolbar and
          '1 << 0' in toolbar and '1 << 1' in toolbar, 'upstream toolbar declaration and location bits')
    for sel in re.findall(r'- \(void\)([^;]+);', keyboard):
        labels = ''.join(re.findall(r'(\w+:)', sel))
        check('@selector(' + labels + ')' in runtime, 'upstream selector ' + labels)
    check('| 1 | 弹出预设选择菜单' in readme, 'upstream preset menu index')
print('PASS: %d static contract checks' % count)
