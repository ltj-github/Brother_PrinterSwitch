Brother PrinterSwitch v2.1 说明
================================

项目地址：https://github.com/ltj-github/Brother_PrinterSwitch
下载地址：https://github.com/ltj-github/Brother_PrinterSwitch/raw/main/dist/Brother_PrinterSwitch_v2.1.exe

文件
----
- PrinterSwitch.ps1   主程序（PowerShell 5.1 + WinForms）
- build.py            纯 Python 打包脚本（无需 binutils / Pillow）
- README.md           GitHub 项目说明
- README_V2.1.txt     本说明
- docs\               图文使用说明书（docs\使用说明.md）与界面截图
- dist\               打包输出目录，当前版本：dist\Brother_PrinterSwitch_v2.1.exe
- backup_v1.7_2026-12-17\   修改前的原始 ps1 / build.py / exe 及 v1.7 末版构建备份

构建
----
在 Windows 上安装 Python 3 后，在本目录执行：

    python build.py

输出：dist\Brother_PrinterSwitch_v2.1.exe

原理：build.py 手写 x64 启动器（MZ/PE、5 个节、导入表、资源节），
将 PrinterSwitch.ps1 以 UTF-8 读取、gzip 压缩、base64 编码后写入
exe 的 .data 节（前后标记 @@BTWLAN-BEGIN@@ / @@BTWLAN-END@@）。
启动器用短命令行拉起隐藏的 powershell.exe，子进程再读取自身 exe 中的载荷并执行。
资源母本依次查找：v1.5 路径 → dist\ 当前版本 → 根目录或备份目录中的历史 exe。

v2.1 相对 v2.0 的变化（修复 Word 未响应 / 卡死风险）
--------------------------------------------------
1. 背景：本机 Application 日志在 2026-12-18 13:00:01、13:01:21 记录两次
   WINWORD.EXE Application Hang（1002，其中一次为 AppHangXProcB1 跨进程挂起，
   分别挂起 76 / 66 秒后被系统关闭）。旧版 wordPushBody 在后台无消息泵的
   STA runspace 里同步调用 GetActiveObject('Word.Application') 并读写
   ActivePrinter，且先读旧 ActivePrinter（旧队列在切换 Wi-Fi 后可能已不可达），
   失败还会连试 3 次；若 Word 卡住等待该线程，会形成跨进程互等。
2. 推送前检查：系统默认确认后再等 0.7 秒让变更广播结算；无 WINWORD 进程直接
   跳过；Word Responding=False 时最多等 2.5 秒恢复，仍忙则跳过；Word 主窗口
   被禁用（显示模态对话框）则跳过。以上均不发送任何 COM 调用。
3. 推送方式：COM 调用（GetActiveObject + ActivePrinter 赋值 + 回读确认）移入
   独立 powershell.exe 子进程执行（-STA -EncodedCommand），主进程
   WaitForExit(4500)；超时即 Kill 子进程并记录 timeout，Word 等待被断开、
   工具后台任务不会被拖死。不再读取旧 ActivePrinter，直接设置后回读新值；
   不再 3 次重试；释放 COM 对象（FinalReleaseComObject）。
4. 后台任务：wordpush 不再使用 STA runspace，统一 MTA；Btwlan 类新增
   user32 IsWindowEnabled 声明用于模态对话框检测。
5. 日志：写明跳过原因 no-word / word-busy / word-modal / timeout。
6. 打包：VERSION=2.1，输出 dist\Brother_PrinterSwitch_v2.1.exe（126976 字节），
   版本资源写入 2.1.0.0 / PrinterSwitchV21。

配置
----
默认参数位于 PrinterSwitch.ps1 的 $cfg / $names / $driver：
  LAN IP 192.168.10.112、Direct IP 192.168.118.1、
  LAN Wi-Fi 1117、Direct Wi-Fi DIRECT-ACDCP-T725DW_BRf6d0、
  无线接口 WLAN，LPR 队列 BINARY_P1 / TCP 515。
