Brother PrinterSwitch v1.9 说明
================================

项目地址：https://github.com/ltj-github/Brother_PrinterSwitch
下载地址：https://github.com/ltj-github/Brother_PrinterSwitch/raw/main/dist/Brother_PrinterSwitch_v1.9.exe

文件
----
- PrinterSwitch.ps1   主程序（PowerShell 5.1 + WinForms）
- build.py            纯 Python 打包脚本（无需 binutils / Pillow）
- README.md           GitHub 项目说明
- README_V1.9.txt     本说明
- docs\               图文使用说明书（docs\使用说明.md）与界面截图
- dist\               打包输出目录，当前版本：dist\Brother_PrinterSwitch_v1.9.exe
- backup_v1.7_2026-12-17\   修改前的原始 ps1 / build.py / exe 及 v1.7 末版构建备份

构建
----
在 Windows 上安装 Python 3 后，在本目录执行：

    python build.py

输出：dist\Brother_PrinterSwitch_v1.9.exe

原理：build.py 手写 x64 启动器（MZ/PE、5 个节、导入表、资源节），
将 PrinterSwitch.ps1 以 UTF-8 读取、gzip 压缩、base64 编码后写入
exe 的 .data 节（前后标记 @@BTWLAN-BEGIN@@ / @@BTWLAN-END@@）。
启动器用短命令行拉起隐藏的 powershell.exe，子进程再读取自身 exe 中的载荷并执行。
资源母本依次查找：v1.5 路径 → dist\ 当前版本 → 根目录或备份目录中的历史 exe。

v1.9 相对 v1.8 的变化
---------------------
1. 抗锯齿圆角控件：新增 C# 自绘 RoundPanel / RoundButton（SmoothingMode.AntiAlias、
   PixelOffsetMode.HighQuality、HighQualityBicubic），替代 v1.8 用 Control.Region
   做的 1-bit 裁剪，圆角边框与按钮边缘不再有阶梯状锯齿；悬停高亮由控件自绘。
2. 文字抗锯齿：新增 AaaLabel（继承 Label 自绘），按钮文字、徽章文字、步骤标签、
   状态与日志标签统一改用 GDI+ Graphics.DrawString + TextRenderingHint.AntiAliasGridFit，
   替代 GDI TextRenderer.DrawText，解决文字边缘锯齿/发虚。
3. 状态卡片升级：左侧状态徽章（RoundPanel 居中文字，按模式着色：蓝 LAN / 青 Direct /
   紫 USB / 灰 未连接）；右侧三步进度指示（1 连接 → 2 验证 → 3 设默认，当前步蓝色、
   完成变绿、未开始灰色）；「取消连接」按钮移入状态卡片右上角。
4. 可折叠高级设置：网络配置面板（LAN IP / Direct IP / LAN Wi-Fi / Direct Wi-Fi /
   无线接口 / 保存设置 / 自动配置）默认收起，由「＋/－ 高级设置：网络配置 / 自动配置」
   标题条切换展开与收起，窗口高度随内容自动调整；日常只显示核心操作。
5. 布局重排：主界面 ClientSize 860×520（收起态），打印模式卡片、辅助操作按钮两行、
   日志框与底部按钮位置随展开/收起动态计算（Update-Layout）。
6. 保留 v1.8 全部功能：图标、GitHub 链接、Word COM 跟随、关闭 Windows 自动管理默认、
   驱动检测与 USB 保护、自动配置队列。
7. 打包：VERSION=1.9，输出 dist\Brother_PrinterSwitch_v1.9.exe，
   版本资源写入 1.9.0.0 / PrinterSwitchV19。

配置
----
默认参数位于 PrinterSwitch.ps1 的 $cfg / $names / $driver：
  LAN IP 192.168.10.112、Direct IP 192.168.118.1、
  LAN Wi-Fi 1117、Direct Wi-Fi DIRECT-ACDCP-T725DW_BRf6d0、
  无线接口 WLAN，LPR 队列 BINARY_P1 / TCP 515。
