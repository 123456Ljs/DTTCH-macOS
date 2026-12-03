# DTTCH 8.1 macOS 移植开发版

基于用户最终 Windows 源码；保留 RustDesk AGPL 许可证及上游版权。应用包 Dttch.app，Bundle ID com.dttch.remote，显示版本 8.1.0 (81)，底层协议版本仍为 1.5.3。保留原有服务标签命名逻辑、账户 API、握手及默认静音配置。不是已编译的 DMG。

## 环境（先在 M1 上测试）
- macOS 12.3+（实际兼容性待测试），完整 Xcode，Homebrew，CocoaPods，Python 3，Rust，Git。
- Apple Silicon: Flutter 3.44.9，Intel: Flutter 3.24.5；使用独立源码目录，ARM 补丁会修改工程。SDK 版本依据附件自带 CI，须确认本机 Xcode 兼容。
- 从 https://docs.flutter.dev/install/archive 下载对应 Flutter SDK，解压并加入 PATH。
- https://developer.apple.com/xcode/ ，https://brew.sh/ ，https://rustup.rs/ 。
- `brew install llvm cmake pkg-config cocoapods gnu-sed`；NASM 使用 2.16.x（https://www.nasm.us/），不要使用不兼容的 3.x。
- `rustup toolchain install 1.81`（上游 macOS CI 版本；如依赖要求更新工具链，按实际错误调整）；`rustup default 1.81`。
- ARM: `cargo install cargo-expand --version 1.0.95 --locked`；`cargo install flutter_rust_bridge_codegen --version 1.80.1 --features uuid --locked`。
- vcpkg: `git clone https://github.com/microsoft/vcpkg.git ~/vcpkg`；`git -C ~/vcpkg checkout 9e593bb18ea69cc5095e012465dcd675a822ed0d`；`~/vcpkg/bootstrap-vcpkg.sh`。如已有目录不要覆盖，使用 VCPKG_ROOT 指定。

## 编译
解压后进入 Dttch 目录，运行 `bash Build-macOS.sh`。依赖需要联网下载，失败时保留完整错误日志。成功后 `open flutter/build/macos/Build/Products/Release/Dttch.app`。
测试后 `bash Build-DMG.sh`，输出 dist/DTTCH-macOS-ARM64.dmg 或 dist/DTTCH-macOS-x64.dmg。

## 验收
在系统设置 > 隐私与安全性按实际需要授权屏幕录制、辅助功能；不得绕过授权。测试双向远程、账户登录、历史设备、新设备静音及手动开启、剪贴板、文件传输、Retina、退出及卸载。无人值守及重启后连接须单独验证。现有服务端授权逻辑未审计，不应声称已实现可靠的服务端权限强制。发布前用自己的 Developer ID 签名并提交 Apple 公证，不能使用上游证书。Universal 包须在两个架构均成功后合并并验证全部 Mach-O 依赖，当前不提供。默认静音仍可能被历史配置覆盖。
