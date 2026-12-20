# Monthly Planner · 月计划表

[English](README.md) · **简体中文**

[![下载 Monthly Planner 的 macOS 版（ZIP）](docs/download-zh.svg)](https://github.com/MrainW/MonthlyPlanner/releases/latest/download/MonthlyPlanner-macOS.zip)
[![下载 Windows x64 版](docs/download-windows-zh.svg)](https://github.com/MrainW/MonthlyPlanner/releases/latest/download/MonthlyPlanner-Windows-x64.exe)

[macOS 15+ · Apple 芯片和 Intel](#安装说明) · [Windows 10/11 · x64](#在-windows-上安装) · [版本说明](https://github.com/MrainW/MonthlyPlanner/releases/latest)

Monthly Planner 是一款离线月历，可在同一页安排每周重点、每日任务和目标日倒计时。Mac 和 Windows 版都用 SQLite 在本机保存计划，日常使用无需登录或联网。

![2027 年 4 月示例月历，展示本周重点、已完成的任务和距离春季分享会的 15 天倒计时](docs/screenshots/month-zh.png)

## 安装说明

### 在 macOS 上安装

1. [下载 MonthlyPlanner-macOS.zip](https://github.com/MrainW/MonthlyPlanner/releases/latest/download/MonthlyPlanner-macOS.zip)。同一个安装包适用于 Apple 芯片和 Intel Mac，无需编译。
2. 在访达中双击 ZIP 解压，将 **Monthly Planner.app** 拖入「应用程序」文件夹。
3. 从「应用程序」打开 **Monthly Planner**。

**首次打开时**，macOS 可能会提示无法验证开发者。此版本采用临时签名，未经 Apple 公证。请先核对下载文件并确认来源可信。尝试打开应用后，如果「系统设置 → 隐私与安全性」中出现「仍要打开」，可点击该按钮确认。若系统提示含有恶意软件或应用已损坏，请停止安装。[查看 Apple 安全说明](https://support.apple.com/zh-cn/102445)

<details>
<summary>使用 SHA-256 校验安装包</summary>

将 [SHA256SUMS.txt](https://github.com/MrainW/MonthlyPlanner/releases/latest/download/SHA256SUMS.txt) 下载到 ZIP 所在的文件夹，在该目录打开终端并执行以下命令。

```sh
shasum -a 256 -c SHA256SUMS.txt
```

看到 `MonthlyPlanner-macOS.zip: OK` 表示校验通过。若校验失败，请丢弃该文件，重新从同一版本下载 ZIP 和校验文件。

</details>

### 在 Windows 上安装

1. [下载 MonthlyPlanner-Windows-x64.exe](https://github.com/MrainW/MonthlyPlanner/releases/latest/download/MonthlyPlanner-Windows-x64.exe)。适用于 Windows 10（1809 或更高版本）和 Windows 11 的 x64 电脑，已包含 .NET 运行时。
2. 安装包未使用 Windows 代码签名证书。请在下载目录用 PowerShell 运行以下命令，与同一版本的 [SHA256SUMS-Windows.txt](https://github.com/MrainW/MonthlyPlanner/releases/latest/download/SHA256SUMS-Windows.txt) 核对。如果校验值不一致或来源不可信，请停止安装。

   ```powershell
   Get-FileHash .\MonthlyPlanner-Windows-x64.exe -Algorithm SHA256
   ```

3. 运行安装包，在「开始」菜单打开 **Monthly Planner**。如果提示缺少 WebView2，请安装微软官方的 [WebView2 Evergreen 运行时](https://developer.microsoft.com/microsoft-edge/webview2/) 后重新打开应用。

## 在应用内更新

**Windows** 版请在右上角选择「… → 检查更新…」。确认下载后，应用会校验更新清单的签名和安装包的 SHA-256，保存计划后关闭窗口并启动安装向导。

**macOS** 版从 v1.2.0 起，在 Mac 顶部菜单栏选择 **Monthly Planner → 检查更新…**。发现新版后，点击「安装更新」，下载完成后选择「安装并重新启动」。更新窗口的语言跟随 macOS。使用 v1.1.1 或更早版本的用户需要先按[安装说明](#安装说明)手动替换一次应用。原有计划和备份保留在原目录中。

日常使用可完全离线。只有主动检查或下载更新时，更新组件才会连接 GitHub。计划和备份不会上传。Mac 版使用 [Sparkle](https://sparkle-project.org/documentation/) 验证更新清单的签名，并在解压前校验安装包签名。

## 日常使用

- 点击日期格输入任务，按回车新增一项。勾选右侧的方框即可划掉已完成的任务。
- 在最左侧的「本周重点」栏填写每周任务。每项都可以单独勾选，无需设置时间。
- 用顶部的「中文」和「English」按钮切换界面语言。

修改会自动保存到本机，关闭最后一个窗口时退出应用。

### 设置时间段

点击每日任务左侧的时钟，输入开始和结束时间。弹窗会自动计算时长。点击「保存」后，时间段会显示在任务名称前面。

<img src="docs/screenshots/time-zh.png" width="624" alt="徒步任务的时间设置，从 08:00 到 11:30，共 3 小时 30 分钟">

### 设置倒计时

右键点击日期数字或格子空白处，选择「设为倒计时目标日」。从今天起，日期格左上角显示剩余天数，目标当天显示「目标日」。过去的日期和目标日之后的日期不显示倒计时。

倒计时支持跨月、跨年，每天午夜自动更新。一次可设置一个目标。右键点击其他日期，选择「改为倒计时目标日」即可更换目标。点击任意倒计时标记，选择「清除倒计时」即可移除。

<img src="docs/screenshots/countdown-zh.png" width="624" alt="右键菜单，可将倒计时目标日从 4 月 21 日改为 4 月 22 日，或清除倒计时">

### 快捷键

| 操作 | macOS | Windows |
| --- | --- | --- |
| 返回今天 | ⌘T | Ctrl+T |
| 上个月 | ⌘[ | Ctrl+[ |
| 下个月 | ⌘] | Ctrl+] |
| 导出全部计划 | ⌘S | Ctrl+S |
| 导入备份 | ⌘O | Ctrl+O |
| 打印或另存为 PDF | ⌘P | Ctrl+P |

## 数据与备份

- 目标日随计划一起保存和备份，导入未包含倒计时字段的旧备份时保留原有目标。
- Windows 数据文件位于 `%LOCALAPPDATA%\Monthly Planner\planner.db`。右上角「…」菜单可打开备份文件夹、导入、导出和打印。跨平台迁移时，在原电脑导出全部计划，再在另一台电脑导入 JSON 备份。两台电脑不会自动同步。
- Mac 数据文件为 `~/Library/Application Support/Monthly Planner/planner.db`。菜单「文件 → 显示数据库」可在访达中定位。请在退出后再手动复制数据库。
- Mac 上的「文件 → 在访达中显示备份」打开数据库同目录下的 Backups。应用打开时会按当地日期创建 JSON 快照，当天的副本在编辑停止约两秒后及正常退出时更新。跨天运行也会生成新快照。它们保存在本机，重要计划可另行导出到其他设备。
- 通过「导入备份」选择 JSON 文件。导入会合并数据，相同日期或同一周的整组内容以导入文件为准，其他日期和周保留。导入覆盖前会另存一份带 before-import 字样的快照。旧版 HTML 的 JSON 备份也可导入。两个版本的数据各自独立。
- 任务内容、时间段、语言和月份由本地 SQLite 管理。数据和备份未做应用层加密。数据库的 plans 表以日期或周为单位保存任务数组，tasks 视图可供只读查询。周键沿用旧版周一前一天的日期。

## 从源码构建

### Windows

安装 .NET 10 SDK 和 Inno Setup 6，在 Windows 的 PowerShell 7 运行 `./scripts/package-windows.ps1 -Tag v1.3.0`，安装包输出到 `build/windows-release/`。

### macOS

在此目录运行 `./build.sh`。需要当前 Mac 的 Xcode Command Line Tools。首次构建会下载指定版本的 Sparkle，并校验 SHA-256。脚本输出应用路径并进行本机临时签名，不会覆盖已安装的应用。请退出原应用再更换。

用 `./build.sh --qa` 构建隔离的测试版。测试版不含更新组件，使用系统临时目录下的 MonthlyPlanner-QA。运行存储测试可执行以下命令。

```sh
mkdir -p build
swiftc Store.swift StoreTests.swift -o build/StoreTests
build/StoreTests
```

### 发布桌面版

维护者可在 [Desktop release](https://github.com/MrainW/MonthlyPlanner/actions/workflows/release.yml) 页面点击 **Run workflow** 试跑。手动运行只生成版本号为 `0.0.0` 的测试包，不会发布。

正式发布时，在要发布的提交上创建并推送新的 `v主版本.次版本.修订号` 标签。请将示例中的版本号换成下一版的实际版本号。

```sh
git tag -a v1.3.1 -m "Monthly Planner 1.3.1"
git push origin refs/tags/v1.3.1
```

GitHub Actions 会把标签中的版本号写入应用，运行存储测试，构建并验证双架构安装包，再对安装包和更新清单签名，发布 `MonthlyPlanner-macOS.zip`、`SHA256SUMS.txt` 和 `appcast.xml`。正式发布依赖与 `scripts/sparkle-public-key.txt` 匹配的 Actions 密钥 `SPARKLE_PRIVATE_KEY`。请在仓库外安全备份私钥。发布后请勿修改已签名的清单或替换安装包。下载按钮始终指向最新正式版。普通分支推送和 `v1.3.1-beta.1` 等预发布标签不会触发发布。Mac 版沿用临时签名，不进行 Apple 公证。Windows 版会同时发布安装包、`SHA256SUMS-Windows.txt` 和 `windows-x64.json`。Windows 专用密钥 `WINDOWS_UPDATE_KEY` 是经 Base64 编码的 P-256 私钥 PEM，须与 `windows/update-public.txt` 中的公钥匹配。两个平台都通过测试后才会发布。

在本机运行 `./scripts/package-macos.sh v1.3.0` 可单独测试打包，输出目录为 `build/release/`。

[MIT 许可证](LICENSE) · Mac 版附带 [Sparkle](https://github.com/sparkle-project/Sparkle)，其许可证位于 `Contents/Resources/Sparkle-LICENSE.txt`。
