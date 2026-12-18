Brother PrinterSwitch v2.0 说明
================================

项目地址：https://github.com/ltj-github/Brother_PrinterSwitch
下载地址：https://github.com/ltj-github/Brother_PrinterSwitch/raw/main/dist/Brother_PrinterSwitch_v2.0.exe

文件
----
- PrinterSwitch.ps1   主程序（PowerShell 5.1 + WinForms）
- build.py            纯 Python 打包脚本（无需 binutils / Pillow）
- README.md           GitHub 项目说明
- README_V2.0.txt     本说明
- docs\               图文使用说明书（docs\使用说明.md）与界面截图
- dist\               打包输出目录，当前版本：dist\Brother_PrinterSwitch_v2.0.exe
- backup_v1.7_2026-12-17\   修改前的原始 ps1 / build.py / exe 及 v1.7 末版构建备份

构建
----
在 Windows 上安装 Python 3 后，在本目录执行：

    python build.py

输出：dist\Brother_PrinterSwitch_v2.0.exe

原理：build.py 手写 x64 启动器（MZ/PE、5 个节、导入表、资源节），
将 PrinterSwitch.ps1 以 UTF-8 读取、gzip 压缩、base64 编码后写入
exe 的 .data 节（前后标记 @@BTWLAN-BEGIN@@ / @@BTWLAN-END@@）。
启动器用短命令行拉起隐藏的 powershell.exe，子进程再读取自身 exe 中的载荷并执行。
资源母本依次查找：v1.5 路径 → dist\ 当前版本 → 根目录或备份目录中的历史 exe。

v2.0 相对 v1.9 的变化
---------------------
1. 窗口可自由调整大小：FormBorderStyle 改为 Sizable，MaximizeBox / MinimizeBox 开启，
   AutoScaleMode=None（由布局函数按实际字体测量尺寸，兼容高 DPI）。
   新增 Update-Layout 响应式布局：宽度变化时状态卡片、打印模式、高级设置、
   网络配置、辅助操作、底部按钮行全部按可用宽度重排；高度变化时「运行日志」
   卡片自动伸展 / 收缩；最小窗口尺寸由实测文本宽度动态计算（100% DPI 约
   836x622），缩小时夹紧到最小尺寸，按钮文字不会被截断。
2. 修复文字遮挡 / 截断：状态标题、「已选择」、详情标签按 MeasureString 实测
   换行高度自动撑高状态卡片（三行探测详情完整显示）；卡片标题右侧提示与
   单行文本启用省略号裁剪；配置标签宽度与输入框位置按实测文本宽度排布；
   展开 / 收起高级设置时窗口高度按实测增量调整，并先重置 MinimumSize
   避免旧最小高度把窗口夹在展开高度。
3. GitHub 图标：Octocat 矢量标志用 WPF Geometry 预渲染为 128px 透明 PNG
   （墨色 / 白色两套），base64 内嵌脚本，运行时高质量缩放；右上角改为
   白色圆角胶囊按钮「GitHub 项目与下载」（图标 + 文字，悬停变色），
   下方新增浅蓝圆角版本徽章 V2.0。
4. 视觉细节：主按钮改为蓝色纵向渐变（GradientEnd 顶部亮蓝 → BackColor
   底部深蓝），悬停同时加深；品牌图标改为渐变圆角方块；打印模式 / 网络
   配置卡片标题右侧新增灰色说明提示；日志区升级为独立「运行日志」卡片；
   「高级设置」标题条左侧加齿轮图标。
5. 打包：VERSION=2.0，输出 dist\Brother_PrinterSwitch_v2.0.exe（122880 字节），
   版本资源写入 2.0.0.0 / PrinterSwitchV20。

配置
----
默认参数位于 PrinterSwitch.ps1 的 $cfg / $names / $driver：
  LAN IP 192.168.10.112、Direct IP 192.168.118.1、
  LAN Wi-Fi 1117、Direct Wi-Fi DIRECT-ACDCP-T725DW_BRf6d0、
  无线接口 WLAN，LPR 队列 BINARY_P1 / TCP 515。
