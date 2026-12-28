# Hello API 工具箱 · 5.3.0

包名 `com.wuqin.helloapikitrewrite`，可直接升级 5.2.0-1。SpringBoard 注册 SHELLX 菜单、Hello 截图工具栏并响应截图链接；「设置」进程仅为 SHELLX 增加复制指令。不改动 SHELLX 内置的「翻译」。新增「Ntonia 长截图」底部菜单项，可直开 `ntonia://cjt`；「调用指令」中也加入对应复制项。

**升级前请停用旧的 SHELLX × Hello 桥接 / 独立启动器。** 旧桥是另一个包，安装本版不会自动卸载它。同时启用时可能出现重复的旧菜单或重复处理同一链接。

## 恢复的四个 Hello 图片动作

在 Hello 的 Snapper3 动作设置里配置第 1–4 项。在 SHELLX 的截图菜单设置中选用对应的图片动作，框选图片后点选即可。四个动作沿用原标识 `cn.zqbb.snapper3.plugin.ai.action.1` 至 `.4`，不是四个写死的 AI 提示词。SHELLX 直接将图片交给 Hello 的 `processImage:`，是否确认、联网和使用哪个预设由 Hello 决定。工具箱不复制图片或替它发请求。

这部分沿用旧版适配过的 Hello 6.8.0-8 / 6.8.0-12 和 SHELLX 11.3 的原生接口，不属于 HelloKbAI 的公开工具栏 API。启动注册时按原生动作编号、标识和 `shouldRegister` 逐一核对。已存在的 ID 不重复提交；接口不兼容或授权被拒绝时跳过对应动作，底部入口独立可用。有新增才请求 SHELLX 同步插件列表。本次不接管旧桥的别名、图标或实时刷新逻辑。

## 截图 URL

在 **SHELLX → 截图设置 → 调用指令** 中，点「Hello 截图」或「Ntonia 长截图」只复制对应地址，不会直接执行操作。Ntonia 长截图地址为 `ntonia://cjt`；也可将其填入快捷指令的「URL」动作，再接「打开 URL」。

```text
prefs://root=shellx_hello
```

兼容旧的 `prefs:root=shellx_hello` 写法。仅 `prefs` 大小写不敏感，不接受参数、路径、片段或编码别名。其他地址（含 `shellx_freeze`、`shellx_full`、`shellx_area`）交回原处理程序。

截图 URL 与 SHELLX「Hello 截图」共用防重复触发窗口，该窗口只拒绝重复请求，不会延后首击；「Hello 文本」保留原过渡时间。

Ntonia 长截图菜单项注册后，主线程收到点按即通过 UIKit 打开 `ntonia://cjt`，不加等待或冷却。若系统拒绝或未安装对应应用，会提示无法打开。

SpringBoard 启动时如果 `SHELLXPluginManager` 尚未初始化，会监听 bundle 加载事件，并在 1、2、5、12、30 秒各做一次有限重试；管理器列表中确认两个旧入口都已出现后即停止并移除监听，不会无限轮询。

## 获取 RootHide 测试包

打开 [GitHub Actions](https://github.com/xiaofeifei996/WuqinHelloAPIKitRewrite/actions/workflows/build.yml)，选择成功的构建，在 **Artifacts** 中下载 `WuqinHelloAPIKitRewrite-5.3.0-运行号-RootHide-arm64e`。解压后 `packages/` 是安装包，`reports/` 是这次构建的检查记录。每次推送到 `main` 自动运行，也可以手动触发。**只构建单架构 RootHide arm64e；不自动安装，未做真机验收。**

[早期本地验证记录](evidence/README.md) 只描述 Alpine / LLD 19 环境，该链接器的错误架构输出已被拒绝。GitHub Actions 在 macOS 上使用 Xcode 和 RootHide Theos 重新编译，从最终 DEB 中检查插件安装路径、架构、版本、依赖、SpringBoard 与「设置」两个宿主和原生动作 / URL 标记。

## SHELLX 底部菜单入口

| SHELLX 入口 | 使用方式 |
| --- | --- |
| Hello 截图 | 在主线程点击直接发送一次截图通知，不再等待 350 ms；若宿主从其他线程调用，只切回主线程一次。按钮已在启动时申请注册，缺失项在发送后尝试补齐。截图和 URL 共用 450 ms 防连点，不延后首次触发。 |
| Hello 文本 | 输入或主动粘贴，点「选择操作」：AI 翻译成中文、分词、选择 Hello 预设、仅复制全文。灰色项表示当前进程缺少对应接口。 |
| Ntonia 长截图 | 主线程直接通过 UIKit 打开 `ntonia://cjt`；无 450 ms 冷却。系统无法打开时显示提示。 |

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

# macOS + Xcode：用 14 种模拟场景验证 SHELLX 原生动作和独立长截图注册
sh tests/native.sh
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

预期包名 `com.wuqin.helloapikitrewrite`、架构 `iphoneos-arm64e`，并核对 RootHide 安装布局、rpath、SpringBoard 和「设置」双进程过滤 plist、签名和依赖。若架构不符，应更换工具链，不能靠修改文件名或包标签修复。

## 真机验收清单（尚未执行）

- 在 Hello 里给 1–4 项分配不同动作，在 SHELLX 的图片菜单中分别点击，确认图片交给对应的 Hello 动作，且已有项目不重复。
- 关闭并重新打开「设置」，在 SHELLX 的「截图设置 → 调用指令」中确认「Hello 截图」和「Ntonia 长截图」各出现一项。点按只复制地址；用快捷指令的「打开 URL」执行。检查原有指令仍可使用。
- 三个 SHELLX 底部入口各出现一次，原生「翻译」名称与行为保持不变。
- 首次和再次点击「Hello 截图」都应出现 Hello 界面，且截图中没有 SHELLX 菜单残影。快速双击不重复打开。主线程直接发送通知不代表界面零耗时；若未出现，分开核对 Hello 自身截图功能、通知接收和工具栏加载。
- 在全屏及选区用无敏感信息的测试图片，分别检查复制尺寸与实际像素是否一致；取消 AI 确认不发送，确认后再验证响应。
- 打开文本面板应为空。粘贴多行文本，验证全文复制保留换行、取消不修改剪贴板、空输入不发送。再验证可用的翻译、分词和预设菜单。
- 当前进程缺少接口时，检查相应操作被禁用或安全返回，其他本地操作仍可用。
