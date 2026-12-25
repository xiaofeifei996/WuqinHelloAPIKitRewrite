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

check(plist == {'Filter': {'Bundles':['com.apple.springboard']}} and
      '@"com.apple.springboard"' in main, 'SpringBoard only: plist and entry point')
check(meta['package'] == control['Package'] and '@"' + control['Package'] + '"' in paths,
      'consistent independent package')
check({'com.iosdump.shellx','cn.zqbb.hello.keyboard.ai','firmware (>= 16.0)'} <=
      set(control['Depends'].split(', ')), 'unversioned plugin dependencies')
suffixes = re.findall(r'Domain @"([.][^"]+)"', paths)
check(len(suffixes) == 6 and set(suffixes) == {'.shellx.open','.shellx.text','.toolbar.size',
      '.toolbar.describe','.toolbar.ocr','.toolbar.translate'}, 'six unique namespaced identifiers')
check('dispatch_get_main_queue()' in main and 'dispatch_after' not in main and
      'removeObserver:' in main and '__block __weak id token' in main,
      'launch observer cleanup and no timer polling')
check('Hello 截图' in shell and 'Hello 文本' in shell and
      'registerPlugin:item' in shell and shell.count('[manager plugins]') >= 2,
      'two entries; SHELLX registration read-back')
check(shell.count('wuqin_helloapikitrewrite_acceptTap(') == 1 and shell.count('dispatch_after(') == 1 and
      shell.index('wuqin_helloapikitrewrite_acceptTap(') < shell.index('dispatch_after(') and
      '350 * NSEC_PER_MSEC' in shell and 'isProtectedDataAvailable' in shell,
      'one tap guard before delayed routing, protected-data check')
check(not re.search(r'%hook|%new|class_addProtocol|class_replaceMethod|method_exchangeImplementations|MSHook|Snapper3Plugin|@"translate"', all_code),
      'no native translation replacement, protocol injection or swizzling')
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
check(all_code.count('UIPasteboard') == 2 and all_code.count('UIPasteboard.generalPasteboard.string = ') == 2
      and 'UIPasteboard' not in main + shell + runtime, 'only two explicit clipboard writes; no launch read')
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
