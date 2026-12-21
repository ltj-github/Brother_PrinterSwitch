# Brother 打印助手 · Brother PrinterSwitch v2.2

Windows 小工具（PowerShell 5.1 + WinForms）：在 Brother DCP-T725DW 的 **LAN / Wi-Fi Direct / USB** 三种打印方式之间一键切换，自动配置两个 LPR 打印队列，并在切换成功后通知已打开的 Word 跟随新打印机。

## 下载

- **v2.2 直接下载**：[`dist/Brother_PrinterSwitch_v2.2.exe`](https://github.com/ltj-github/Brother_PrinterSwitch/raw/main/dist/Brother_PrinterSwitch_v2.2.exe)
- **Releases 页面**：<https://github.com/ltj-github/Brother_PrinterSwitch/releases>
- **项目主页**：<https://github.com/ltj-github/Brother_PrinterSwitch>

> 单文件 exe，无需安装，双击运行。建议先安装 Brother 官方驱动（Brother DCP-T725DW Printer）。
>
> **完整图文使用说明书**：[docs/使用说明.md](docs/使用说明.md)

![主界面](docs/images/ui_v22.png)

## v2.2 功能

- **USB 三层判定（v2.2 新增）**：点击「USB 有线」或刷新时按「设备层（PnP 是否有 Brother USB 设备 `USB\VID_04F9`）→ 队列层（USB 端口 + 官方驱动或 Brother 名称，兼容 IPP 类驱动）→ 在线层（`WorkOffline` / `PrinterStatus`）」检查。离线队列不再报「已选择」，改为黄色警告并保持默认打印机不变；多个 USB 队列按「在线优先 → 官方驱动优先 → 名称更短」排序取用。
- **USB 并入模式模型（v2.2 新增）**：默认打印机是在线的 Brother USB 队列时，徽章与按钮高亮切到紫色 USB 并显示「USB 有线已就绪」；点「刷新检测」或 Wi-Fi 变化不会再把它覆盖回 Wi-Fi 结果；USB 按钮文字随状态变化（未连接 / 离线 / 未就绪 / 已连接）。
- **USB 热插拔监听（v2.2 新增）**：隐藏窗口截获 `WM_DEVICECHANGE`（`DBT_DEVNODES_CHANGED` 等），去抖 1.6 秒后强制刷新状态并写日志；3 秒轮询同时兜底读取 USB 状态。
- **插入 USB 自动切换（v2.2 新增，默认关闭）**：高级设置里的开关。开启后，在 LAN / Direct 模式下插入 USB 且队列在线时自动切到 USB 并推送 Word；拔出后切回上次的 LAN / Direct 模式。开关保存在 `config.json` 第 6 项。
- **打印测试页离线提醒（v2.2 新增）**：目标为离线 USB 队列时先弹确认框，提示可能产生积压任务。

## v2.1 功能

- **Word 推送防卡死（v2.1 新增）**：通知 Word 切换打印机改为独立子进程执行并带 4.5 秒硬超时——Word 若卡住等待本工具，超时即杀掉子进程断开等待，不会拖死工具或让 Word 一直无响应。推送前先等系统默认变更广播结算 0.7 秒，再检查 Word 进程：未运行直接跳过；`Responding=False` 最多等 2.5 秒仍无响应则跳过；主窗口被禁用（Word 正显示打印/保存等模态对话框）则跳过；不再先读取旧的 `ActivePrinter`（旧队列可能已不可达），直接设置后回读确认；COM 调用移出后台 STA 线程（全部用 MTA runspace + 子进程）。日志会写明跳过原因（`no-word` / `word-busy` / `word-modal` / `timeout`）。

## v2.0 功能

- **可自由调节窗口（v2.0 新增）**：窗口边框改为可拖动缩放（`Sizable`），支持最大化 / 最小化；宽度变化时卡片、按钮、输入框实时重排，高度变化时「运行日志」区域自动伸展或收缩；最小尺寸由当前字体实测文本宽度动态计算，保证按钮文字完整不截断（100% DPI 下最小约 836×622，高 DPI 自动放大）。
- **不再遮挡文字（v2.0 新增）**：状态标题、「已选择 / Windows 默认」与详情标签按实际文本测量自动换行并撑高状态卡片（三行探测详情完整显示）；高级设置与打印模式卡片标题、提示文本单行省略；日志卡片随窗口高度伸缩。
- **GitHub 图标（v2.0 新增）**：右上角改为带 Octocat 标志的圆角胶囊按钮「GitHub 项目与下载」（矢量标志预渲染为 128px PNG 内嵌脚本，运行时高质量缩放）；下方为浅蓝圆角版本徽章 `V2.0`。
- **视觉细节（v2.0 新增）**：主按钮改为蓝色纵向渐变（顶部亮蓝 → 底部深蓝），悬停自动加深；品牌图标改为渐变圆角方块；「打印模式」「网络配置」标题右侧新增说明提示；日志区升级为独立的「运行日志」卡片；「高级设置」标题条带齿轮图标。
- **抗锯齿界面（v1.9 起）**：自绘圆角面板与圆角按钮（GDI+ `AntiAlias` + `HighQuality`），全部文字使用 GDI+ `DrawString`（`AntiAliasGridFit`）渲染，边框与文字不再锯齿。
- **状态卡片与步骤指示（v1.9 起）**：状态徽章按连接类型着色（蓝 LAN / 青 Direct / 紫 USB / 灰 未连接）；右侧三步进度（连接 → 验证 → 设默认）随任务高亮、完成变绿；「取消连接」按钮内嵌于状态卡片。
- **可折叠高级设置（v1.9 起）**：网络配置（IP、Wi-Fi 名、无线接口、保存设置、自动配置）默认收起，点击标题条展开 / 收起，窗口高度随之变化。
- **一键切换**：切换 LAN / Wi-Fi Direct / USB 有线；连接与打印通道验证在后台执行，窗口保持响应，状态与日志实时更新。
- **自动配置队列**：创建/复用 `Brother T725DW-LAN`（192.168.10.112）与 `Brother T725DW-Direct`（192.168.118.1），LPR 队列 `BINARY_P1` / TCP 515。
- **Word 跟随**：切换成功后轮询确认系统默认已生效，再通过 COM 写入运行中 Word 的 `ActivePrinter`（实测约 0.2 秒）；找不到 Word 或异常只记日志，不影响主流程。
- **关闭 Windows 自动管理默认**：底部按钮把 `HKCU\Software\Microsoft\Windows NT\CurrentVersion\Windows\LegacyDefaultPrinterMode` 写为 1 并读回校验，按钮文字随轮询显示当前状态。
- **驱动检测与 USB 保护**：启动时检测官方驱动（`Get-PrinterDriver` → `Win32_PrinterDriver` → 现有队列 `DriverName` 三级回退）；缺失时弹出三选一警告框（仍然继续 / 打开下载页并退出 / 退出）。强行继续进入只读保护模式：自动配置、切换、USB 检测被拦截；自动配置前后对 USB 队列做快照比对，并拒绝修改同名 USB 队列。
- **辅助功能**：打印测试页、打开打印队列、官方驱动下载、Windows Wi-Fi 设置、打开打印机网页、复制诊断信息。

## 运行环境

- Windows 10 / 11，Windows PowerShell 5.1
- Brother DCP-T725DW 官方打印驱动（[官方下载页](https://support.brother.com/g/b/downloadtop.aspx?c=cn&lang=zh&prod=dcpt725dw_cn)）
- 「自动配置」需要管理员权限（UAC）以创建 LPR 端口与打印队列

## 目录结构

```
PrinterSwitch.ps1          主程序（PowerShell 5.1 + WinForms）
build.py                   纯 Python 打包脚本（生成 x64 启动器并嵌入压缩后的脚本）
README.md                  GitHub 项目说明
README_V2.2.txt            版本说明
docs/                      图文使用说明书与界面截图
dist/                      打包输出：Brother_PrinterSwitch_v2.2.exe
backup_v1.7_2026-12-17/    历史备份（不纳入 git）
```

## 构建

在 Windows 上安装 Python 3 后，在项目目录执行：

```
python build.py
```

输出：`dist\Brother_PrinterSwitch_v2.2.exe`。

打包原理：`build.py` 手写 x64 启动器（MZ/PE、导入表、资源节），把 `PrinterSwitch.ps1` 以 UTF-8 读取、gzip 压缩、base64 编码后写入 exe 的 `.data` 节（前后标记 `@@BTWLAN-BEGIN@@` / `@@BTWLAN-END@@`）。图标/清单/版本资源母本依次查找：本机 v1.5 路径 → `dist\` 当前版本 → 根目录或备份目录中的历史 exe。

## 默认配置

位于 `PrinterSwitch.ps1` 的 `$cfg / $names / $driver`：

- LAN IP `192.168.10.112`，Direct IP `192.168.118.1`
- LAN Wi-Fi `1117`，Direct Wi-Fi `DIRECT-ACDCP-T725DW_BRf6d0`，无线接口 `WLAN`
- 打印队列 `Brother T725DW-LAN` / `Brother T725DW-Direct`，LPR 队列 `BINARY_P1`，TCP 515

可在界面「高级设置 → 网络配置」中修改并保存（写入 `%LOCALAPPDATA%\BrotherPrinterSwitchEXE\config.json`）。

## 说明与边界

- 实测环境为 Windows + Word 16.0；不同 Office / WPS 版本、多用户会话、Word 弹出模态对话框或管理员权限不一致时，COM 推送可能失败，兜底方式是重新打开 Word。
- 本工具不修改、不删除已有打印机与 USB 队列；仅管理自己的两个队列与端口。
- 软件按现状提供，使用风险自负。
