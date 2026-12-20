# Monthly Planner · 月计划表

适用于当前 Mac 的离线月历，使用 Swift、AppKit、系统 WebKit 和 SQLite。无需后台网页服务、浏览器、登录或网络连接。安装在当前用户的应用程序目录。

## 日常使用

- 用顶部的中文和 English 按钮切换语言。点击日期格输入任务，回车新增，右边的方框标记完成。点击左侧时钟设置起止时间。周重点只显示文字和勾选框。
- ⌘T 返回今天，⌘[ 和 ⌘] 翻月。⌘S 导出全部计划，⌘O 导入备份，⌘P 打印。修改会自动写入本机，关闭最后一个窗口时退出。
- 数据文件为 `~/Library/Application Support/Monthly Planner/planner.db`。菜单「文件 → 显示数据库」可在访达中定位。请在退出后再手动复制数据库。
- 「文件 → 在访达中显示备份」打开数据库同目录下的 Backups。应用打开时会按当地日期创建 JSON 快照，当天的副本在编辑停止约两秒后及正常退出时更新。跨天运行也会生成新快照。它们保存在同一台 Mac 上，重要计划可另行导出到其他设备。
- 通过「导入备份」选择 JSON 文件。导入会合并数据，相同日期或同一周的整组内容以导入文件为准，其他日期和周保留。导入覆盖前会另存一份带 before-import 字样的快照。旧版 HTML 的 JSON 备份也可导入。两个版本的数据各自独立。
- 任务内容、时间段、语言和月份由本地 SQLite 管理。数据和备份未做应用层加密。数据库的 plans 表以日期或周为单位保存任务数组，tasks 视图可供只读查询。周键沿用旧版周一前一天的日期。

## 从源码构建

在此目录运行 `./build.sh`。需要当前 Mac 的 Xcode Command Line Tools。脚本输出应用路径并进行本机临时签名，不会覆盖已安装的应用。请退出原应用再更换。发布给其他设备需另外处理签名和公证。

用 `./build.sh --qa` 构建隔离的测试版。测试版使用系统临时目录下的 MonthlyPlanner-QA。运行存储测试可执行以下命令。

```sh
mkdir -p build
swiftc Store.swift StoreTests.swift -o build/StoreTests
build/StoreTests
```

MIT License
