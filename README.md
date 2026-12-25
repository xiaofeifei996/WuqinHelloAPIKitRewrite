# Hello API 工具箱 · 5.2.0

这是从空目录建立的独立 SHELLX 扩展，包名 `com.wuqin.helloapikitrewrite`，只加载在 `com.apple.springboard`。它不替换 SHELLX 内置的「翻译」，也不包含旧桥接插件的功能或二进制。

## 获取 RootHide 测试包

打开 [GitHub Actions](https://github.com/xiaofeifei996/WuqinHelloAPIKitRewrite/actions/workflows/build.yml)，选择成功的构建，在 **Artifacts** 中下载 `WuqinHelloAPIKitRewrite-5.2.0-运行号-RootHide-arm64e`。解压后 `packages/` 是安装包，`reports/` 是这次构建的检查记录。每次推送到 `main` 自动运行，也可以手动触发。**只构建单架构 RootHide arm64e；不自动安装，未做真机验收。**

[早期本地验证记录](evidence/README.md) 只描述 Alpine / LLD 19 环境，该链接器的错误架构输出已被拒绝。GitHub Actions 在 macOS 上使用 Xcode 和 RootHide Theos 重新编译，从最终 DEB 中检查插件安装路径、架构、版本、依赖和 SpringBoard 过滤范围。

## 两个入口

| SHELLX 入口 | 使用方式 |
| --- | --- |
| Hello 截图 | 点击后让 SHELLX 先收起界面，约 350 ms 后向 Hello 发起一次截图请求。两入口共用 450 ms 防连点。判断请求是否真正生效，要看 Hello 的截图界面是否出现。 |
| Hello 文本 | 输入或主动粘贴，点「选择操作」：AI 翻译成中文、分词、选择 Hello 预设、仅复制全文。灰色项表示当前进程缺少对应接口。 |

另外，在 Hello 的全屏和选区截图工具栏中，扩展按接口可用性申请注册「复制像素尺寸」「AI 看图」「AI 图片取字」「AI 图片翻译」。它们不是另外四个 SHELLX 入口。复制尺寸不发送图片；AI 项需在确认框中点「发送图片」。

### 数据和兼容性

- 启动不读取剪贴板。主动复制会覆盖系统剪贴板。文本 AI 翻译会把编辑框全文交给 Hello；图片 AI 操作会把截图交给 Hello。模型、服务地址、授权和预设由 Hello 管理。请勿使用含有敏感信息的测试内容。
- 扩展只调用当前进程中存在且方法签名匹配的接口。键盘进程有接口不代表 SpringBoard 也有。缺少接口时，不通过旧桥接或直接网络请求代发。
- `notify_post` 成功只说明系统接受通知，不能证明界面已出现。截图请求与「Hello 工具栏注册」及「AI 接口可用」是三个独立环节。
- iOS 16.0 起，需要兼容的插件加载环境、SHELLX 和 HelloKbAI。依赖未锁定第三方插件版本，不代表所有版本均已验证。

## 构建和复测

在解压后的 `HelloAPIKit-Rewrite` 目录运行：

```sh
# 只需 C11 编译器、Python 3 和 sh；不需要 iOS SDK
sh tests/run.sh

# 可选：额外核对上游公开头文件和通知示例
sh tests/run.sh /path/to/HelloKbAI-API
```

比对参考：[HelloKbAI-API，0cc74da](https://github.com/w2599/HelloKbAI-API/tree/0cc74dadd9fb721a703dd606befd4ff3bb8c079f)。上游代码和 SDK 不随包分发。

### RootHide 构建目标

在配好 **RootHide 版 Theos**、对应库、Logos、签名工具、Python 3、iPhoneOS16.5.sdk 和真正支持 arm64e 的编译器/链接器的环境中，从源文件重编。建议用 macOS + Xcode，不要复用本地诊断目标文件。

```sh
export THEOS=/path/to/roothide-theos
sh build.sh roothide
```

不传参数默认构建 rootless，**不是** RootHide。`rootful` 和 `rootless` 配置成 arm64 + arm64e；`roothide` 仅 arm64e。构建脚本不执行安装或重启。RootHide 封包前，`Makefile` 调用 `tests/check_macho.py` 检查暂存目录中唯一的目标动态库。普通 arm64、多架构文件、缺少动态库标识或签名容器都不能通过该检查。检查不验证签名信任链，也不能代替包内路径与真机加载验证。

如果成功生成 DEB，还要核对最终包，而非只看源目录的 `control` 模板：

```sh
# 用实际生成的路径替换下面的示例
pkg=/path/to/result.deb
dpkg-deb -f "$pkg" Package Version Architecture Depends
dpkg-deb -c "$pkg"
out=$(mktemp -d)
dpkg-deb -x "$pkg" "$out"
python3 tests/check_macho.py arm64e dylib --stage "$out"
```

预期包名 `com.wuqin.helloapikitrewrite`、架构 `iphoneos-arm64e`，并核对 RootHide 安装布局、rpath、SpringBoard 过滤 plist、签名和依赖。若架构不符，应更换工具链，不能靠修改文件名或包标签修复。

## 首次真机验收清单（尚未执行）

1. 两个 SHELLX 入口各出现一次，原生「翻译」名称与行为保持不变。
2. 单击截图确认 Hello 界面确实出现；快速双击不重复打开。若未出现，分开核对 Hello 自身截图功能、通知接收和工具栏加载。
3. 在全屏及选区用无敏感信息的测试图片，分别检查复制尺寸与实际像素是否一致；取消 AI 确认不发送，确认后再验证响应。
4. 打开文本面板应为空。粘贴多行文本，验证全文复制保留换行、取消不修改剪贴板、空输入不发送。再验证可用的翻译、分词和预设菜单。
5. 当前进程缺少接口时，检查相应操作被禁用或安全返回，其他本地操作仍可用。
