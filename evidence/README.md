# 本地验证记录 · 5.2.0

| 验证项 | 结果 | 证据 |
| --- | --- | --- |
| 共用 C 规则 | 342 个断言通过，覆盖注册、图片、点击间隔和方法类型 | [checks.log](checks.log) |
| 静态契约及工程结构 | 23 项通过，包含与上游声明、示例的核对；工程命名空间和导入检查通过 | [checks.log](checks.log) |
| Clang，arm64 | 7/7 目标文件通过，动态库架构、平台、ID 和签名容器结构通过 | [release-arm64.log](release-arm64.log) |
| Clang，arm64e | 7/7 目标文件通过；**最终动态库架构不符，拒绝** | [release-arm64e.log](release-arm64e.log) |

## 诊断条件

- Alpine aarch64，Clang / LLD 19.1.4。[Theos SDK 归档](https://github.com/theos/sdks/releases/download/master-146e41f/iPhoneOS16.5.sdk.tar.xz) SHA-256 `5e0fd3f01266cce4ce012d4a99b38eb56578fca40d09edc81cd83dee958202fb`。目录名 16.5，归档内部以及 Mach-O 的 SDK 版本是 16.4；部署目标 iOS 16.0。
- `tests/ios.sh` 使用 `-Wall -Werror -Oz -fobjc-arc -fblocks`。五个 `.m` 按 Objective-C、两个不含 Logos 指令的 `.xm` 按 Objective-C++ 编译。这是独立的 Clang/ld64.lld 检查，不是 Theos 完整构建。
- `IOS_CC` 需指向设置了 `-isysroot` 的编译器包装器，`IOS_LD` 需指向设置 `-dylib -platform_version ios 16.0 16.4 -syslibroot <SDK> -adhoc_codesign` 的 Darwin 链接器包装器。设置后，运行 `sh tests/ios.sh arm64 ../out64` 或 `sh tests/ios.sh arm64e ../out64e`，输出目录必须尚不存在。
- `tests/check_macho.py` 对 `cpusubtype` 去除能力标志，区分 0（arm64）与 2（arm64e）。本地 arm64e 目标文件的值是 2，但 LLD 生成的最终文件是 0，即使链接命令返回成功也不能交付。
- 签名容器仅做结构检查。未执行实际签名信任验证、Theos/Logos 构建、远端 CI、设备安装、重启、界面操作或 AI 服务调用。日志中的二进制摘要仅用于追踪测试样本；压缩包不含二进制文件。
