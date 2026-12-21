Brother PrinterSwitch v2.2 说明
================================

项目地址：https://github.com/ltj-github/Brother_PrinterSwitch
下载地址：https://github.com/ltj-github/Brother_PrinterSwitch/raw/main/dist/Brother_PrinterSwitch_v2.2.exe

文件
----
- PrinterSwitch.ps1   主程序（PowerShell 5.1 + WinForms）
- build.py            纯 Python 打包脚本（无需 binutils / Pillow）
- README.md           GitHub 项目说明
- README_V2.2.txt     本说明
- docs\               图文使用说明书（docs\使用说明.md）与界面截图
- dist\               打包输出目录，当前版本：dist\Brother_PrinterSwitch_v2.2.exe
- backup_v1.7_2026-12-17\   修改前的原始 ps1 / build.py / exe 及 v1.7 末版构建备份

构建
----
在 Windows 上安装 Python 3 后，在本目录执行：

    python build.py

输出：dist\Brother_PrinterSwitch_v2.2.exe

原理：build.py 手写 x64 启动器（MZ/PE、5 个节、导入表、资源节），
将 PrinterSwitch.ps1 以 UTF-8 读取、gzip 压缩、base64 编码后写入
exe 的 .data 节（前后标记 @@BTWLAN-BEGIN@@ / @@BTWLAN-END@@）。
启动器用短命令行拉起隐藏的 powershell.exe，子进程再读取自身 exe 中的载荷并执行。
资源母本依次查找：v1.5 路径 → dist\ 当前版本 → 根目录或备份目录中的历史 exe。

v2.2 相对 v2.1 的变化（USB 切换与插拔检测优化）
--------------------------------------------------
1. USB 三层判定 Get-UsbState（写入共享库，点击、轮询、测试页、诊断共用）：
   - 队列层：用一次 Win32_Printer 查询筛选 USB 端口且为 Brother 的队列，
     条件放宽为「官方驱动 或 名称含 Brother / DCP-T725 或 驱动名含 Brother」，
     兼容插线后由 Microsoft IPP Class Driver 建立的 USB 队列；
     排序规则：在线优先 → 官方驱动优先 → 名称更短 → 字典序。
   - 在线层：WorkOffline=True 或 PrinterStatus=7 视为离线，不再报「已选择」。
   - 设备层：队列为 0 时再查 Win32_PnPEntity（PNPDeviceID LIKE USB\VID_04F9%），
     区分「未插线 / 没插设备」与「设备已插但无队列（驱动未就绪）」。
2. 点击「USB 有线」：usbBody 返回 ready / offline / noqueue / nodevice 四种阶段；
   只有 ready 才设默认、推送 Word、徽章变紫、步骤走到 3/3；其余显示黄色警告并写明原因。
   成功后把 lastMode 记为 USB，并记录切换前的 LAN / Direct 模式用于拔出回切。
3. 模式模型并入 USB：statusBody 额外返回 Usb 与 UsbMode（默认打印机为在线 USB 队列时
   UsbMode=USB）；Apply-StatusResult 优先按 USB 渲染，刷新或 Wi-Fi 变化不再覆盖；
   未识别 Wi-Fi 时在状态卡追加 USB 提示（在线 / 离线 / 设备未就绪）。
4. USB 按钮状态文字：USB 未连接 / USB 有线 · 离线 / USB 有线 · 未就绪 / USB 有线 · 已连接；
   离线与未就绪为琥珀色。
5. 热插拔监听：C# 新增 UsbWatcher（隐藏 NativeWindow，处理 WM_DEVICECHANGE，
   0x0007 / 0x8000 / 0x8004 触发静态事件 Changed）；界面用 1.6 秒去抖定时器
   调用 On-UsbChanged 强制刷新；若当时正在忙则记 usbPending，后台任务结束后补刷。
   3 秒轮询仍兜底读取 USB 状态。窗口关闭时 Unhook 并停止定时器。
6. 插入 USB 自动切换（默认关闭）：config.json 增加第 6 项 0/1；高级设置新增开关按钮。
   开启后：LAN / Direct 模式下检测到 USB 队列在线且状态由非在线变为在线时，
   自动执行与点击相同的 usbBody 流程；USB 由在线变为离线/消失且当前为 USB 模式时，
   自动调用 Begin-Switch 切回上次的 LAN / Direct 模式。所有自动切换仍走安全 Word 推送。
7. 打印测试页：目标为离线 USB 队列时要求确认；确认框文案由「网络尚未充分验证」
   改为「当前状态未充分验证」。
8. 诊断信息追加 USB 状态行（Device / Online / Best / Count / 各队列明细）。
9. 打包：VERSION=2.2，输出 dist\Brother_PrinterSwitch_v2.2.exe（131072 字节），
   版本资源写入 2.2.0.0 / PrinterSwitchV22。

验证记录（2026-12-21）
----------------------
- Get-UsbState 伪数据 6 组：在线官方队列命中、在线 IPP 优先于离线官方、
  仅离线判定 Offline、设备在位无队列、无设备无队列、多队列官方驱动优先，全部通过。
- UsbWatcher：PostMessage WM_DEVICECHANGE(0x0007) 触发 Changed，非目标事件不触发，Unhook 后句柄归零。
  （0x8000 / 0x8004 被系统拒绝 PostMessage，未在测试中单独触发。）
- 界面 harness：点击 USB（本机无设备）显示「USB 未就绪 / 未检测到 Brother USB 设备」并清除忙碌；
  离线状态显示「USB 有线 · 离线」+ 状态卡提示；在线状态徽章 USB、按钮高亮、步骤 3/3；
  展开高级设置后开关与保存/自动配置对齐；开关切换写回 config.json 第 6 项并恢复原配置。
- 自动切换触发路径：模拟 LAN 模式下检测到在线 USB 队列，日志出现「自动切换到 USB 打印」，
  后台任务启动并在无设备时正确回落为警告、清除忙碌。
- 打包 exe 冒烟：标题 v2.2、徽章 V2.2、日志出现「已启用 USB 插拔监听（WM_DEVICECHANGE，去抖 1.6 秒）」。
- 未验证：真实 USB 线插拔（本机当前无 Brother USB 设备与队列）。

配置
----
默认参数位于 PrinterSwitch.ps1 的 $cfg / $names / $driver：
  LAN IP 192.168.10.112、Direct IP 192.168.118.1、
  LAN Wi-Fi 1117、Direct Wi-Fi DIRECT-ACDCP-T725DW_BRf6d0、
  无线接口 WLAN，LPR 队列 BINARY_P1 / TCP 515；
  $cfg 第 6 项为「插入 USB 自动切换」开关（默认 0）。
