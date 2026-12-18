Brother PrinterSwitch v1.8 说明
================================

项目地址：https://github.com/ltj-github/Brother_PrinterSwitch
下载地址：https://github.com/ltj-github/Brother_PrinterSwitch/raw/main/dist/Brother_PrinterSwitch_v1.8.exe

文件
----
- PrinterSwitch.ps1   主程序（PowerShell 5.1 + WinForms）
- build.py            纯 Python 打包脚本（无需 binutils / Pillow）
- README.md           GitHub 项目说明
- README_V1.8.txt     本说明
- dist\               打包输出目录，当前版本：dist\Brother_PrinterSwitch_v1.8.exe
- backup_v1.7_2026-12-17\   修改前的原始 ps1 / build.py / exe 及 v1.7 末版构建备份

构建
----
在 Windows 上安装 Python 3 后，在本目录执行：

    python build.py

输出：dist\Brother_PrinterSwitch_v1.8.exe

原理：build.py 手写 x64 启动器（MZ/PE、5 个节、导入表、资源节），
将 PrinterSwitch.ps1 以 UTF-8 读取、gzip 压缩、base64 编码后写入
exe 的 .data 节（前后标记 @@BTWLAN-BEGIN@@ / @@BTWLAN-END@@）。
启动器用短命令行拉起隐藏的 powershell.exe，子进程再读取自身 exe 中的载荷并执行。
资源母本依次查找：v1.5 路径 → dist\ 当前版本 → dist\ 或根目录的 v1.7 exe。

v1.8 相对 v1.7 的变化
---------------------
1. 界面升级：按钮增加 Segoe MDL2 Assets 图标（Wi-Fi、USB、刷新、保存、设置、
   打印、列表、下载、复制、网页、电源）；顶部显示版本号与「GitHub 项目与下载」链接；
   移除「后台化 · 不再卡顿」等旧提示文案；窗口标题与诊断信息更新为 v1.8。
2. 保留并合并 2026-12-17 增补：底部「关闭 Windows 自动管理默认」按钮
   （HKCU LegacyDefaultPrinterMode 写 1 并读回，按钮显示当前状态）；
   切换成功（LAN / Direct / USB）后后台 STA 任务 wordpush 轮询确认系统默认生效，
   再用 COM 写入运行中 Word 的 ActivePrinter（失败只记日志，不影响主流程）。
3. 保留并合并 2026-12-18 增补：启动时 Test-DriverInstalled 检测官方驱动
   （Get-PrinterDriver → Win32_PrinterDriver → 现有队列 DriverName）；
   缺失时弹出警告框（是=继续只读保护模式，自动配置/切换/USB 检测被拦截；
   否=打开官方驱动下载页并退出；取消=退出）；自动配置前后快照比对 USB 队列，
   setupCode 的 Ensure 遇到同名 USB 队列直接拒绝修改。
4. 打包：VERSION=1.8，输出 dist\Brother_PrinterSwitch_v1.8.exe，
   版本资源写入 1.8.0.0 / PrinterSwitchV18。

配置
----
默认参数位于 PrinterSwitch.ps1 的 $cfg / $names / $driver：
  LAN IP 192.168.10.112、Direct IP 192.168.118.1、
  LAN Wi-Fi 1117、Direct Wi-Fi DIRECT-ACDCP-T725DW_BRf6d0、
  无线接口 WLAN，LPR 队列 BINARY_P1 / TCP 515。
