$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
# Hidden PowerShell has no console; netsh then emits UTF-8 while the console decoder defaults to the OEM code page.
# Force UTF-8 so any netsh fallback output is decoded correctly instead of turning into mojibake.
try {[Console]::OutputEncoding=New-Object System.Text.UTF8Encoding($false)} catch {}
# Anti-aliased rounded controls: Region clipping is 1-bit (jagged); these paint with GDI+ smoothing instead.
try {
Add-Type -ReferencedAssemblies 'System.Windows.Forms','System.Drawing' -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;
public class RoundPanel : Panel {
 public int Radius = 10;
 public Color BorderColor = Color.FromArgb(226,232,240);
 public bool DrawBorder = true;
 public string CenterText = "";
 public RoundPanel(){
  SetStyle(ControlStyles.AllPaintingInWmPaint|ControlStyles.OptimizedDoubleBuffer|ControlStyles.UserPaint|ControlStyles.ResizeRedraw, true);
 }
 static GraphicsPath MakePath(RectangleF r,float rad){
  float d=rad*2f; var p=new GraphicsPath();
  p.AddArc(r.X,r.Y,d,d,180,90);
  p.AddArc(r.Right-d,r.Y,d,d,270,90);
  p.AddArc(r.Right-d,r.Bottom-d,d,d,0,90);
  p.AddArc(r.X,r.Bottom-d,d,d,90,90);
  p.CloseFigure(); return p;
 }
 protected override void OnPaint(PaintEventArgs e){
  var g=e.Graphics;
  g.SmoothingMode=SmoothingMode.AntiAlias; g.PixelOffsetMode=PixelOffsetMode.HighQuality;
  Color outer=(Parent!=null)?Parent.BackColor:BackColor;
  using(var ob=new SolidBrush(outer)) g.FillRectangle(ob,ClientRectangle);
  float rad=Math.Min((float)Radius,Math.Min(Width,Height)/2f);
  using(var path=MakePath(new RectangleF(0.5f,0.5f,Width-1f,Height-1f),rad))
  using(var b=new SolidBrush(BackColor)){
   g.FillPath(b,path);
   if(DrawBorder){ using(var pen=new Pen(BorderColor,1f)) g.DrawPath(pen,path); }
  }
  if(CenterText.Length>0){
   g.TextRenderingHint=System.Drawing.Text.TextRenderingHint.AntiAliasGridFit;
   using(var sf=new StringFormat()){ sf.Alignment=StringAlignment.Center; sf.LineAlignment=StringAlignment.Center;
    using(var tb=new SolidBrush(ForeColor)) g.DrawString(CenterText,Font,tb,new RectangleF(0,0,Width,Height),sf);
   }
  }
  base.OnPaint(e);
 }
}
public class RoundButton : Button {
 public int Radius = 6;
 public Color BorderColor = Color.FromArgb(208,219,232);
 public bool ShowBorder = true;
 public bool LeftAlign = false;
 public Color GradientEnd = Color.Empty;
 bool hover=false;
 public RoundButton(){
  SetStyle(ControlStyles.UserPaint|ControlStyles.AllPaintingInWmPaint|ControlStyles.OptimizedDoubleBuffer|ControlStyles.ResizeRedraw, true);
  FlatStyle=FlatStyle.Flat; FlatAppearance.BorderSize=0;
 }
 protected override void OnMouseEnter(EventArgs e){ hover=true; Invalidate(); base.OnMouseEnter(e); }
 protected override void OnMouseLeave(EventArgs e){ hover=false; Invalidate(); base.OnMouseLeave(e); }
 static GraphicsPath MakePath(RectangleF r,float rad){
  float d=rad*2f; var p=new GraphicsPath();
  p.AddArc(r.X,r.Y,d,d,180,90);
  p.AddArc(r.Right-d,r.Y,d,d,270,90);
  p.AddArc(r.Right-d,r.Bottom-d,d,d,0,90);
  p.AddArc(r.X,r.Bottom-d,d,d,90,90);
  p.CloseFigure(); return p;
 }
 static Color Shift(Color c,int delta){
  int rr=Math.Max(0,Math.Min(255,c.R+delta)); int gg=Math.Max(0,Math.Min(255,c.G+delta)); int bb=Math.Max(0,Math.Min(255,c.B+delta));
  return Color.FromArgb(rr,gg,bb);
 }
 protected override void OnPaint(PaintEventArgs pevent){
  var g=pevent.Graphics;
  g.SmoothingMode=SmoothingMode.AntiAlias; g.PixelOffsetMode=PixelOffsetMode.HighQuality;
  Color outer=(Parent!=null)?Parent.BackColor:BackColor;
  using(var ob=new SolidBrush(outer)) g.FillRectangle(ob,ClientRectangle);
  Color fill=Enabled?BackColor:Color.FromArgb(238,242,247);
  Color fill2=(Enabled && !GradientEnd.IsEmpty)?GradientEnd:Color.Empty;
  if(Enabled && hover){ fill=Shift(fill,-10); if(!fill2.IsEmpty) fill2=Shift(fill2,-10); }
  float rad=Math.Min((float)Radius,Math.Min(Width,Height)/2f);
  using(var path=MakePath(new RectangleF(0.5f,0.5f,Width-1f,Height-1f),rad))
  {
   if(!fill2.IsEmpty){
    using(var gb=new LinearGradientBrush(new RectangleF(0,0,Width,Height+1),fill2,fill,90f)) g.FillPath(gb,path);
   } else {
    using(var b=new SolidBrush(fill)) g.FillPath(b,path);
   }
   if(ShowBorder){ using(var pen=new Pen(Enabled?BorderColor:Color.FromArgb(226,232,240),1f)) g.DrawPath(pen,path); }
  }
  Color fg=Enabled?ForeColor:Color.FromArgb(148,163,184);
  g.TextRenderingHint=System.Drawing.Text.TextRenderingHint.AntiAliasGridFit;
  Image img=Image;
  float tw=0f;
  using(var mf=new StringFormat()){ mf.FormatFlags=StringFormatFlags.NoWrap; tw=g.MeasureString(Text,Font,2000,mf).Width; }
  int iw=img!=null?img.Width:0; int ih=img!=null?img.Height:0;
  int gap=(img!=null&&Text.Length>0)?6:0;
  int total=iw+gap+(int)Math.Ceiling(tw);
  int x=LeftAlign?12:Math.Max(6,(Width-total)/2);
  if(img!=null){ g.InterpolationMode=InterpolationMode.HighQualityBicubic; g.DrawImage(img,x,(Height-ih)/2,iw,ih); x+=iw+gap; }
  using(var sf=new StringFormat()){
   sf.Alignment=StringAlignment.Near; sf.LineAlignment=StringAlignment.Center; sf.FormatFlags=StringFormatFlags.NoWrap; sf.Trimming=StringTrimming.EllipsisCharacter;
   using(var tb=new SolidBrush(fg)) g.DrawString(Text,Font,tb,new RectangleF(x,0,Math.Max(10,Width-x-6),Height),sf);
  }
 }
}
public class AaaLabel : Label {
 public bool Ellipsis = false;
 public AaaLabel(){
  SetStyle(ControlStyles.UserPaint|ControlStyles.AllPaintingInWmPaint|ControlStyles.OptimizedDoubleBuffer|ControlStyles.ResizeRedraw|ControlStyles.SupportsTransparentBackColor, true);
  BackColor=Color.Transparent;
 }
 protected override void OnPaint(PaintEventArgs e){
  var g=e.Graphics;
  g.SmoothingMode=SmoothingMode.AntiAlias; g.TextRenderingHint=System.Drawing.Text.TextRenderingHint.AntiAliasGridFit; g.PixelOffsetMode=PixelOffsetMode.HighQuality;
  if(BackColor.A>0){ using(var b=new SolidBrush(BackColor)) g.FillRectangle(b,ClientRectangle); }
  using(var sf=new StringFormat()){
   switch(TextAlign){
    case ContentAlignment.TopLeft: sf.Alignment=StringAlignment.Near; sf.LineAlignment=StringAlignment.Near; break;
    case ContentAlignment.TopCenter: sf.Alignment=StringAlignment.Center; sf.LineAlignment=StringAlignment.Near; break;
    case ContentAlignment.TopRight: sf.Alignment=StringAlignment.Far; sf.LineAlignment=StringAlignment.Near; break;
    case ContentAlignment.MiddleLeft: sf.Alignment=StringAlignment.Near; sf.LineAlignment=StringAlignment.Center; break;
    case ContentAlignment.MiddleCenter: sf.Alignment=StringAlignment.Center; sf.LineAlignment=StringAlignment.Center; break;
    case ContentAlignment.MiddleRight: sf.Alignment=StringAlignment.Far; sf.LineAlignment=StringAlignment.Center; break;
    case ContentAlignment.BottomLeft: sf.Alignment=StringAlignment.Near; sf.LineAlignment=StringAlignment.Far; break;
    case ContentAlignment.BottomCenter: sf.Alignment=StringAlignment.Center; sf.LineAlignment=StringAlignment.Far; break;
    default: sf.Alignment=StringAlignment.Far; sf.LineAlignment=StringAlignment.Far; break;
   }
   if(Ellipsis){ sf.FormatFlags=StringFormatFlags.NoWrap; sf.Trimming=StringTrimming.EllipsisCharacter; }
   using(var br=new SolidBrush(ForeColor)) g.DrawString(Text,Font,br,new RectangleF(0,0,Width,Height),sf);
  }
 }
}
public class UsbWatcher : NativeWindow {
 public static event EventHandler Changed;
 public void Hook(){
  if(Handle==IntPtr.Zero){
   var cp=new CreateParams(); cp.Caption="BtwUsbWatch";
   CreateHandle(cp);
  }
 }
 public void Unhook(){ try{ if(Handle!=IntPtr.Zero) DestroyHandle(); }catch{} }
 protected override void WndProc(ref Message m){
  if(m.Msg==0x0219){
   int ev=m.WParam.ToInt32() & 0xFFFF;
   if(ev==0x0007 || ev==0x8000 || ev==0x8004){
    var h=Changed;
    if(h!=null){ try{ h(null,EventArgs.Empty); }catch{} }
   }
  }
  base.WndProc(ref m);
 }
}
'@
} catch {}
$driver='Brother DCP-T725DW Printer'
$names=@{LAN='Brother T725DW-LAN';Direct='Brother T725DW-Direct'}
$cfgDir=Join-Path $env:LOCALAPPDATA 'BrotherPrinterSwitchEXE'
$cfgPath=Join-Path $cfgDir 'config.json'
$defaults=@('192.168.10.112','192.168.118.1','1117','DIRECT-ACDCP-T725DW_BRf6d0','WLAN','0')
$cfg=$defaults.Clone()
try {
 $saved=Get-Content -LiteralPath $cfgPath -Raw | ConvertFrom-Json
 if($saved -is [array] -and $saved.Count -ge 5 -and $saved.Count -le 6){for($i=0;$i -lt $saved.Count;$i++){if($saved[$i] -ne $null -and [string]$saved[$i] -ne ''){$cfg[$i]=[string]$saved[$i]}}}
} catch {}
$script:autoUsbOn=if($cfg.Count -ge 6 -and [string]$cfg[5] -eq '1'){'1'}else{'0'}
try {
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
using System.Collections.Generic;
using System.Net.NetworkInformation;
public static class Btwlan {
 [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);
 [DllImport("wlanapi.dll")] static extern uint WlanOpenHandle(uint v,IntPtr r,out uint n,out IntPtr h);
 [DllImport("wlanapi.dll")] static extern uint WlanEnumInterfaces(IntPtr h,IntPtr r,out IntPtr p);
 [DllImport("wlanapi.dll")] static extern uint WlanScan(IntPtr h,ref Guid g,IntPtr ssid,IntPtr ie,IntPtr reserved);
 [DllImport("wlanapi.dll")] static extern uint WlanQueryInterface(IntPtr h,ref Guid g,uint op,IntPtr r,out uint size,out IntPtr d,IntPtr t);
 [DllImport("wlanapi.dll")] static extern uint WlanGetProfileList(IntPtr h,ref Guid g,IntPtr r,out IntPtr list);
 [DllImport("wlanapi.dll")] static extern uint WlanGetProfile(IntPtr h,ref Guid g,[MarshalAs(UnmanagedType.LPWStr)] string name,IntPtr r,out IntPtr xml,out uint flags,out uint access);
 [DllImport("wlanapi.dll")] static extern uint WlanConnect(IntPtr h,ref Guid g,ref WLAN_CONNECTION_PARAMETERS p,IntPtr r);
 [DllImport("wlanapi.dll")] static extern uint WlanGetAvailableNetworkList(IntPtr h,ref Guid g,uint flags,IntPtr r,out IntPtr list);
 [DllImport("wlanapi.dll")] static extern void WlanFreeMemory(IntPtr p);
 [DllImport("wlanapi.dll")] static extern uint WlanCloseHandle(IntPtr h,IntPtr r);
 [StructLayout(LayoutKind.Sequential)] struct DOT11_SSID { public int uSsidLen; [MarshalAs(UnmanagedType.ByValArray,SizeConst=32)] public byte[] ucSsid; }
 [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)] struct WLAN_CONNECTION_PARAMETERS { public int wlanConnectionMode; [MarshalAs(UnmanagedType.LPWStr)] public string strProfile; public IntPtr pDot11Ssid; public IntPtr pDesiredBssidList; public int dot11BssType; public int dwFlags; }
 public class Link { public string Alias; public string Ssid; }
 static bool FindGuid(string alias,out Guid g){
  g=Guid.Empty;
  foreach(var n in NetworkInterface.GetAllNetworkInterfaces()){ if(n.Name==alias){ Guid id; if(Guid.TryParse(n.Id,out id)){ g=id; return true; } } }
  return false;
 }
 public static uint Scan(string wantedAlias){
  Guid g; if(!FindGuid(wantedAlias,out g))return 0xFFFFFFFF;
  uint ver; IntPtr h; if(WlanOpenHandle(2,IntPtr.Zero,out ver,out h)!=0)return 0xFFFFFFFF;
  try { return WlanScan(h,ref g,IntPtr.Zero,IntPtr.Zero,IntPtr.Zero); } finally { WlanCloseHandle(h,IntPtr.Zero); }
 }
 public static Link[] Links(){
  uint ver; IntPtr h;
  if(WlanOpenHandle(2,IntPtr.Zero,out ver,out h)!=0)throw new Exception("WLAN unavailable");
  IntPtr p=IntPtr.Zero; var list=new List<Link>();
  try {
   if(WlanEnumInterfaces(h,IntPtr.Zero,out p)!=0)throw new Exception("WLAN enumeration failed");
   int count=Marshal.ReadInt32(p);
   for(int i=0;i<count;i++){
    IntPtr q=IntPtr.Add(p,8+i*532);
    var g=(Guid)Marshal.PtrToStructure(q,typeof(Guid));
    string alias=null; foreach(var n in NetworkInterface.GetAllNetworkInterfaces()){ Guid id; if(Guid.TryParse(n.Id,out id)&&id==g){alias=n.Name;break;}}
    if(alias==null)continue;
    uint size; IntPtr d=IntPtr.Zero;
    try {
     uint rc=WlanQueryInterface(h,ref g,7,IntPtr.Zero,out size,out d,IntPtr.Zero);
     if(rc!=0||size<556||Marshal.ReadInt32(d)!=1)continue;
     int len=Marshal.ReadInt32(d,520);if(len<1||len>32)continue;
     byte[] b=new byte[len];Marshal.Copy(IntPtr.Add(d,524),b,0,len);
     list.Add(new Link{Alias=alias,Ssid=Encoding.UTF8.GetString(b)});
    } finally {if(d!=IntPtr.Zero)WlanFreeMemory(d);}
   }
   return list.ToArray();
  } finally {if(p!=IntPtr.Zero)WlanFreeMemory(p);WlanCloseHandle(h,IntPtr.Zero);}
 }
 public static string[] Profiles(string alias){
  Guid g; if(!FindGuid(alias,out g)) return new string[0];
  uint ver; IntPtr h; if(WlanOpenHandle(2,IntPtr.Zero,out ver,out h)!=0) return new string[0];
  IntPtr list=IntPtr.Zero; var res=new List<string>();
  try {
   if(WlanGetProfileList(h,ref g,IntPtr.Zero,out list)!=0) return res.ToArray();
   int n=Marshal.ReadInt32(list);
   for(int i=0;i<n;i++){ string nm=Marshal.PtrToStringUni(IntPtr.Add(list,8+i*516)); if(nm!=null) res.Add(nm); }
   return res.ToArray();
  } finally { if(list!=IntPtr.Zero) WlanFreeMemory(list); WlanCloseHandle(h,IntPtr.Zero); }
 }
 // Resolve a saved profile by the SSID embedded in the profile XML, not by localized netsh text.
 public static string FindProfile(string alias,string ssid){
  Guid g; if(!FindGuid(alias,out g)) return null;
  uint ver; IntPtr h; if(WlanOpenHandle(2,IntPtr.Zero,out ver,out h)!=0) return null;
  IntPtr list=IntPtr.Zero; string exact=null;
  try {
   if(WlanGetProfileList(h,ref g,IntPtr.Zero,out list)!=0) return null;
   int n=Marshal.ReadInt32(list);
   string wantHex=BitConverter.ToString(Encoding.UTF8.GetBytes(ssid)).Replace("-","");
   for(int i=0;i<n;i++){
    string nm=Marshal.PtrToStringUni(IntPtr.Add(list,8+i*516)); if(nm==null) continue;
    if(nm==ssid && exact==null) exact=nm;
    IntPtr xml; uint flags,access;
    if(WlanGetProfile(h,ref g,nm,IntPtr.Zero,out xml,out flags,out access)==0 && xml!=IntPtr.Zero){
     try {
      string s=Marshal.PtrToStringUni(xml);
      int a=s.IndexOf("<SSID>",StringComparison.OrdinalIgnoreCase);
      if(a>=0){ int hx=s.IndexOf("<hex>",a,StringComparison.OrdinalIgnoreCase); int he=hx>=0?s.IndexOf("</hex>",hx,StringComparison.OrdinalIgnoreCase):-1;
       if(hx>=0&&he>hx){ string hex=s.Substring(hx+5,he-hx-5).Trim(); if(string.Equals(hex,wantHex,StringComparison.OrdinalIgnoreCase)) return nm; } }
     } finally { WlanFreeMemory(xml); }
    }
   }
   return exact;
  } catch { return exact; } finally { if(list!=IntPtr.Zero) WlanFreeMemory(list); WlanCloseHandle(h,IntPtr.Zero); }
 }
 public static string[] Available(string alias){
  Guid g; if(!FindGuid(alias,out g)) return new string[0];
  uint ver; IntPtr h; if(WlanOpenHandle(2,IntPtr.Zero,out ver,out h)!=0) return new string[0];
  IntPtr list=IntPtr.Zero; var res=new List<string>();
  try {
   if(WlanGetAvailableNetworkList(h,ref g,0,IntPtr.Zero,out list)!=0) return res.ToArray();
   int n=Marshal.ReadInt32(list);
   for(int i=0;i<n;i++){
    IntPtr it=IntPtr.Add(list,8+i*628);
    int len=Marshal.ReadInt32(it,512);
    if(len>0&&len<=32){ byte[] b=new byte[len]; Marshal.Copy(IntPtr.Add(it,516),b,0,len); int q=Marshal.ReadInt32(it,604); res.Add(Encoding.UTF8.GetString(b)+"|"+q); }
   }
   return res.ToArray();
  } finally { if(list!=IntPtr.Zero) WlanFreeMemory(list); WlanCloseHandle(h,IntPtr.Zero); }
 }
 public static bool IsVisible(string alias,string ssid){
  foreach(var s in Available(alias)){ int k=s.LastIndexOf('|'); if(k>0 && s.Substring(0,k)==ssid) return true; }
  return false;
 }
 public static uint Connect(string alias,string profile,string ssid){
  Guid g; if(!FindGuid(alias,out g)) return 0xFFFFFFFF;
  uint ver; IntPtr h; if(WlanOpenHandle(2,IntPtr.Zero,out ver,out h)!=0) return 0xFFFFFFFF;
  IntPtr sp=IntPtr.Zero;
  try {
   byte[] b=Encoding.UTF8.GetBytes(ssid);
   DOT11_SSID ds=new DOT11_SSID(); ds.uSsidLen=b.Length; ds.ucSsid=new byte[32]; Array.Copy(b,ds.ucSsid,Math.Min(b.Length,32));
   sp=Marshal.AllocHGlobal(Marshal.SizeOf(typeof(DOT11_SSID)));
   Marshal.StructureToPtr(ds,sp,false);
   WLAN_CONNECTION_PARAMETERS cp=new WLAN_CONNECTION_PARAMETERS();
   cp.wlanConnectionMode=0; cp.strProfile=profile; cp.pDot11Ssid=sp; cp.pDesiredBssidList=IntPtr.Zero; cp.dot11BssType=1; cp.dwFlags=0;
   return WlanConnect(h,ref g,ref cp,IntPtr.Zero);
  } finally { if(sp!=IntPtr.Zero) Marshal.FreeHGlobal(sp); WlanCloseHandle(h,IntPtr.Zero); }
 }
}
'@
} catch {}
$setupCode=@'
param([string]$lan,[string]$direct)
$ErrorActionPreference='Stop'
$d='Brother DCP-T725DW Printer'
if(-not (Get-PrinterDriver -Name $d -ErrorAction SilentlyContinue)){throw '未安装 Brother DCP-T725DW Printer 官方打印驱动。'}
function Ensure([string]$name,[string]$port,[string]$ip){
 function MatchPort($p,[string]$ip){
  if(-not $p){return $false}
  return ([string]$p.PrinterHostAddress -eq $ip -and [string]$p.LprQueueName -eq 'BINARY_P1' -and [string]$p.Protocol -eq 'LPR')
 }
 $p=Get-PrinterPort -Name $port -ErrorAction SilentlyContinue
 if($p -and -not (MatchPort $p $ip)){$port+='_'+$ip.Replace('.','_');$p=Get-PrinterPort -Name $port -ErrorAction SilentlyContinue}
 if($p -and -not (MatchPort $p $ip)){throw "端口 $port 存在但配置不匹配，请检查端口。"}
 if(-not $p){Add-PrinterPort -Name $port -LprHostAddress $ip -LprQueueName 'BINARY_P1'}
 $p=Get-PrinterPort -Name $port
 if(-not (MatchPort $p $ip)){throw "无法验证 $port 的 LPR 配置。"}
 $p=Get-Printer -Name $name -ErrorAction SilentlyContinue
 if($p -and $p.PortName -match '^USB\d+$'){throw "同名队列 $name 当前绑定在 USB 端口，未做任何修改。"}
 $q=Get-Printer -Name $name -ErrorAction SilentlyContinue
 if(-not $q){Add-Printer -Name $name -DriverName $d -PortName $port}
 else {
  if($q.DriverName -ne $d){throw "同名队列 $name 使用其他驱动，原队列未更改。"}
  if($q.PortName -ne $port){
   if(@(Get-PrintJob -PrinterName $name).Count -gt 0){throw "$name 仍有打印任务，未修改端口。"}
   Set-Printer -Name $name -PortName $port
  }
 }
 $q=Get-Printer -Name $name
 if($q.PortName -ne $port -or $q.DriverName -ne $d){throw "无法验证打印队列 $name"}
}
Ensure 'Brother T725DW-LAN' 'Brother_LAN' $lan
Ensure 'Brother T725DW-Direct' 'Brother_Direct' $direct
'@
# ---------------------------------------------------------------------------
# Pure helper library. It is dot-sourced on the UI thread AND prepended to every
# background runspace task so that no network/WMI/netsh call ever runs on the
# UI thread (v1.8: fixes "not responding" freezes).
# ---------------------------------------------------------------------------
$libText=@'
try { Add-Type -AssemblyName System.Management -ErrorAction SilentlyContinue } catch {}
function Get-Links {
 $a=@()
 try {$a=@([Btwlan]::Links())} catch {}
 if($a.Count -gt 0){return $a}
 try {
  $lines=& netsh.exe wlan show interfaces 2>&1
  $alias=''
  foreach($line in $lines){
   if([string]$line -match '^\s*(?:Name|名称)\s*:\s*(.*?)\s*$'){$alias=$Matches[1]}
   elseif([string]$line -match '^\s*SSID\s*:\s*(.*?)\s*$' -and $alias){[pscustomobject]@{Alias=$alias;Ssid=$Matches[1]}}
  }
 } catch {}
}
function Get-IPv4([string]$alias) {
 try {
  $nic=[Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()|Where-Object {$_.Name -eq $alias -and $_.OperationalStatus -eq 'Up'}|Select-Object -First 1
  if($nic){$nic.GetIPProperties().UnicastAddresses|Where-Object {$_.Address.AddressFamily -eq 'InterNetwork' -and $_.Address.ToString() -notlike '169.254.*'}|ForEach-Object {$_.Address.ToString()}}
 } catch {}
}
function Get-SubnetIPs([string]$alias,[string]$target){
 $dest=[Net.IPAddress]::Parse($target).GetAddressBytes()
 foreach($nic in [Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()){
  if($nic.Name -ne $alias -or $nic.OperationalStatus -ne 'Up'){continue}
  foreach($u in $nic.GetIPProperties().UnicastAddresses){
   if($u.Address.AddressFamily -ne 'InterNetwork' -or $u.Address.ToString() -like '169.254.*'){continue}
   $bytes=$u.Address.GetAddressBytes();$mask=$u.IPv4Mask.GetAddressBytes();$ok=$true
   for($j=0;$j -lt 4;$j++){if(($bytes[$j] -band $mask[$j]) -ne ($dest[$j] -band $mask[$j])){$ok=$false}}
   if($ok){$u.Address.ToString()}
  }
 }
}
function Find-Alias([string]$ip){
 foreach($nic in [Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()){
  foreach($u in $nic.GetIPProperties().UnicastAddresses){if($u.Address.ToString() -eq $ip){return $nic.Name}}
 }
 return '未知接口'
}
# Non-blocking (bounded) TCP probe. Never pumps the message loop, so it is safe in background runspaces.
function Probe([string]$ip,[string]$source='',[int]$timeout=950) {
 $c=$null
 try {
  if($source){$ep=[Net.IPEndPoint]::new([Net.IPAddress]::Parse($source),0);$c=[Net.Sockets.TcpClient]::new($ep)}
  else {$c=[Net.Sockets.TcpClient]::new([Net.Sockets.AddressFamily]::InterNetwork)}
  $t=$c.ConnectAsync($ip,515)
  $done=$false
  try { $done=$t.Wait($timeout) } catch { $done=$true }
  if($done -and $t.Status -eq 'RanToCompletion' -and $c.Connected){
   $local=$c.Client.LocalEndPoint.Address.ToString()
   return [pscustomobject]@{OK=$true;IP=$local;Alias=(Find-Alias $local)}
  }
 } catch {} finally {if($c){$c.Dispose()}}
 return [pscustomobject]@{OK=$false;IP='';Alias=''}
}
function Get-Mode {
 $links=@(Get-Links)
 $link=$links|Where-Object {$_.Alias -eq $cfg[4]}|Select-Object -First 1
 if($link -and $link.Ssid -ceq $cfg[3]){return 'Direct'}
 if($link -and $link.Ssid -ceq $cfg[2]){return 'LAN'}
 return ''
}
function Assess([string]$mode){
 $idx=0;if($mode -eq 'Direct'){$idx=1}
 $ip=$cfg[$idx];$expected=$cfg[$idx+2]
 $links=@(Get-Links)
 $link=$links|Where-Object {$_.Alias -eq $cfg[4]}|Select-Object -First 1
 $ssid='未检测到';if($link){$ssid=$link.Ssid}
 $wifi=($ssid -ceq $expected)
 $ips=@(Get-SubnetIPs $cfg[4] $ip)
 $physical=$false;$physicalIP=''
 if($wifi){foreach($src in $ips){$p=Probe $ip $src 900;if($p.OK){$physical=$true;$physicalIP=$src;break}}}
 $system=Probe $ip '' 2500
 $after=@(Get-Links)|Where-Object {$_.Alias -eq $cfg[4]}|Select-Object -First 1
 $currentIPs=@(Get-IPv4 $cfg[4])
 $confirmed=($after -and $after.Ssid -ceq $expected -and @(Get-SubnetIPs $cfg[4] $ip).Count -gt 0)
 if($after){$ssid=$after.Ssid}else{$ssid='未检测到'}
 $virtual=($system.OK -and $system.Alias -ne $cfg[4])
 $sourceText='不通';if($physical){$sourceText=$physicalIP+' / TCP 通过'}
 $routeText='不通';if($system.OK){$routeText=$system.Alias+' / '+$system.IP+' / TCP 通过'}
 $ready=($confirmed -and $system.OK)
 if(-not $confirmed){$headline='未确认目标 Wi-Fi 与同网段 IPv4'}
 elseif(-not $system.OK){$headline='Wi-Fi 已连接 · 系统 TCP 515 未通过'}
 elseif($virtual -or -not $physical){$headline='系统路由可达 · 需打印测试验证'}
 else {$headline='Wi-Fi 和 TCP 515 已就绪 · 待实际打印'}
 return [pscustomobject]@{Ready=$ready;Physical=$physical;System=$system.OK;Virtual=$virtual;Headline=$headline;SSID=$ssid;IPs=($currentIPs -join ', ');Source=$sourceText;Route=$routeText}
}
function Set-DefaultPrinter([string]$q){
 # Fire-and-forget: printui /y exits in ~0.3s; never block the UI or worker waiting for the spooler.
 try {
  Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\rundll32.exe') -ArgumentList ('printui.dll,PrintUIEntry /y /n "'+$q+'"') -WindowStyle Hidden
  return [pscustomobject]@{OK=$true;Message='已请求设为默认打印机：'+$q}
 } catch {}
 return [pscustomobject]@{OK=$false;Message='默认打印机设置失败，仍可定向打印：'+$q}
}
function Get-DefaultPrinterName {
 try {
  $s=New-Object System.Management.ManagementObjectSearcher('SELECT Name FROM Win32_Printer WHERE Default=True')
  foreach($o in $s.Get()){ return [string]$o['Name'] }
 } catch {}
 return ''
}
function Get-LegacyDefaultMode {
 try {
  $k=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Microsoft\Windows NT\CurrentVersion\Windows',$false)
  if($k){
   try { $v=$k.GetValue('LegacyDefaultPrinterMode',$null) } finally { $k.Close() }
   if($null -ne $v){ return [int]$v }
  }
 } catch {}
 return -1
}
function Test-DriverInstalled([string]$name=$driver){
 if(-not $name){return $false}
 try {
  $d=Get-PrinterDriver -Name $name -ErrorAction SilentlyContinue
  if($d){return $true}
 } catch {}
 try {
  $c=Get-CimInstance Win32_PrinterDriver -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq $name -or $_.Name -like ($name+' *') } | Select-Object -First 1
  if($c){return $true}
 } catch {}
 try {
  $p=Get-Printer -ErrorAction SilentlyContinue | Where-Object { $_.DriverName -eq $name } | Select-Object -First 1
  if($p){return $true}
 } catch {}
 return $false
}
function Check-Queue([string]$mode){
 try { Import-Module PrintManagement -ErrorAction SilentlyContinue } catch {}
 $q=Get-Printer -Name $names[$mode] -ErrorAction SilentlyContinue
 if(-not $q -or $q.DriverName -ne $driver){throw '打印队列或驱动未配置。请点击「自动配置」。'}
 $p=Get-PrinterPort -Name $q.PortName -ErrorAction SilentlyContinue
 $index=0;if($mode -eq 'Direct'){$index=1}
 if(-not $p -or [string]$p.PrinterHostAddress -ne $cfg[$index] -or [string]$p.LprQueueName -ne 'BINARY_P1' -or [string]$p.Protocol -ne 'LPR'){throw '打印队列端口与 IP 设置不一致，请先自动配置。'}
 return $q.Name
}
# USB 三层判定：设备层(PnP) → 队列层(USB 端口 + 官方驱动或 Brother 名称) → 在线层(WorkOffline/PrinterStatus)
function Get-UsbState {
 $qs=@();$dev=$false;$err=''
 try {
  $all=@(Get-CimInstance Win32_Printer -ErrorAction Stop)
  foreach($p in $all){
   $port=[string]$p.PortName
   if($port -notmatch '^USB\d+$'){continue}
   $dn=[string]$p.DriverName;$nm=[string]$p.Name
   $isBrother=($dn -eq $driver) -or ($nm -like '*Brother*') -or ($nm -like '*DCP-T725*') -or ($dn -like '*Brother*')
   if(-not $isBrother){continue}
   $off=[bool]$p.WorkOffline
   $st=[int]$p.PrinterStatus
   if($st -eq 7){$off=$true}
   $official=($dn -eq $driver)
   $rank=1;if($official){$rank=0}
   $qs+=[pscustomobject]@{Name=$nm;Driver=$dn;Port=$port;Offline=$off;Status=$st;Official=$official;Rank=$rank}
  }
 } catch { $err=$_.Exception.Message }
 if($qs.Count -eq 0){
  try { $d=@(Get-CimInstance Win32_PnPEntity -Filter "PNPDeviceID LIKE 'USB\\VID_04F9%'" -ErrorAction Stop); if($d.Count -gt 0){$dev=$true} } catch {}
 }
 $sorted=@($qs | Sort-Object @{Expression={[bool]$_.Offline};Ascending=$true}, @{Expression={[int]$_.Rank};Ascending=$true}, @{Expression={$_.Name.Length};Ascending=$true}, @{Expression={$_.Name};Ascending=$true})
 $best='';$online=$false;$offline=$false
 if($sorted.Count -gt 0){
  $best=[string]$sorted[0].Name
  $online=(-not [bool]$sorted[0].Offline)
  $offline=(-not $online)
 }
 return [pscustomobject]@{Device=$dev;Queues=$sorted;Count=$sorted.Count;Best=$best;Online=$online;Offline=$offline;Error=$err}
}
function Get-UsbHint($usb){
 if(-not $usb){return ''}
 if($usb.Online){return ('USB 打印机在线：'+$usb.Best)}
 if(@($usb.Queues).Count -gt 0){return ('USB 队列离线：'+$usb.Best+'（请检查数据线或打印机电源）')}
 if($usb.Device){return '已检测到 Brother USB 设备，但还没有可用的 USB 打印队列（请稍等系统安装驱动，或安装官方驱动）'}
 return '未检测到 Brother USB 设备（请插上数据线并打开打印机电源）'
}
'@
. ([scriptblock]::Create($libText))
# ---------------------------------------------------------------- task bodies
$switchBody=@'
function Say([string]$m){ try { $logQueue.Enqueue([string]$m) } catch {} }
function Stage([string]$title,[string]$detail){ try { $logQueue.Enqueue([string][char]1+'STAGE'+[string][char]1+$title+[string][char]1+$detail) } catch {} }
function Is-TargetConnected { try { return (@([Btwlan]::Links() | Where-Object {$_.Alias -eq $alias -and $_.Ssid -ceq $ssid}).Count -gt 0) } catch { return $false } }
try {
 $q=Check-Queue $mode
 if(Is-TargetConnected){
  Say ('当前已连接目标 Wi-Fi：'+$ssid+'，开始验证打印通道')
  Stage ('Wi-Fi 已连接：'+$ssid) ('正在验证打印通道（'+$mode+' / TCP 515）…')
 } else {
  $profile=$null
  try { $profile=[Btwlan]::FindProfile($alias,$ssid) } catch { Say ('读取 Wi-Fi 配置文件失败：'+$_.Exception.Message) }
  if($profile){ Say ('已找到保存的 Wi-Fi 配置文件：'+$profile) }
  else { Say ('未找到与 SSID 匹配的已保存配置文件：'+$ssid+'（将尝试按 SSID 直接连接）') }
  $connected=$false
  for($attempt=1;$attempt -le 6;$attempt++){
   if(Is-TargetConnected){$connected=$true;break}
   Stage ('正在搜索 Wi-Fi：'+$ssid) ('第 '+$attempt+'/6 轮：正在扫描无线网络…')
   Say ('第 '+$attempt+' 轮：主动扫描 '+$alias)
   $scanRc=-1
   try { $scanRc=[Btwlan]::Scan($alias) } catch { Say ('WlanScan 异常：'+$_.Exception.Message) }
   $visible=$false
   $clock=[Diagnostics.Stopwatch]::StartNew()
   while($clock.Elapsed.TotalSeconds -lt 5){
    if(Is-TargetConnected){$connected=$true;break}
    try { if([Btwlan]::IsVisible($alias,$ssid)){$visible=$true;break} } catch {}
    Start-Sleep -Milliseconds 300
   }
   if($connected){break}
   $seen=$(if($visible){'已发现 '+$ssid}else{'暂未发现 '+$ssid})
   Say ('扫描结果：'+$seen+'（WlanScan='+$scanRc+'）')
   if($profile){
    if($visible){Stage ('正在连接 Wi-Fi：'+$ssid) ('第 '+$attempt+'/6 轮：已发现目标，正在发起连接…')}
    else{Stage ('正在连接 Wi-Fi：'+$ssid) ('第 '+$attempt+'/6 轮：暂未发现目标，仍尝试发起连接…')}
    $rc=[uint32]::MaxValue
    try { $rc=[Btwlan]::Connect($alias,$profile,$ssid) } catch { Say ('WlanConnect 异常：'+$_.Exception.Message) }
    Say ('WlanConnect 返回 '+$rc)
    Stage ('正在连接 Wi-Fi：'+$ssid) ('第 '+$attempt+'/6 轮：已发起连接，等待连接完成…')
    if($rc -ne 0){
     try { $out=& netsh.exe wlan connect "name=$profile" "ssid=$ssid" "interface=$alias" 2>&1; Say ('netsh 备用连接：'+(($out|Out-String).Trim())) } catch { Say ('netsh 备用连接异常：'+$_.Exception.Message) }
    }
   } else {
    Stage ('正在连接 Wi-Fi：'+$ssid) ('第 '+$attempt+'/6 轮：未找到保存的配置，按 SSID 直接连接…')
    try { $out=& netsh.exe wlan connect "name=$ssid" "ssid=$ssid" "interface=$alias" 2>&1; Say ('netsh 连接：'+(($out|Out-String).Trim())) } catch { Say ('netsh 连接异常：'+$_.Exception.Message) }
    Stage ('正在连接 Wi-Fi：'+$ssid) ('第 '+$attempt+'/6 轮：已发起连接，等待连接完成…')
   }
   $clock=[Diagnostics.Stopwatch]::StartNew()
   while($clock.Elapsed.TotalSeconds -lt 9){
    if(Is-TargetConnected){$connected=$true;break}
    Start-Sleep -Milliseconds 300
   }
   if($connected){break}
   Say ('第 '+$attempt+' 轮未连接成功，继续重试')
   Stage ('正在重试连接 Wi-Fi：'+$ssid) ('第 '+$attempt+'/6 轮未成功，准备下一轮…')
  }
  if(-not $connected){
   $msg=$(if($profile){'已完成 6 轮扫描与连接，但仍未确认连接到 '+$ssid+'。'}else{'未找到已保存的 Wi-Fi 配置文件 '+$ssid+'，且按 SSID 直接连接失败。请先在 Windows Wi-Fi 列表中手动连接一次并勾选自动连接。'})
   return [pscustomobject]@{OK=$false;Phase='connect';Message=$msg;Queue=$q;Assessment=$null}
  }
  Say ('已连接到目标 Wi-Fi：'+$ssid)
  Stage ('Wi-Fi 已连接：'+$ssid) ('正在验证打印通道（'+$mode+' / TCP 515）…')
 }
 $clock=[Diagnostics.Stopwatch]::StartNew();$streak=0;$last=$null;$lastLine=''
 while($clock.Elapsed.TotalSeconds -lt 40){
  $a=$null
  try { $a=Assess $mode } catch { $a=$null }
  if($a){
   $last=$a
   if($a.Ready){$streak++}else{$streak=0}
   $line=$a.Headline+'；稳定 '+$streak+'/2；本机 '+(@($a.IPs) -join ',')
   if($line -ne $lastLine){
    Say ('验证 '+$mode+'：'+$line); $lastLine=$line
    Stage ('正在验证打印通道…') ($mode+' · '+$line)
   }
   if($streak -ge 2){
    Say ('打印通道验证通过：'+$a.Headline)
    return [pscustomobject]@{OK=$true;Phase='done';Message='已连接';Queue=$q;Assessment=$a}
   }
  } else { $streak=0 }
  Start-Sleep -Milliseconds 900
 }
 return [pscustomobject]@{OK=$false;Phase='verify';Message='Wi-Fi 已发起连接，但 40 秒内未完成稳定的打印端口验证。';Queue=$q;Assessment=$last}
} catch {
 return [pscustomobject]@{OK=$false;Phase='error';Message=('后台任务异常：'+$_.Exception.Message);Queue='';Assessment=$null}
}
'@
$statusBody=@'
try {
 $m=Get-Mode
 $links=@(Get-Links)
 $usb=Get-UsbState
 $def=Get-DefaultPrinterName
 $um=''
 if($usb.Online -and $usb.Best -and $def -eq $usb.Best){$um='USB'}
 $a=$null
 if($m -and ($force -or $m -ne $lastMode) -and $um -ne 'USB'){ $a=Assess $m }
 $lg=Get-LegacyDefaultMode
 return [pscustomobject]@{OK=$true;Mode=$m;Assess=$a;Links=$links;Default=$def;Legacy=$lg;Usb=$usb;UsbMode=$um;Error=''}
} catch { return [pscustomobject]@{OK=$false;Mode='';Assess=$null;Links=@();Default='';Legacy=-1;Usb=$null;UsbMode='';Error=$_.Exception.Message} }
'@
$wordPushBody=@'
function R([string]$reason,[string]$err=''){ return [pscustomobject]@{OK=$true;Queue=$queue;DefaultConfirmed=$confirmed;Default=$def;Attached=$false;Changed=$false;After='';Skipped=$true;Reason=$reason;Error=$err} }
try {
 $clock=[Diagnostics.Stopwatch]::StartNew()
 $def=''
 while($clock.Elapsed.TotalMilliseconds -lt 5000){
  $def=Get-DefaultPrinterName
  if($def -eq $queue){break}
  Start-Sleep -Milliseconds 150
 }
 $confirmed=($def -eq $queue)
 # 1) 先让系统默认打印机变更的广播结算，避免与 Word 自身的打印机刷新撞车
 Start-Sleep -Milliseconds 700
 # 2) 没有运行中的 Word：直接跳过，不碰 COM
 $wp=@(Get-Process -Name WINWORD -ErrorAction SilentlyContinue)
 if($wp.Count -eq 0){ return (R 'no-word') }
 # 3) Word 正在忙 / 卡顿：最多等 2.5 秒恢复，仍无响应则跳过，绝不向无响应的 Word 发 COM 调用
 $busy=$false
 foreach($p in $wp){ try{ if(-not $p.Responding){$busy=$true} }catch{} }
 $wclock=[Diagnostics.Stopwatch]::StartNew()
 while($busy -and $wclock.Elapsed.TotalMilliseconds -lt 2500){
  Start-Sleep -Milliseconds 250
  $busy=$false
  foreach($p in @(Get-Process -Name WINWORD -ErrorAction SilentlyContinue)){ try{ if(-not $p.Responding){$busy=$true} }catch{} }
 }
 if($busy){ return (R 'word-busy') }
 # 4) Word 主窗口被禁用说明正显示模态对话框（打印/保存/提示框）：跳过，避免 COM 调用被模态循环吞掉
 $modal=$false
 try {
  foreach($p in @(Get-Process -Name WINWORD -ErrorAction SilentlyContinue)){
   $h=$p.MainWindowHandle
   if($h -ne [IntPtr]::Zero){ try{ if(-not [Btwlan]::IsWindowEnabled($h)){ $modal=$true } }catch{} }
  }
 } catch {}
 if($modal){ return (R 'word-modal') }
 # 5) 把 COM 调用放进独立子进程并设置硬超时：即使 Word 卡住等待本进程，超时后杀掉子进程即可断开等待，不会拖死本工具
 $outFile=Join-Path $env:TEMP ('btw_word_'+[guid]::NewGuid().ToString('N')+'.txt')
 $qLit=([string]$queue).Replace("'","''")
 $oLit=$outFile.Replace("'","''")
 $helper=@(
  "`$ErrorActionPreference='Stop'"
  "`$o=[ordered]@{OK=`$false;Attached=`$false;Changed=`$false;After='';Error=''}"
  "try{"
  " `$w=[Runtime.InteropServices.Marshal]::GetActiveObject('Word.Application')"
  " `$o.Attached=`$true"
  " try{ `$w.ActivePrinter='$qLit'; `$o.Changed=`$true }catch{ `$o.Error=[string]`$_.Exception.Message }"
  " try{ `$o.After=[string]`$w.ActivePrinter }catch{}"
  " try{ [void][Runtime.InteropServices.Marshal]::FinalReleaseComObject(`$w) }catch{}"
  " `$o.OK=`$true"
  "}catch{ `$o.Error=[string]`$_.Exception.Message }"
  "try{ [IO.File]::WriteAllText('$oLit',((`$o.GetEnumerator() | ForEach-Object { `$_.Key+'='+`$_.Value }) -join [char]10),(New-Object Text.UTF8Encoding(`$false))) }catch{}"
 ) -join "`r`n"
 $enc=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($helper))
 $psi=New-Object Diagnostics.ProcessStartInfo
 $psi.FileName=Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
 $psi.Arguments='-NoProfile -NonInteractive -STA -WindowStyle Hidden -EncodedCommand '+$enc
 $psi.UseShellExecute=$false;$psi.CreateNoWindow=$true
 $proc=[Diagnostics.Process]::Start($psi)
 $finished=$proc.WaitForExit(4500)
 if(-not $finished){
  try{$proc.Kill()}catch{}
  try{Remove-Item -LiteralPath $outFile -Force -ErrorAction SilentlyContinue}catch{}
  return (R 'timeout' 'Word 未在 4.5 秒内响应切换请求')
 }
 $txt=''
 try{ if(Test-Path -LiteralPath $outFile){ $txt=[IO.File]::ReadAllText($outFile,[Text.Encoding]::UTF8); Remove-Item -LiteralPath $outFile -Force -ErrorAction SilentlyContinue } }catch{}
 $map=@{}
 foreach($ln in ($txt -split "`r?`n")){ $i=$ln.IndexOf('='); if($i -gt 0){ $map[$ln.Substring(0,$i)]=$ln.Substring($i+1) } }
 $attached=($map['Attached'] -eq 'True')
 return [pscustomobject]@{OK=$true;Queue=$queue;DefaultConfirmed=$confirmed;Default=$def;Attached=$attached;Changed=($map['Changed'] -eq 'True');After=[string]$map['After'];Skipped=$false;Reason='';Error=[string]$map['Error']}
} catch { return [pscustomobject]@{OK=$false;Queue=$queue;Error=$_.Exception.Message} }
'@
$usbBody=@'
try {
 $s=Get-UsbState
 if($s.Online){
  $note=''
  if(@($s.Queues).Count -gt 1){$note=('检测到 '+@($s.Queues).Count+' 个 Brother USB 队列，已选优先队列：'+$s.Best+'（官方驱动优先、在线优先）')}
  return [pscustomobject]@{OK=$true;Queue=$s.Best;Phase='ready';State=$s;Note=$note;Error=''}
 }
 if(@($s.Queues).Count -gt 0){
  return [pscustomobject]@{OK=$false;Queue=$s.Best;Phase='offline';State=$s;Note='';Error=('USB 打印队列存在但打印机离线：'+$s.Best+'。请检查数据线、打印机电源与面板提示，未修改默认打印机。')}
 }
 if($s.Device){
  return [pscustomobject]@{OK=$false;Queue='';Phase='noqueue';State=$s;Note='';Error='已检测到 Brother USB 设备，但没有可用的 USB 打印队列。请稍等系统完成驱动安装，或安装 Brother 官方驱动后重试。'}
 }
 return [pscustomobject]@{OK=$false;Queue='';Phase='nodevice';State=$s;Note='';Error='未检测到 Brother USB 设备。请插上 USB 数据线并打开打印机电源后重试。'}
} catch { return [pscustomobject]@{OK=$false;Queue='';Phase='error';State=$null;Note='';Error=$_.Exception.Message} }
'@
$queueBody=@'
try {
 try { Import-Module PrintManagement -ErrorAction SilentlyContinue } catch {}
 $q=''
 if($target -and $target -notin @($names.LAN,$names.Direct)){$q=$target}
 else{
  $m=Get-Mode
  if($m){$q=Check-Queue $m}
  elseif($target){$q=$target}
  else{
   $u=Get-UsbState
   if(-not $u.Best){throw '未找到可用的 Brother USB 打印队列。'}
   $q=$u.Best
  }
 }
 return [pscustomobject]@{OK=$true;Queue=$q;Error=''}
} catch { return [pscustomobject]@{OK=$false;Queue='';Error=$_.Exception.Message} }
'@
$testCheckBody=@'
try {
 try { Import-Module PrintManagement,CimCmdlets -ErrorAction SilentlyContinue } catch {}
 $q=''
 if($target -and $target -notin @($names.LAN,$names.Direct)){$q=$target}
 else{
  $m=Get-Mode
  if($m){$q=Check-Queue $m}
  elseif($target){$q=$target}
  else{
   $u=Get-UsbState
   if(-not $u.Best){throw ('未找到可用的 Brother USB 打印队列：'+$u.Error)}
   $q=$u.Best
  }
 }
 $m=Get-Mode
 $need=$false;$head=''
 if($q -in @($names.LAN,$names.Direct)){
  if(-not $m -or $q -ne $names[$m]){throw '当前 Wi-Fi 与打印队列不匹配，请先切换模式。'}
  $a=Assess $m
  if(-not $a.Ready -or $a.Virtual -or -not $a.Physical){$need=$true;$head=$a.Headline}
 }
 $p=Get-CimInstance Win32_Printer|Where-Object {$_.Name -eq $q}|Select-Object -First 1
 if(-not $p){throw '所选打印队列已不存在。'}
 if($q -notin @($names.LAN,$names.Direct)){
  if([bool]$p.WorkOffline -or [int]$p.PrinterStatus -eq 7){$need=$true;$head='USB 打印机当前离线'}
 }
 return [pscustomobject]@{OK=$true;Queue=$q;NeedConfirm=$need;Headline=$head;Error=''}
} catch { return [pscustomobject]@{OK=$false;Queue='';NeedConfirm=$false;Headline='';Error=$_.Exception.Message} }
'@
$printBody=@'
try {
 try { Import-Module CimCmdlets -ErrorAction SilentlyContinue } catch {}
 $p=Get-CimInstance Win32_Printer|Where-Object {$_.Name -eq $queue}|Select-Object -First 1
 if(-not $p){throw '所选打印队列已不存在。'}
 $rv=-1;$err=''
 try { $r=Invoke-CimMethod -InputObject $p -MethodName PrintTestPage; $rv=[int]$r.ReturnValue } catch { $rv=-1;$err=$_.Exception.Message }
 return [pscustomobject]@{OK=$true;ReturnValue=$rv;Error=$err}
} catch { return [pscustomobject]@{OK=$false;ReturnValue=-1;Error=$_.Exception.Message} }
'@
$setupBody=@'
try {
 try { Import-Module PrintManagement -ErrorAction SilentlyContinue } catch {}
 if(-not (Test-DriverInstalled $driver)){throw '未安装型号对应的 Brother 官方打印驱动，请点击驱动下载。'}
 $usbBefore=@(Get-Printer | Where-Object { $_.PortName -match '^USB\d+$' } | ForEach-Object { $_.Name+'|'+$_.DriverName+'|'+$_.PortName })
 $principal=New-Object Security.Principal.WindowsPrincipal ([Security.Principal.WindowsIdentity]::GetCurrent())
 if($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){
  & ([scriptblock]::Create($setupCode)) $cfg[0] $cfg[1]
 } else {
  $result=Join-Path $env:TEMP ('BrotherSetup-'+[guid]::NewGuid().ToString()+'.txt')
  $quotedResult=$result.Replace("'","''")
  $setupEncoded=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($setupCode))
  $child=@('$ErrorActionPreference=''Stop''','try { $code=[Text.Encoding]::Unicode.GetString([Convert]::FromBase64String(''__ENC__'')); & ([scriptblock]::Create($code)) ''__LAN__'' ''__DIR__''; ''OK'' | Set-Content -LiteralPath ''__RES__'' -Encoding UTF8; exit 0 } catch { $_.Exception.Message | Set-Content -LiteralPath ''__RES__'' -Encoding UTF8; exit 1 }') -join "`r`n"
  $child=$child.Replace('__ENC__',$setupEncoded).Replace('__LAN__',$cfg[0]).Replace('__DIR__',$cfg[1]).Replace('__RES__',$quotedResult)
  $enc=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($child))
  try {
   $proc=Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList @('-NoProfile','-NonInteractive','-WindowStyle','Hidden','-EncodedCommand',$enc) -Verb RunAs -WindowStyle Hidden -PassThru
   if(-not $proc.WaitForExit(180000)){ try{$proc.Kill()}catch{}; throw '管理员配置超时，已取消等待。' }
   if($proc.ExitCode -ne 0){$msg='管理员配置失败或取消。';if(Test-Path $result){$msg=Get-Content $result -Raw};throw $msg}
  } finally {Remove-Item -LiteralPath $result -Force -ErrorAction SilentlyContinue}
 }
 [void](Check-Queue 'LAN');[void](Check-Queue 'Direct')
 $usbAfter=@(Get-Printer | Where-Object { $_.PortName -match '^USB\d+$' } | ForEach-Object { $_.Name+'|'+$_.DriverName+'|'+$_.PortName })
 $usbLost=@($usbBefore | Where-Object { $usbAfter -notcontains $_ })
 if($usbLost.Count -gt 0){throw ('配置后检测到 USB 打印队列发生变化，请检查：'+($usbLost -join '；'))}
 return [pscustomobject]@{OK=$true;Message=('双模式配置成功；USB 队列保护检查通过（'+$usbBefore.Count+' 个未受影响）')}
} catch { return [pscustomobject]@{OK=$false;Message=$_.Exception.Message} }
'@
$diagBody=@'
try {
 try { Import-Module PrintManagement,CimCmdlets,NetTCPIP -ErrorAction SilentlyContinue } catch {}
 $report=@('Brother V2.2',(Get-Date).ToString(),($cfg -join ' | '))
 try { $report+= (Get-Printer | Format-Table Name,DriverName,PortName -AutoSize | Out-String) } catch { $report+=('Get-Printer 失败：'+$_.Exception.Message) }
 try { $report+= (Get-PrinterDriver | Where-Object {$_.Name -like '*Brother*'} | Format-Table Name | Out-String) } catch {}
 try { $report+= (Test-NetConnection $cfg[0] -Port 515 -WarningAction SilentlyContinue | Format-List * | Out-String) } catch { $report+=('Test-NetConnection 失败：'+$_.Exception.Message) }
 try { $u=Get-UsbState; $report+=('USB 状态：Device='+$u.Device+' Online='+$u.Online+' Best='+$u.Best+' Count='+$u.Count+' Queues='+(($u.Queues|ForEach-Object { $_.Name+'|'+$_.Driver+'|'+$_.Port+'|offline='+$_.Offline }) -join ' ; ')) } catch { $report+=('USB 检测失败：'+$_.Exception.Message) }
 return [pscustomobject]@{OK=$true;Report=($report -join "`r`n");Error=''}
} catch { return [pscustomobject]@{OK=$false;Report='';Error=$_.Exception.Message} }
'@
# ---------------------------------------------------------------- UI helpers
function Save-Settings {
 $new=@($fields|ForEach-Object {$_.Text.Trim()})
 for($i=0;$i -lt 2;$i++){
  $parsed=$null
  if(-not ($new[$i] -match '^\d{1,3}(\.\d{1,3}){3}$') -or -not [Net.IPAddress]::TryParse($new[$i],[ref]$parsed) -or $parsed.AddressFamily -ne 'InterNetwork'){throw '请填写有效 IPv4 地址。'}
  $new[$i]=$parsed.ToString()
 }
 if($new[0] -eq $new[1]){throw 'LAN 与直连 IP 不应相同。'}
 for($i=2;$i -lt 5;$i++){if(-not $new[$i] -or $new[$i] -match '["\x00-\x1f]'){throw '请填写有效的 Wi-Fi 名称和接口名。'}}
 if($new[2] -ceq $new[3]){throw '两个 Wi-Fi 名称不能相同。'}
 $new+= [string]$script:autoUsbOn
 $script:cfg=$new
 [void](New-Item -ItemType Directory -Path $cfgDir -Force)
 $cfg|ConvertTo-Json -Compress|Set-Content -LiteralPath $cfgPath -Encoding UTF8
}
function Write-Log([string]$line){
 try {
  if($log.TextLength -gt 20000){$log.Text=$log.Text.Substring($log.TextLength-10000)}
  $log.AppendText(('['+(Get-Date -Format 'HH:mm:ss')+'] '+$line+"`r`n"))
  $log.SelectionStart=$log.TextLength;$log.ScrollToCaret()
 } catch {}
}
function Status([string]$title,[string]$detail,[string]$tone='info'){
 $status.Text=$title;$details.Text=$detail
 switch($tone){'ok'{$status.ForeColor=[Drawing.Color]::FromArgb(12,120,96)}'warn'{$status.ForeColor=[Drawing.Color]::FromArgb(172,92,15)}'bad'{$status.ForeColor=[Drawing.Color]::FromArgb(174,46,55)}default{$status.ForeColor=[Drawing.Color]::FromArgb(25,61,105)}}
 try{ Update-Layout }catch{}
}
function Show-Assessment($mode,$a){
 $tone='warn';if($a.Ready -and $a.Physical -and -not $a.Virtual){$tone='ok'}
 $label=if($mode -eq 'Direct'){'Wi-Fi Direct'}else{'LAN'}
 Status ($label+'  |  '+$a.Headline) ("实际 Wi-Fi："+$a.SSID+"  ·  本机 IPv4："+$a.IPs+"`r`n绑定 WLAN 探测："+$a.Source+"`r`n系统路由探测："+$a.Route) $tone
 Write-Log ($label+'：'+$a.Headline+'；系统路由 '+$a.Route+'；绑定探测 '+$a.Source)
}
function Choose-Default([string]$q,[string]$note=''){
 $script:target=$q
 $selected.Text='已选择：'+$q
 if($note){Write-Log $note}
 try{ Update-Layout }catch{}
}
function Update-LegacyButton([int]$v){
 try {
  if($v -eq 1){$legacyButton.Text='Windows 自动管理默认：已关闭'}
  elseif($v -eq 0){$legacyButton.Text='关闭 Windows 自动管理默认（当前：开）'}
  else{$legacyButton.Text='关闭 Windows 自动管理默认（未设置）'}
 } catch {}
}
function Start-WordPush([string]$q){
 try {
  if(-not (Start-Bg 'wordpush' '$queue' $wordPushBody @($q))){
   Write-Log 'Word 推送未启动（后台任务被占用）；重开 Word 即可读取新默认。'
  } else {
   Write-Log ('已排队通知运行中的 Word 切换到：'+$q)
  }
 } catch { Write-Log ('Word 推送启动失败：'+$_.Exception.Message) }
}
function Update-ModeBadge([string]$mode){
 try {
  if($mode -eq 'LAN'){$modeBadge.CenterText='LAN';$modeBadge.BackColor=$blue}
  elseif($mode -eq 'Direct'){$modeBadge.CenterText='Wi-Fi Direct';$modeBadge.BackColor=$teal}
  elseif($mode -eq 'USB'){$modeBadge.CenterText='USB';$modeBadge.BackColor=$violet}
  else{$modeBadge.CenterText='未连接';$modeBadge.BackColor=$slate}
  $modeBadge.Invalidate()
 } catch {}
}
function Update-UsbUI($usb,[string]$um){
 try {
  $txt='USB 未连接';$fg=$ink
  if($um -eq 'USB'){$txt='USB 有线 · 已连接'}
  elseif($usb -and $usb.Online){$txt='USB 有线 · 已连接'}
  elseif($usb -and @($usb.Queues).Count -gt 0){$txt='USB 有线 · 离线';$fg=[Drawing.Color]::FromArgb(172,92,15)}
  elseif($usb -and $usb.Device){$txt='USB 有线 · 未就绪';$fg=[Drawing.Color]::FromArgb(172,92,15)}
  if($usbButton.Text -ne $txt){
   $usbButton.Text=$txt
   try{Update-Layout}catch{}
  }
  if($um -ne 'USB'){
   $cur=$usbButton.ForeColor
   if($cur.R -ne $fg.R -or $cur.G -ne $fg.G -or $cur.B -ne $fg.B){$usbButton.ForeColor=$fg}
  }
  $usbButton.Invalidate()
 } catch {}
}
function Update-AutoUsbButton {
 try {
  if($script:autoUsbOn -eq '1'){$autoUsb.Text='插入 USB 自动切换：已开启（拔出后切回上次模式）';$autoUsb.ForeColor=[Drawing.Color]::FromArgb(12,120,96)}
  else{$autoUsb.Text='插入 USB 自动切换：已关闭（点击开启）';$autoUsb.ForeColor=$ink}
  try{Update-Layout}catch{}
 } catch {}
}
function Check-AutoUsb($usb,[string]$prevMode){
 try {
  $cur='none'
  if($usb){
   if($usb.Online){$cur='online'}
   elseif(@($usb.Queues).Count -gt 0){$cur='offline'}
   elseif($usb.Device){$cur='noqueue'}
  }
  $prevAuto=[string]$script:usbAutoLast
  $script:usbAutoLast=$cur
  if($script:autoUsbOn -ne '1'){return}
  if($cur -eq $prevAuto){return}
  if($cur -eq 'online' -and $prevAuto -ne 'online' -and -not $script:busy -and $prevMode -in @('LAN','Direct')){
   $script:prevWifiMode=$prevMode
   Write-Log ('检测到 USB 已插入且队列在线（'+[string]$usb.Best+'），自动切换到 USB 打印。')
   Set-UIBusy $true
   Status '正在切换到 USB 打印…' ('检测到 USB 已连接：'+[string]$usb.Best+'；自动切换中，可随时取消。') 'info'
   Start-Bg 'usb' '$names,$driver' $usbBody @($names,$driver)
  } elseif($prevAuto -eq 'online' -and $cur -ne 'online' -and $prevMode -eq 'USB' -and $script:prevWifiMode -and -not $script:busy){
   $t=[string]$script:prevWifiMode
   Write-Log ('USB 已断开，自动切回上次模式：'+$t)
   Begin-Switch $t
  }
 } catch {}
}
function Set-ModeButtons([string]$mode){
 Update-ModeBadge $mode
 foreach($pair in @(@($lanButton,'LAN',$icWifi),@($directButton,'Direct',$icWifi),@($usbButton,'USB',$icUsb))){
  $b=$pair[0];$m=$pair[1];$g=$pair[2]
  if($mode -eq $m){$b.BackColor=$blue;$b.GradientEnd=[Drawing.Color]::FromArgb(59,138,232);$b.ForeColor=[Drawing.Color]::White;$b.FlatAppearance.BorderSize=0;Set-Icon $b $g '#FFFFFF' 18}
  else{$b.BackColor=[Drawing.Color]::FromArgb(246,249,253);$b.GradientEnd=[Drawing.Color]::Empty;$b.ForeColor=$ink;$b.FlatAppearance.BorderSize=1;Set-Icon $b $g '#1C2D46' 18}
  try{$b.Invalidate()}catch{}
 }
}
function Run($action){
 if($script:busy){return};$script:busy=$true
 foreach($b in $buttons){$b.Enabled=$false};foreach($f in $fields){$f.Enabled=$false}
 try{& $action}catch{Status '操作需要处理' $_.Exception.Message 'bad';Write-Log $_.Exception.Message}
 finally{$script:busy=$false;foreach($b in $buttons){$b.Enabled=$true};foreach($f in $fields){$f.Enabled=$true}}
}
# ------------------------------------------------------- background tasks ---
function New-TaskScript([string]$paramDecl,[string]$body){
 return ('param('+$paramDecl+")`r`n"+$libText+"`r`n"+$body)
}
function Start-Task([string]$paramDecl,[string]$body,[object[]]$argList,[string]$apartment='MTA'){
 $rs=[runspacefactory]::CreateRunspace()
 $rs.ApartmentState=$apartment;$rs.ThreadOptions='ReuseThread';$rs.Open()
 $ps=[powershell]::Create();$ps.Runspace=$rs
 [void]$ps.AddScript((New-TaskScript $paramDecl $body))
 foreach($a in $argList){[void]$ps.AddArgument($a)}
 return [pscustomobject]@{PS=$ps;RS=$rs;Async=$ps.BeginInvoke()}
}
function Stop-Task($t){
 if(-not $t){return}
 try{$t.PS.Dispose()}catch{}
 try{$t.RS.Close();$t.RS.Dispose()}catch{}
}
function Start-Bg([string]$kind,[string]$paramDecl,[string]$body,[object[]]$argList){
 if($script:bgTask){return $false}
 try{
  $script:bgKind=$kind
  # wordpush 的 COM 调用已移到独立子进程（带硬超时），这里全部用 MTA 即可
  $script:bgTask=Start-Task $paramDecl $body $argList 'MTA'
  $bgTimer.Start()
  return $true
 }catch{
  $script:bgTask=$null
  Status '操作需要处理' $_.Exception.Message 'bad';Write-Log $_.Exception.Message
  if($script:busy){Set-UIBusy $false}
  return $false
 }
}
function Start-Poll([bool]$force){
 if($script:pollTask -or $script:swTask){return}
 try{
  $script:pollTask=Start-Task '$cfg,$names,$driver,$lastMode,[bool]$force' $statusBody @($cfg,$names,$driver,$script:lastMode,$force)
  $bgTimer.Start()
 }catch{}
}
function On-UsbChanged {
 try {
  if($script:busy -or $script:swTask -or $script:bgTask -or $script:pollTask){$script:usbPending=$true;return}
  Write-Log '检测到 USB 设备变化，正在刷新状态…'
  Start-Poll $true
 } catch {}
}
function Drain-WorkerLog {
 if(-not $script:logQueue){return}
 $item=$null;$n=0;$sep=[string][char]1
 while($n -lt 40 -and $script:logQueue.TryDequeue([ref]$item)){
  $s=[string]$item
  if($s.StartsWith($sep+'STAGE'+$sep)){
   $parts=$s.Split([char]1)
   if($parts.Count -ge 4){try{Status $parts[2] $parts[3] 'info';$st=[string]$parts[2];if($st -like '*验证打印通道*'){Update-Steps 2}elseif($st -like '*连接*'){Update-Steps 1}}catch{}}
  } else { Write-Log ('[后台] '+$s) }
  $n++
 }
}
function Set-UIBusy([bool]$busy){
 $script:busy=$busy
 foreach($b in $buttons){$b.Enabled=(-not $busy)}
 foreach($f in $fields){$f.Enabled=(-not $busy)}
 $cancelButton.Enabled=$busy
}
function Apply-StatusResult($res,[bool]$force){
 if(-not $res -or -not $res.OK){
  $msg=if($res -and $res.Error){[string]$res.Error}else{'状态检测未返回结果。'}
  if($force -or -not $script:lastMode){Status '状态检测失败' $msg 'bad';Write-Log ('状态检测异常：'+$msg)}
  return
 }
 $m=[string]$res.Mode
 $usb=$res.Usb
 $um=[string]$res.UsbMode
 $prev=[string]$script:lastMode
 if($um -eq 'USB' -and $usb -and $usb.Online){
  if($prev -ne 'USB' -or $force){
   $script:lastMode='USB'
   Set-ModeButtons 'USB'
   Status 'USB 有线已就绪' ('在线校验通过：'+[string]$usb.Best+'。可点「打印测试页」确认实际出纸。') 'ok'
   if($prev -ne 'USB'){Write-Log ('当前默认打印机为在线 USB 队列：'+[string]$usb.Best)}
  }
 } elseif($m){
  if($res.Assess){
   $script:lastMode=$m
   Set-ModeButtons $m
   Show-Assessment $m $res.Assess
  }
 } elseif($prev -ne '' -or $force){
  $script:lastMode=''
  Set-ModeButtons ''
  $links=@($res.Links)
  $txt=($links|ForEach-Object {$_.Alias+': '+$_.Ssid}) -join '；'
  if(-not $txt){$txt='未发现已连接 Wi-Fi'}
  $hint=''
  if($usb -and $usb.Online){$hint="`r`n已检测到在线 USB 队列："+[string]$usb.Best+'，点击「USB 有线」即可切换。'}
  elseif($usb -and @($usb.Queues).Count -gt 0){$hint="`r`nUSB 队列当前离线："+[string]$usb.Best+'。'}
  elseif($usb -and $usb.Device){$hint="`r`n已检测到 Brother USB 设备，但尚未就绪（没有可用的 USB 队列）。"}
  Status '未识别为配置的 Wi-Fi' ($txt+$hint+"`r`n请检查 LAN Wi-Fi 和无线接口名称，可修改后保存。") 'warn'
  Write-Log ('未识别为配置的 Wi-Fi：'+$txt)
 }
 Update-UsbUI $usb $um
 if($res.Default){$selected.Text='Windows 默认：'+$res.Default}
 if($null -ne $res.Legacy){Update-LegacyButton ([int]$res.Legacy)}
 Check-AutoUsb $usb $prev
}
function Finish-Switch([bool]$success,[string]$message='',$assessment=$null,[string]$queue=''){
 if($success){
  $mode=$script:pendingMode
  try {
   if($queue){
    Choose-Default $queue
    $sd=Set-DefaultPrinter $queue
    Write-Log $sd.Message
    Start-WordPush $queue
   }
   if($assessment){Show-Assessment $mode $assessment}
   Set-ModeButtons $mode
   Update-Steps 3
   $script:lastMode=$mode
  } catch {Update-Steps 0;Status '连接已建立，但打印验证失败' $_.Exception.Message 'warn';Write-Log $_.Exception.Message}
 } else {
  Update-Steps 0
  if($message){Status '无线连接未完成' $message 'bad';Write-Log $message}
  $script:lastMode=''
 }
 $script:pendingMode='';Set-UIBusy $false
}
function Begin-Switch([string]$mode){
 if($script:busy){return}
 if(-not $script:driverOK){
  Update-Steps 0
  Status '未安装 Brother 官方驱动' '切换已取消：请先安装官方驱动；当前打印机配置保持原样。' 'warn'
  Write-Log ('切换 '+$mode+' 被拦截：未安装官方驱动，未修改默认打印机或任何队列。')
  return
 }
 try {
  Save-Settings
  $q=$names[$mode]
  $idx=2;if($mode -eq 'Direct'){$idx=3}
  $ssid=$cfg[$idx]
  $script:pendingMode=$mode
  Set-UIBusy $true
  $script:target=$q;$selected.Text='目标队列：'+$q
  Update-Steps 1
  Status '正在后台搜索并连接 Wi-Fi…' ('目标 SSID：'+$ssid+'；最多 6 轮扫描/连接。窗口可继续响应，可随时取消。') 'info'
  Write-Log ('后台开始搜索并连接 '+$ssid)
  $script:logQueue=New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]'
  $script:swTask=Start-Task '$mode,$ssid,$alias,$cfg,$names,$driver,$logQueue' $switchBody @($mode,$ssid,$cfg[4],$cfg,$names,$driver,$script:logQueue)
  $workerTimer.Start()
 } catch {Status '操作需要处理' $_.Exception.Message 'bad';Write-Log $_.Exception.Message;Set-UIBusy $false}
}
function Handle-BgResult([string]$kind,$res,[string]$err){
 switch($kind){
  'status' {
   if($err){Status '状态检测失败' $err 'bad';Write-Log ('状态检测异常：'+$err)}
   else{Apply-StatusResult $res $true}
   if($script:refreshBusy){$script:refreshBusy=$false;Set-UIBusy $false}
  }
  'usb' {
   if($res -and $res.State){$script:usbState=$res.State}
   if($res -and $res.OK){
    if($script:lastMode -in @('LAN','Direct')){$script:prevWifiMode=$script:lastMode}
    Choose-Default ([string]$res.Queue) ([string]$res.Note)
    $sd=Set-DefaultPrinter ([string]$res.Queue)
    Write-Log $sd.Message
    Start-WordPush ([string]$res.Queue)
    Set-ModeButtons 'USB'
    $script:lastMode='USB'
    Update-UsbUI $res.State 'USB'
    Update-Steps 3
    Status 'USB 打印队列已选择' ('在线校验通过：'+[string]$res.Queue+'。可点「打印测试页」确认实际出纸。') 'ok'
    Write-Log ('USB 切换完成：'+[string]$res.Queue+'（在线校验通过）')
   } else {
    Update-Steps 0
    $msg=if($res -and $res.Error){[string]$res.Error}elseif($err){$err}else{'USB 队列检查失败。'}
    Status 'USB 未就绪' $msg 'warn';Write-Log ('USB 检查：'+$msg)
    try{Update-UsbUI $res.State ''}catch{}
   }
   Set-UIBusy $false
  }
  'queue' {
   if($res -and $res.OK){
    Start-Process -FilePath rundll32.exe -ArgumentList ('printui.dll,PrintUIEntry /o /n "'+$res.Queue+'"')
   } else {
    $msg=if($res -and $res.Error){[string]$res.Error}elseif($err){$err}else{'无法确定打印队列。'}
    Status '操作需要处理' $msg 'bad';Write-Log $msg
   }
   Set-UIBusy $false
  }
  'setup' {
   if($res -and $res.OK){
    Status '双模式配置成功' ([string]$res.Message) 'ok'
    Write-Log ('自动配置完成：'+$res.Message)
   } else {
    $msg=if($res -and $res.Message){[string]$res.Message}elseif($err){$err}else{'配置失败。'}
    Status '操作需要处理' $msg 'bad';Write-Log $msg
   }
   Set-UIBusy $false
  }
  'wordpush' {
   if($res -and $res.OK){
    if($res.Skipped){
     switch([string]$res.Reason){
      'no-word' { Write-Log '未找到运行中的 Word，跳过推送；重开 Word 即可读取新默认。' }
      'word-busy' { Write-Log 'Word 当前无响应，已跳过推送（不向其发送 COM 调用）；系统默认打印机已切换，待 Word 恢复后重开或手动选择打印机即可。' }
      'word-modal' { Write-Log 'Word 正在显示对话框，已跳过推送；关闭对话框后重开 Word 或手动选择打印机即可。' }
      'timeout' { Write-Log 'Word 未在 4.5 秒内响应切换请求，已中止本次推送（不影响系统默认）；若 Word 仍无响应请关闭重开。' }
      default { Write-Log ('已跳过 Word 推送（'+[string]$res.Reason+'）。') }
     }
     return
    }
    $suffix='';if($res.Error){$suffix='（'+$res.Error+'）'}
    if($res.Attached){
     $how=if($res.Changed){'ActivePrinter 已切换为 '+$res.After}else{'ActivePrinter 已是 '+$res.After+'，无需切换'}
     Write-Log ('已通知 Word：'+$how+'；系统默认已确认='+$res.DefaultConfirmed)
    } else {
     Write-Log ('未能连接运行中的 Word，跳过推送，重开 Word 即可读取新默认'+$suffix)
    }
   } else {
    $m='无结果';if($res -and $res.Error){$m=[string]$res.Error}
    Write-Log ('Word 推送任务异常：'+$m)
   }
  }
  'diag' {
   if($res -and $res.OK){
    $extra=@('当前状态：'+$status.Text,'详情：'+$details.Text,$selected.Text,'--- 日志 ---',$log.Text)
    try{[Windows.Forms.Clipboard]::SetText(($res.Report+"`r`n"+($extra -join "`r`n")));Write-Log '诊断信息已复制。'}catch{Status '复制失败' $_.Exception.Message 'bad'}
   } else {
    $msg=if($res -and $res.Error){[string]$res.Error}elseif($err){$err}else{'诊断失败。'}
    Status '操作需要处理' $msg 'bad';Write-Log $msg
   }
   Set-UIBusy $false
  }
  'testcheck' {
   if(-not $res -or -not $res.OK){
    $msg=if($res -and $res.Error){[string]$res.Error}elseif($err){$err}else{'检查失败。'}
    Status '操作需要处理' $msg 'bad';Write-Log $msg;Set-UIBusy $false;return
   }
   if($res.NeedConfirm){
    $answer=[Windows.Forms.MessageBox]::Show($form,('当前状态未充分验证（'+$res.Headline+'）。仍向 '+$res.Queue+' 提交测试页？可能产生积压任务。'),'确认测试','YesNo','Warning')
    if($answer -ne 'Yes'){Status '已取消测试页' ('未向 '+$res.Queue+' 提交测试页。') 'warn';Set-UIBusy $false;return}
   }
   $script:testQueue=$res.Queue
   Start-Bg 'printtest' '$queue' $printBody @($res.Queue)
  }
  'printtest' {
   $q=$script:testQueue
   $rv=-1;$e2=''
   if($res){$rv=[int]$res.ReturnValue;if($res.Error){$e2=[string]$res.Error}}
   if($err){$e2=$err}
   if($rv -ne 0){
    $msg=if($rv -eq 5){'拒绝访问（5），请检查队列安全权限。'}else{'WMI 返回 '+$rv}
    Write-Log ('测试页 WMI 失败：'+$msg)
    if($e2){Write-Log $e2}
    $answer=[Windows.Forms.MessageBox]::Show($form,($msg+"`r`n是否使用 Windows 打印界面备用提交？请先检查队列，避免重复任务。"),'备用打印','YesNo','Warning')
    if($answer -eq 'Yes'){
     Start-Process -FilePath rundll32.exe -ArgumentList ('printui.dll,PrintUIEntry /k /n "'+$q+'"')
     Status '已请求 Windows 备用打印' ('目标：'+$q+'；请检查系统提示及打印队列，尚未确认提交。') 'warn'
    } else {Status '测试页未确认提交' $msg 'bad'}
    Set-UIBusy $false;return
   }
   Write-Log ('测试页已提交到 '+$q)
   [void][Windows.Forms.MessageBox]::Show($form,'测试页已提交，请确认是否实际出纸。','打印测试页','OK','Information')
   Set-UIBusy $false
  }
 }
}
# ---------------------------------------------------------------- form ------
$form=New-Object Windows.Forms.Form
$form.Text='Brother 打印助手  |  v2.2'
$form.StartPosition='CenterScreen'
$form.FormBorderStyle='Sizable';$form.MaximizeBox=$true;$form.MinimizeBox=$true
$form.AutoScaleMode='None'
$form.ClientSize=New-Object Drawing.Size(880,620)
$form.BackColor=[Drawing.Color]::FromArgb(241,245,250);$form.Font=New-Object Drawing.Font('Microsoft YaHei UI',10)
$ink=[Drawing.Color]::FromArgb(28,45,70);$muted=[Drawing.Color]::FromArgb(85,101,124);$blue=[Drawing.Color]::FromArgb(30,99,181)
$teal=[Drawing.Color]::FromArgb(13,120,112);$violet=[Drawing.Color]::FromArgb(109,40,217);$green=[Drawing.Color]::FromArgb(18,150,110);$slate=[Drawing.Color]::FromArgb(100,116,139)
$blueTop=[Drawing.Color]::FromArgb(59,138,232)
function Set-Round($ctrl,[int]$r=10){
 try {
  $d=$r*2;$w=$ctrl.Width;$h=$ctrl.Height
  $gp=New-Object Drawing.Drawing2D.GraphicsPath
  $gp.AddArc(0,0,$d,$d,180,90);$gp.AddArc(($w-$d),0,$d,$d,270,90);$gp.AddArc(($w-$d),($h-$d),$d,$d,0,90);$gp.AddArc(0,($h-$d),$d,$d,90,90);$gp.CloseFigure()
  $ctrl.Region=New-Object Drawing.Region($gp)
 } catch {}
}
function Label($parent,[string]$txt,[int]$x,[int]$y,[int]$w,[int]$h,[float]$size=10,[bool]$bold=$false){
 $l=New-Object AaaLabel;$l.Text=$txt;$l.Location=New-Object Drawing.Point($x,$y);$l.Size=New-Object Drawing.Size($w,$h);$l.ForeColor=$ink
 $style=[Drawing.FontStyle]::Regular;if($bold){$style=[Drawing.FontStyle]::Bold}
 $l.Font=New-Object Drawing.Font('Microsoft YaHei UI',$size,$style);$parent.Controls.Add($l);return $l
}
function Panel($x,$y,$w,$h){
 $p=New-Object RoundPanel;$p.Location=New-Object Drawing.Point($x,$y);$p.Size=New-Object Drawing.Size($w,$h);$p.BackColor=[Drawing.Color]::White;$form.Controls.Add($p);return $p
}
function Button($parent,$txt,$x,$y,$w,$h,$primary=$false){
 $b=New-Object RoundButton;$b.Text=$txt;$b.Location=New-Object Drawing.Point($x,$y);$b.Size=New-Object Drawing.Size($w,$h)
 $b.ForeColor=$ink;$b.BackColor=[Drawing.Color]::FromArgb(246,249,253)
 if($primary){$b.BackColor=$blue;$b.GradientEnd=$blueTop;$b.ForeColor=[Drawing.Color]::White;$b.ShowBorder=$false}
 $b.Cursor=[Windows.Forms.Cursors]::Hand;$parent.Controls.Add($b);return $b
}
# ---- measurement helpers (DPI / font aware, used by the responsive layout) ----
$script:mg=[Drawing.Graphics]::FromImage((New-Object Drawing.Bitmap(4,4)))
try{$script:mg.TextRenderingHint=[Drawing.Text.TextRenderingHint]::AntiAliasGridFit}catch{}
function Measure-TextW([string]$text,[Drawing.Font]$font){
 try{ return [int][Math]::Ceiling($script:mg.MeasureString($text,$font).Width) }catch{ return 0 }
}
function Measure-LineH([Drawing.Font]$font){
 try{ return [int][Math]::Ceiling($script:mg.MeasureString('打印模式Ag',$font).Height) }catch{ return 20 }
}
function Measure-TextH([string]$text,[Drawing.Font]$font,[int]$width){
 if(-not $text){return 0}
 if($width -lt 20){$width=20}
 try{
  $sf=New-Object Drawing.StringFormat
  $sz=$script:mg.MeasureString($text,$font,(New-Object Drawing.SizeF([float]$width,[float]20000)),$sf)
  $sf.Dispose()
  return [int][Math]::Ceiling($sz.Height)
 }catch{ return 0 }
}
$icWifi=[string][char]0xE701;$icUsb=[string][char]0xE88E;$icRefresh=[string][char]0xE72C;$icSave=[string][char]0xE74E
$icGear=[string][char]0xE713;$icPrint=[string][char]0xE749;$icList=[string][char]0xE8FD;$icDownload=[string][char]0xE896
$icCopy=[string][char]0xE8C8;$icGlobe=[string][char]0xE774;$icPower=[string][char]0xE7E8
$script:iconCache=@{}
$script:iconFont='Segoe MDL2 Assets'
try { $fc=New-Object Drawing.Text.InstalledFontCollection; if(-not (@($fc.Families | ForEach-Object { $_.Name }) -contains $script:iconFont)){ $script:iconFont='Segoe Fluent Icons' } } catch {}
function Get-Icon([string]$glyph,[string]$hex,[int]$px=16){
 $key=$glyph+'|'+$hex+'|'+$px
 if($script:iconCache.ContainsKey($key)){return $script:iconCache[$key]}
 try {
  $big=New-Object Drawing.Bitmap(($px*4),($px*4))
  $g=[Drawing.Graphics]::FromImage($big)
  $g.SmoothingMode='AntiAlias';$g.TextRenderingHint='AntiAliasGridFit';$g.Clear([Drawing.Color]::Transparent)
  $f=New-Object Drawing.Font($script:iconFont,[float]($px*4*0.9),[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
  $br=New-Object Drawing.SolidBrush([Drawing.ColorTranslator]::FromHtml($hex))
  $sf=New-Object Drawing.StringFormat;$sf.Alignment='Center';$sf.LineAlignment='Center'
  $g.DrawString($glyph,$f,$br,(New-Object Drawing.RectangleF(0,0,($px*4),($px*4))),$sf)
  $f.Dispose();$br.Dispose();$sf.Dispose();$g.Dispose()
  $bmp=New-Object Drawing.Bitmap($px,$px)
  $g2=[Drawing.Graphics]::FromImage($bmp)
  $g2.InterpolationMode='HighQualityBicubic';$g2.PixelOffsetMode='HighQuality';$g2.SmoothingMode='HighQuality';$g2.Clear([Drawing.Color]::Transparent)
  $g2.DrawImage($big,(New-Object Drawing.Rectangle(0,0,$px,$px)),(New-Object Drawing.Rectangle(0,0,($px*4),($px*4))),[Drawing.GraphicsUnit]::Pixel)
  $g2.Dispose();$big.Dispose()
  $script:iconCache[$key]=$bmp
  return $bmp
 } catch { return $null }
}
function Set-Icon($b,[string]$glyph,[string]$hex='#1C2D46',[int]$px=16){
 $img=Get-Icon $glyph $hex $px
 if($img){$b.Image=$img}
}
# ---- GitHub mark (octocat) pre-rendered 128px PNGs, embedded as base64 ----
$script:ghB64=@{
 ink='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'
 white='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'
}
$script:ghCache=@{}
function Get-GhIcon([int]$px=18,[string]$color='ink'){
 $key=$color+'|'+$px
 if($script:ghCache.ContainsKey($key)){return $script:ghCache[$key]}
 try {
  $bytes=[Convert]::FromBase64String([string]$script:ghB64[$color])
  $ms=New-Object IO.MemoryStream(,$bytes)
  $src=[Drawing.Image]::FromStream($ms)
  $bmp=New-Object Drawing.Bitmap($px,$px)
  $g=[Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode='HighQualityBicubic';$g.PixelOffsetMode='HighQuality';$g.SmoothingMode='HighQuality';$g.Clear([Drawing.Color]::Transparent)
  $g.DrawImage($src,0,0,$px,$px)
  $g.Dispose();$src.Dispose();$ms.Dispose()
  $script:ghCache[$key]=$bmp
  return $bmp
 } catch { return $null }
}
# ---- header ----
$brand=New-Object Windows.Forms.PictureBox
$brand.Location=New-Object Drawing.Point(20,12);$brand.Size=New-Object Drawing.Size(40,40);$brand.BackColor=[Drawing.Color]::Transparent
$brand.Add_Paint({param($s,$e) try{
 $g=$e.Graphics;$g.SmoothingMode='AntiAlias';$g.InterpolationMode='HighQualityBicubic';$g.PixelOffsetMode='HighQuality'
 $gp=New-Object Drawing.Drawing2D.GraphicsPath
 $gp.AddArc(0,0,24,24,180,90);$gp.AddArc(16,0,24,24,270,90);$gp.AddArc(16,16,24,24,0,90);$gp.AddArc(0,16,24,24,90,90);$gp.CloseFigure()
 $gb=New-Object Drawing.Drawing2D.LinearGradientBrush((New-Object Drawing.RectangleF(0,0,40,41)),[Drawing.Color]::FromArgb(59,138,232),[Drawing.Color]::FromArgb(30,99,181),90.0)
 $g.FillPath($gb,$gp)
 $img=Get-Icon ([string][char]0xE701) '#FFFFFF' 24;if($img){$g.DrawImage($img,8,8,24,24)}
 $gb.Dispose();$gp.Dispose()
}catch{}})
$form.Controls.Add($brand)
$header=Label $form 'Brother 打印助手' 68 10 430 36 20 $true
$sub=Label $form 'DCP-T725DW  ·  LAN / Wi-Fi Direct / USB  ·  一键切换' 70 46 520 22 10
$sub.ForeColor=$muted
$ghUrl='https://github.com/ltj-github/Brother_PrinterSwitch'
$ghLink=New-Object RoundButton
$ghLink.Text='GitHub 项目与下载';$ghLink.Font=New-Object Drawing.Font('Microsoft YaHei UI',10,[Drawing.FontStyle]::Regular)
$ghLink.BackColor=[Drawing.Color]::White;$ghLink.ForeColor=$ink;$ghLink.BorderColor=[Drawing.Color]::FromArgb(208,219,232);$ghLink.Radius=15
$ghLink.Cursor=[Windows.Forms.Cursors]::Hand
$ghi=Get-GhIcon 18 'ink';if($ghi){$ghLink.Image=$ghi}
$ghLink.Add_Click({try{Start-Process $ghUrl}catch{}})
$form.Controls.Add($ghLink)
$ver=New-Object RoundPanel
$ver.Radius=10;$ver.DrawBorder=$false;$ver.BackColor=[Drawing.Color]::FromArgb(232,241,252);$ver.ForeColor=$blue;$ver.CenterText='V2.2'
$ver.Font=New-Object Drawing.Font('Microsoft YaHei UI',9,[Drawing.FontStyle]::Bold)
$form.Controls.Add($ver)
# ---- status card ----
$p1=Panel 20 80 840 118
$modeBadge=New-Object RoundPanel
$modeBadge.Radius=12;$modeBadge.DrawBorder=$false;$modeBadge.Location=New-Object Drawing.Point(16,12);$modeBadge.Size=New-Object Drawing.Size(92,24);$modeBadge.BackColor=$slate
$modeBadge.CenterText='未连接';$modeBadge.ForeColor=[Drawing.Color]::White;$modeBadge.Font=New-Object Drawing.Font('Microsoft YaHei UI',9,[Drawing.FontStyle]::Bold)
$p1.Controls.Add($modeBadge)
$status=Label $p1 '正在读取当前连接…' 118 9 440 28 13 $true
$selected=Label $p1 '已选择：未指定' 16 42 560 26 12 $true
$details=Label $p1 '检测实际 Wi-Fi 与 TCP 515；连通不等于物理打印完成。' 16 72 560 38 9
$details.ForeColor=$muted
$cancelButton=Button $p1 '取消连接' 714 10 92 28
$cancelButton.BringToFront()
$cancelButton.Enabled=$false
$stepPic=New-Object Windows.Forms.PictureBox
$stepPic.Location=New-Object Drawing.Point(612,38);$stepPic.Size=New-Object Drawing.Size(212,58);$stepPic.BackColor=[Drawing.Color]::White
$p1.Controls.Add($stepPic)
$script:stepState=0
$stepPic.Add_Paint({
 param($s,$e)
 try {
  $g=$e.Graphics;$g.SmoothingMode='AntiAlias';$g.PixelOffsetMode='HighQuality';$g.TextRenderingHint='AntiAliasGridFit'
  $st=[int]$script:stepState
  $names=@('连接','验证','设默认')
  $f=New-Object Drawing.Font('Microsoft YaHei UI',8,[Drawing.FontStyle]::Regular)
  $fn=New-Object Drawing.Font('Microsoft YaHei UI',8,[Drawing.FontStyle]::Bold)
  $sf=New-Object Drawing.StringFormat;$sf.Alignment='Center';$sf.LineAlignment='Center'
  $bGreen=New-Object Drawing.SolidBrush($green);$bBlue=New-Object Drawing.SolidBrush($blue);$bGray=New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(203,213,225));$bTxt=New-Object Drawing.SolidBrush($muted);$bW=New-Object Drawing.SolidBrush([Drawing.Color]::White)
  $pen=New-Object Drawing.Pen([Drawing.Color]::FromArgb(203,213,225),1.5)
  for($i=0;$i -lt 3;$i++){
   $cx=26+$i*78;$cy=14
   $br=$bGray
   if($st -eq 3){$br=$bGreen}
   elseif($st -gt 0 -and ($i+1) -lt $st){$br=$bGreen}
   elseif($st -gt 0 -and ($i+1) -eq $st){$br=$bBlue}
   if($i -lt 2){$g.DrawLine($pen,($cx+12),$cy,($cx+66),$cy)}
   $g.FillEllipse($br,($cx-10),($cy-10),20,20)
   $g.DrawString(([string]($i+1)),$fn,$bW,(New-Object Drawing.RectangleF(($cx-10),($cy-10),20,20)),$sf)
   $g.DrawString($names[$i],$f,$bTxt,(New-Object Drawing.RectangleF(($cx-28),($cy+12),56,16)),$sf)
  }
  $f.Dispose();$fn.Dispose();$sf.Dispose();$bGreen.Dispose();$bBlue.Dispose();$bGray.Dispose();$bTxt.Dispose();$bW.Dispose();$pen.Dispose()
 } catch {}
})
# ---- print mode card ----
$p2=Panel 20 208 840 94
$p2Title=Label $p2 '打印模式' 15 8 200 22 11 $true
$p2Hint=Label $p2 '点击即切换并设为系统默认 · 已打开的 Word 自动跟随' 380 9 445 20 9
$p2Hint.ForeColor=$muted;$p2Hint.TextAlign='MiddleRight';$p2Hint.Ellipsis=$true
$lanButton=Button $p2 '切换 LAN' 15 36 190 46 $true
$directButton=Button $p2 '切换 Wi-Fi Direct' 215 36 190 46 $true
$usbButton=Button $p2 'USB 有线' 415 36 190 46
$refreshButton=Button $p2 '刷新检测' 615 36 190 46
Set-Icon $usbButton $icUsb '#1C2D46' 18
Set-Icon $refreshButton $icRefresh '#1C2D46' 18
Set-ModeButtons ''
# ---- collapsible advanced settings ----
$advToggle=New-Object RoundButton
$advToggle.Location=New-Object Drawing.Point(20,310);$advToggle.Size=New-Object Drawing.Size(840,34)
$advToggle.Radius=8;$advToggle.LeftAlign=$true;$advToggle.ShowBorder=$true;$advToggle.BorderColor=[Drawing.Color]::FromArgb(208,219,232)
$advToggle.BackColor=[Drawing.Color]::White;$advToggle.ForeColor=$ink;$advToggle.Font=New-Object Drawing.Font('Microsoft YaHei UI',10,[Drawing.FontStyle]::Bold)
$advToggle.Cursor=[Windows.Forms.Cursors]::Hand
Set-Icon $advToggle $icGear '#1C2D46' 16
$form.Controls.Add($advToggle)
$script:advOpen=$false
$script:advDelta=156
$advToggle.Add_Click({
 $script:advOpen=-not [bool]$script:advOpen
 try {
  if($form.WindowState -eq 'Normal'){
   $d=if($script:advOpen){[int]$script:advDelta}else{-[int]$script:advDelta}
   $nh=$form.ClientSize.Height+$d
   try{$form.MinimumSize=New-Object Drawing.Size(0,0)}catch{}
   $form.ClientSize=New-Object Drawing.Size($form.ClientSize.Width,[Math]::Max(200,$nh))
  }
 } catch {}
 Update-Layout
})
$p3=Panel 20 348 840 150
$p3Title=Label $p3 '网络配置' 15 8 200 22 11 $true
$p3Hint=Label $p3 '修改后点保存设置；IP 变更需重新自动配置' 380 9 445 20 9
$p3Hint.ForeColor=$muted;$p3Hint.TextAlign='MiddleRight';$p3Hint.Ellipsis=$true
$labels=@('LAN IP','Direct IP','LAN Wi-Fi','Direct Wi-Fi','无线接口')
$fieldLabels=@();$fields=@()
for($i=0;$i -lt 5;$i++){
 $x=15;$y=34
 if($i -eq 1){$x=420};if($i -eq 2){$y=68};if($i -eq 3){$x=420;$y=68};if($i -eq 4){$y=102}
 $lb=Label $p3 $labels[$i] $x ($y+3) 97 24 10
 $fieldLabels+=$lb
 $t=New-Object Windows.Forms.TextBox;$t.Location=New-Object Drawing.Point(($x+99),$y);$t.Size=New-Object Drawing.Size(280,27);$t.Text=$cfg[$i];$t.BorderStyle='FixedSingle'
 $t.Font=New-Object Drawing.Font('Microsoft YaHei UI',10);$p3.Controls.Add($t);$fields+=$t
}
$save=Button $p3 '保存设置' 420 98 180 34
$setup=Button $p3 '自动配置' 610 98 190 34 $true
Set-Icon $save $icSave '#1C2D46' 16
Set-Icon $setup $icGear '#FFFFFF' 16
$autoUsb=Button $p3 '插入 USB 自动切换：已关闭' 15 132 400 34
Update-AutoUsbButton
# ---- auxiliary actions ----
$p4=Panel 20 506 840 46
$test=Button $p4 '打印测试页' 15 6 190 34
$queue=Button $p4 '打开打印队列' 215 6 190 34
$download=Button $p4 '官方驱动下载 ↗' 415 6 190 34
$wifiSettings=Button $p4 'Windows Wi-Fi 设置' 615 6 190 34
Set-Icon $test $icPrint '#1C2D46' 16
Set-Icon $queue $icList '#1C2D46' 16
Set-Icon $download $icDownload '#1C2D46' 16
Set-Icon $wifiSettings $icWifi '#1C2D46' 16
# ---- bottom row ----
$diag=Button $form '复制诊断信息' 20 560 210 34
$webButton=Button $form '打开打印机网页' 240 560 210 34
$legacyButton=Button $form '关闭 Windows 自动管理默认' 460 560 380 34
Set-Icon $diag $icCopy '#1C2D46' 16
Set-Icon $webButton $icGlobe '#1C2D46' 16
Set-Icon $legacyButton $icPower '#1C2D46' 16
Update-LegacyButton -1
# ---- log card ----
$logPanel=Panel 20 602 840 96
$logTitle=Label $logPanel '运行日志' 14 7 200 20 9 $true
$logTitle.ForeColor=$muted
$log=New-Object Windows.Forms.TextBox;$log.Location=New-Object Drawing.Point(14,28);$log.Size=New-Object Drawing.Size(812,58);$log.Multiline=$true;$log.ReadOnly=$true;$log.ScrollBars='Vertical';$log.BackColor=[Drawing.Color]::White;$log.ForeColor=$muted;$log.BorderStyle='None';$log.Font=New-Object Drawing.Font('Consolas',9);$logPanel.Controls.Add($log)
function Update-Steps([int]$st){
 $script:stepState=$st
 try{$stepPic.Invalidate()}catch{}
}
$script:inLayout=$false;$script:layoutAgain=$false;$script:layoutReady=$false
$script:minCh=0;$script:minCw=0
function Update-Layout([bool]$initial=$false){
 if($script:inLayout){return}
 $script:inLayout=$true;$script:layoutAgain=$false
 try {
  $W=$form.ClientSize.Width
  if($W -lt 300){return}
  $M=20;$cw=$W-2*$M;$open=[bool]$script:advOpen
  $hBtn=[Math]::Max(46,((Measure-LineH $lanButton.Font)+22))
  $hBtnSm=[Math]::Max(34,((Measure-LineH $usbButton.Font)+14))
  $hTitle=Measure-LineH $p2Title.Font
  # header
  $titleH=Measure-LineH $header.Font
  $header.Top=10;$header.Height=$titleH
  $sub.Top=10+$titleH-3;$sub.Height=Measure-LineH $sub.Font
  $y=[Math]::Max(($brand.Bottom+10),($sub.Top+$sub.Height+12))
  $ghW=[Math]::Max(172,((Measure-TextW $ghLink.Text $ghLink.Font)+18+6+30))
  $ghH=[Math]::Max(32,((Measure-LineH $ghLink.Font)+12))
  $ghLink.Location=New-Object Drawing.Point(($W-$M-$ghW),12);$ghLink.Size=New-Object Drawing.Size($ghW,$ghH)
  $verW=[Math]::Max(54,((Measure-TextW 'V2.2' $ver.Font)+22))
  $ver.Location=New-Object Drawing.Point(($W-$M-$verW),(12+$ghH+6));$ver.Size=New-Object Drawing.Size($verW,22)
  # status card (auto height: never clips wrapped text)
  $leftW=$cw-256;if($leftW -lt 220){$leftW=220}
  $lineTitle=Measure-LineH $status.Font
  $hStatus=Measure-TextH $status.Text $status.Font ($leftW-102)
  if($hStatus -lt $lineTitle){$hStatus=$lineTitle}
  $status.SetBounds(118,9,($leftW-102),($hStatus+4))
  $selTop=[Math]::Max(42,(9+$hStatus+4))
  $lineSel=Measure-LineH $selected.Font
  $hSel=Measure-TextH $selected.Text $selected.Font $leftW
  if($hSel -lt $lineSel){$hSel=$lineSel}
  $selected.SetBounds(16,$selTop,$leftW,($hSel+4))
  $detTop=$selTop+$hSel+4
  $lineDet=Measure-LineH $details.Font
  $hDet=Measure-TextH $details.Text $details.Font $leftW
  if($hDet -lt $lineDet){$hDet=$lineDet}
  $details.SetBounds(16,$detTop,$leftW,($hDet+4))
  $p1H=[Math]::Max(118,($detTop+$hDet+14))
  $p1.Location=New-Object Drawing.Point($M,$y);$p1.Size=New-Object Drawing.Size($cw,$p1H)
  $cancelButton.SetBounds(($cw-16-92),10,92,[Math]::Max(28,((Measure-LineH $cancelButton.Font)+10)))
  $stepPic.Location=New-Object Drawing.Point(($cw-16-212),40)
  # print mode card
  $y=$y+$p1H+12
  $row2=8+$hTitle+4
  $p2H=$row2+$hBtn+12
  $p2.Location=New-Object Drawing.Point($M,$y);$p2.Size=New-Object Drawing.Size($cw,$p2H)
  $p2Title.SetBounds(15,8,200,$hTitle)
  $p2Hint.SetBounds(($cw-15-430),8,430,$hTitle)
  $gap=10;$bw=[int][Math]::Floor(($cw-30-3*$gap)/4)
  $lanButton.SetBounds(15,$row2,$bw,$hBtn)
  $directButton.SetBounds((15+$bw+$gap),$row2,$bw,$hBtn)
  $usbButton.SetBounds((15+2*($bw+$gap)),$row2,$bw,$hBtn)
  $refreshButton.SetBounds((15+3*($bw+$gap)),$row2,$bw,$hBtn)
  # advanced toggle
  $y=$y+$p2H+10
  $advH=[Math]::Max(34,((Measure-LineH $advToggle.Font)+12))
  $advToggle.Location=New-Object Drawing.Point($M,$y);$advToggle.Size=New-Object Drawing.Size($cw,$advH)
  # network config card
  $p3Top=$y+$advH+6
  $tbH=[Math]::Max(27,((Measure-LineH $fields[0].Font)+8))
  $rowPitch=$tbH+8
  $r0=$row2;$r1=$r0+$rowPitch;$r2=$r1+$rowPitch;$r3=$r2+$rowPitch
  $p3H=[Math]::Max(($r3-3+$hBtnSm+12),($r2+$tbH+14))
  $script:advDelta=$p3H+6
  $colGap=20;$colW=[int][Math]::Floor(($cw-30-$colGap)/2)
  $lx=15;$rx=15+$colW+$colGap
  $lw=0
  foreach($lb in $fieldLabels){$wv=Measure-TextW $lb.Text $lb.Font;if($wv -gt $lw){$lw=$wv}}
  $lw=$lw+10
  $rows=@(@($lx,$r0,$colW),@($rx,$r0,$colW),@($lx,$r1,$colW),@($rx,$r1,$colW),@($lx,$r2,$colW))
  for($i=0;$i -lt 5;$i++){
   $cx0=$rows[$i][0];$cy0=$rows[$i][1];$cwn=$rows[$i][2]
   $lbH=Measure-LineH $fieldLabels[$i].Font
   $fieldLabels[$i].SetBounds($cx0,($cy0+[int](($tbH-$lbH)/2)),$lw,($lbH+2))
   $fields[$i].SetBounds(($cx0+$lw),$cy0,($cwn-$lw),$tbH)
  }
  $setupW=[int][Math]::Max(150,[Math]::Min(190,($colW*0.5)))
  $saveW=$colW-10-$setupW
  $autoUsb.SetBounds($lx,($r3-3),$colW,$hBtnSm)
  $save.SetBounds($rx,($r3-3),$saveW,$hBtnSm)
  $setup.SetBounds(($rx+$saveW+10),($r3-3),$setupW,$hBtnSm)
  $p3.Location=New-Object Drawing.Point($M,$p3Top);$p3.Size=New-Object Drawing.Size($cw,$p3H)
  $p3.Visible=$open
  $p3Title.SetBounds(15,8,200,$hTitle)
  $p3Hint.SetBounds(($cw-15-430),8,430,$hTitle)
  if($open){$advToggle.Text='－  高级设置：网络配置 / 自动配置（点击收起）'}
  else{$advToggle.Text='＋  高级设置：网络配置 / 自动配置（点击展开）'}
  # auxiliary card
  if($open){$y=$p3Top+$p3H+12}else{$y=$y+$advH+12}
  $p4H=6+$hBtnSm+6
  $p4.Location=New-Object Drawing.Point($M,$y);$p4.Size=New-Object Drawing.Size($cw,$p4H)
  $test.SetBounds(15,6,$bw,$hBtnSm)
  $queue.SetBounds((15+$bw+$gap),6,$bw,$hBtnSm)
  $download.SetBounds((15+2*($bw+$gap)),6,$bw,$hBtnSm)
  $wifiSettings.SetBounds((15+3*($bw+$gap)),6,$bw,$hBtnSm)
  # bottom row (widths follow measured text; legacy button gets the remaining space)
  $y=$y+$p4H+12
  $avail=$cw-20
  $minLegacy=[Math]::Max(280,((Measure-TextW $legacyButton.Text $legacyButton.Font)+16+6+30))
  $legacyW=[int][Math]::Max($minLegacy,[Math]::Floor($avail*0.475))
  if($legacyW -gt ($avail-240)){$legacyW=$avail-240}
  $smallW=[int][Math]::Floor(($avail-$legacyW)/2)
  $legacyW=$avail-2*$smallW
  $diag.SetBounds($M,$y,$smallW,$hBtnSm)
  $webButton.SetBounds(($M+$smallW+10),$y,$smallW,$hBtnSm)
  $legacyButton.SetBounds(($M+2*($smallW+10)),$y,$legacyW,$hBtnSm)
  # log card: fills remaining window height
  $logTop=$y+$hBtnSm+12
  $logTitleH=Measure-LineH $logTitle.Font
  $logHead=$logTitleH+12
  $minLogH=$logHead+58+10
  $ch=$form.ClientSize.Height
  $logH=[Math]::Max($minLogH,($ch-$logTop-16))
  $logPanel.Location=New-Object Drawing.Point($M,$logTop);$logPanel.Size=New-Object Drawing.Size($cw,$logH)
  $logTitle.SetBounds(14,7,200,$logTitleH)
  $log.SetBounds(14,$logHead,($cw-28),($logH-$logHead-10))
  # minimum window size from measured text (keeps every button label whole at any DPI)
  $minBtn=0
  foreach($b in @($lanButton,$directButton,$usbButton,$refreshButton,$test,$queue,$download,$wifiSettings)){
   $need=(Measure-TextW $b.Text $b.Font)+18+6+30
   if($need -gt $minBtn){$minBtn=$need}
  }
  $minCwRow=30+30+4*$minBtn
  $minBottom=(Measure-TextW $diag.Text $diag.Font)+(Measure-TextW $webButton.Text $webButton.Font)+(Measure-TextW $legacyButton.Text $legacyButton.Font)+3*(16+6+30)+20
  $minCwHead=68+(Measure-TextW $header.Text $header.Font)+24+$ghW+$M
  $minCw=[int][Math]::Max(760,[Math]::Max($minCwRow,[Math]::Max($minBottom,$minCwHead)))
  $minCh=$logTop+$minLogH+16
  $script:minCw=$minCw;$script:minCh=$minCh
  $bwnd=$form.Width-$form.ClientSize.Width;$bhnd=$form.Height-$form.ClientSize.Height
  if($bwnd -lt 0){$bwnd=0};if($bhnd -lt 0){$bhnd=0}
  $msW=$minCw+$bwnd;$msH=$minCh+$bhnd
  if($form.MinimumSize.Width -ne $msW -or $form.MinimumSize.Height -ne $msH){
   $form.MinimumSize=New-Object Drawing.Size($msW,$msH)
  }
  $laidW=$W;$laidH=$ch
  $needW=[Math]::Max($W,$minCw);$needH=[Math]::Max($ch,$minCh)
  if($needW -ne $W -or $needH -ne $ch){
   $form.ClientSize=New-Object Drawing.Size($needW,$needH)
  }
  if($form.ClientSize.Width -ne $laidW -or $form.ClientSize.Height -ne $laidH){$script:layoutAgain=$true}
 } catch {} finally {
  $script:inLayout=$false
  if($script:layoutAgain){$script:layoutAgain=$false;Update-Layout}
 }
}
Update-Layout
if($script:minCh -gt 0){
 try{ $form.ClientSize=New-Object Drawing.Size([Math]::Max(880,$script:minCw),$script:minCh) }catch{}
 Update-Layout
}
$script:layoutReady=$true
$form.Add_Resize({if($script:layoutReady -and -not $script:inLayout){Update-Layout}})

$buttons=@($lanButton,$directButton,$usbButton,$refreshButton,$save,$setup,$autoUsb,$test,$queue,$download,$wifiSettings,$diag,$webButton,$legacyButton)
$script:busy=$false;$script:target='';$script:lastMode='';$script:pendingMode='';$script:refreshBusy=$false
$script:driverOK=$true
$script:usbState=$null;$script:usbAutoLast='';$script:prevWifiMode='';$script:usbPending=$false;$script:usbWatch=$null;$script:usbDebounce=$null
$script:swTask=$null;$script:bgTask=$null;$script:pollTask=$null;$script:bgKind='';$script:logQueue=$null;$script:testQueue=''
$script:workerTicking=$false;$script:bgTicking=$false
$lanButton.Add_Click({Begin-Switch 'LAN'})
$directButton.Add_Click({Begin-Switch 'Direct'})
$usbButton.Add_Click({
 if($script:busy){return}
 if(-not $script:driverOK){Status '未安装 Brother 官方驱动' 'USB 检测已跳过：请先安装官方驱动；当前打印机配置保持原样。' 'warn';return}
 Set-UIBusy $true
 Update-Steps 1
 Status '正在检查 USB 连接…' '后台按「设备层 → 队列层 → 在线层」检查 USB 打印机。' 'info'
 Start-Bg 'usb' '$names,$driver' $usbBody @($names,$driver)
})
$autoUsb.Add_Click({
 if($script:busy){return}
 try {
  $script:autoUsbOn=if($script:autoUsbOn -eq '1'){'0'}else{'1'}
  if($script:cfg.Count -lt 6){$script:cfg+=$script:autoUsbOn}else{$script:cfg[5]=$script:autoUsbOn}
  Update-AutoUsbButton
  try { [void](New-Item -ItemType Directory -Path $cfgDir -Force); $script:cfg|ConvertTo-Json -Compress|Set-Content -LiteralPath $cfgPath -Encoding UTF8 } catch {}
  if($script:autoUsbOn -eq '1'){
   Status '已开启插入 USB 自动切换' '插入 USB 线并检测到在线队列时自动切到 USB；拔出后切回上次的 LAN / Direct 模式。' 'ok'
   Write-Log '设置变更：插入 USB 自动切换已开启。'
  } else {
   Status '已关闭插入 USB 自动切换' '插拔 USB 线只会刷新状态，不会自动改变默认打印机。' 'ok'
   Write-Log '设置变更：插入 USB 自动切换已关闭。'
  }
 } catch { Status '操作需要处理' $_.Exception.Message 'bad';Write-Log $_.Exception.Message }
})
$refreshButton.Add_Click({
 if($script:busy){return}
 try{Save-Settings}catch{Status '操作需要处理' $_.Exception.Message 'bad';Write-Log $_.Exception.Message;return}
 Set-UIBusy $true
 $script:refreshBusy=$true
 Status '正在刷新检测…' '后台读取 Wi-Fi、路由与打印端口状态，窗口保持响应。' 'info'
 if(-not (Start-Bg 'status' '$cfg,$names,$driver,$lastMode,[bool]$force' $statusBody @($cfg,$names,$driver,'',$true))){$script:refreshBusy=$false}
})
$save.Add_Click({Run {Save-Settings;Status '配置已保存' '若修改 IP，请点击自动配置以同步端口。';Write-Log '配置保存完成。'}})
$setup.Add_Click({
 if($script:busy){return}
 if(-not $script:driverOK){
  Status '未安装 Brother 官方驱动' '自动配置已取消：请先安装官方驱动，避免影响原本可用的 USB 打印。' 'warn'
  Write-Log '自动配置被拦截：未安装官方驱动，未创建或修改任何打印机与端口。'
  [void][Windows.Forms.MessageBox]::Show($form,("未检测到 Brother 官方打印驱动（"+$driver+"）。`r`n`r`n自动配置已取消，不会创建或修改任何打印机、端口或驱动。`r`n请先安装官方驱动后重试。"),'驱动未安装','OK','Warning')
  return
 }
 try{Save-Settings}catch{Status '操作需要处理' $_.Exception.Message 'bad';Write-Log $_.Exception.Message;return}
 Set-UIBusy $true
 Status '正在配置 LAN / Direct 队列' '已有正确端口将复用；修改 IP 会创建新端口并更新本工具的队列。' 'info'
 Start-Bg 'setup' '$cfg,$names,$driver,$setupCode' $setupBody @($cfg,$names,$driver,$setupCode)
})
$test.Add_Click({
 if($script:busy){return}
 try{Save-Settings}catch{Status '操作需要处理' $_.Exception.Message 'bad';Write-Log $_.Exception.Message;return}
 Set-UIBusy $true
 Status '正在检查打印条件…' '后台校验目标队列、Wi-Fi 模式与打印端口。' 'info'
 Start-Bg 'testcheck' '$cfg,$names,$driver,$target' $testCheckBody @($cfg,$names,$driver,$script:target)
})
$queue.Add_Click({
 if($script:busy){return}
 Set-UIBusy $true
 Start-Bg 'queue' '$cfg,$names,$driver,$target' $queueBody @($cfg,$names,$driver,$script:target)
})
$download.Add_Click({Start-Process 'https://support.brother.com/g/b/downloadtop.aspx?c=cn&lang=zh&prod=dcpt725dw_cn'})
$wifiSettings.Add_Click({Start-Process 'ms-settings:network-wifi'})
$webButton.Add_Click({
 try {
  $idx=0;if($script:lastMode -eq 'Direct'){$idx=1}
  $ip=[string]$cfg[$idx]
  $url='http://'+$ip+'/'
  Write-Log ('打开打印机网页：'+$url)
  Start-Process $url
 } catch {Status '无法打开打印机网页' $_.Exception.Message 'bad';Write-Log $_.Exception.Message}
})
$legacyButton.Add_Click({
 if($script:busy){return}
 try {
  $cur=Get-LegacyDefaultMode
  if($cur -eq 1){
   Update-LegacyButton 1
   Status 'Windows 自动管理默认已关闭' '默认打印机不会再被 Windows 改成“上次使用”的打印机；如需恢复，请在 Windows 设置 → 蓝牙和其他设备 → 打印机和扫描仪 中重新打开该开关。' 'ok'
   Write-Log 'Windows 自动管理默认已是关闭状态（LegacyDefaultPrinterMode=1），无需修改。'
   return
  }
  $k=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Microsoft\Windows NT\CurrentVersion\Windows',$true)
  if(-not $k){throw '无法以写入方式打开当前用户注册表项。'}
  try { $k.SetValue('LegacyDefaultPrinterMode',1,[Microsoft.Win32.RegistryValueKind]::DWord) } finally { $k.Close() }
  $now=Get-LegacyDefaultMode
  if($now -ne 1){throw ('写入后读回为 '+$now+'，未确认成功。')}
  Update-LegacyButton 1
  Status '已关闭 Windows 自动管理默认打印机' 'LegacyDefaultPrinterMode 已写入 1 并读回验证。之后默认打印机只听本工具和手动设置，不再被 Windows 改成“上次使用”的那台。' 'ok'
  Write-Log '已关闭 Windows 自动管理默认打印机：LegacyDefaultPrinterMode=1（已读回验证）。'
  Start-Poll $false
 } catch { Status '关闭失败' $_.Exception.Message 'bad'; Write-Log ('关闭 Windows 自动管理默认失败：'+$_.Exception.Message) }
})
$diag.Add_Click({
 if($script:busy){return}
 Set-UIBusy $true
 Status '正在收集诊断信息…' '后台读取打印机队列与 TCP 515 状态。' 'info'
 Start-Bg 'diag' '$cfg,$names,$driver' $diagBody @($cfg,$names,$driver)
})
# ------------------------------------------------------------------ timers --
$bgTimer=New-Object Windows.Forms.Timer;$bgTimer.Interval=150
$bgTimer.Add_Tick({
 if($script:bgTicking){return}
 $script:bgTicking=$true
 try {
  $t=$script:pollTask
  if($t -and $t.Async.IsCompleted){
   $script:pollTask=$null
   $res=$null
   try{$out=@($t.PS.EndInvoke($t.Async));if($out.Count -gt 0){$res=$out[$out.Count-1]}}catch{}
   Stop-Task $t
   try{Apply-StatusResult $res $false}catch{}
   if($script:usbPending -and -not $script:busy -and -not $script:swTask -and -not $script:bgTask){
    $script:usbPending=$false
    Start-Poll $true
   }
  }
  $t=$script:bgTask
  if($t -and $t.Async.IsCompleted){
   $script:bgTask=$null
   $res=$null;$err=''
   try{$out=@($t.PS.EndInvoke($t.Async));if($out.Count -gt 0){$res=$out[$out.Count-1]}}catch{$err=$_.Exception.Message}
   Stop-Task $t
   $kind=$script:bgKind;$script:bgKind=''
   try{Handle-BgResult $kind $res $err}catch{Status '操作需要处理' $_.Exception.Message 'bad';Write-Log $_.Exception.Message;if($script:busy){Set-UIBusy $false}}
  }
  if(-not $script:bgTask -and -not $script:pollTask){$bgTimer.Stop()}
 } finally {$script:bgTicking=$false}
})
$workerTimer=New-Object Windows.Forms.Timer;$workerTimer.Interval=200
$workerTimer.Add_Tick({
 if($script:workerTicking){return}
 $t=$script:swTask
 if(-not $t){$workerTimer.Stop();return}
 $script:workerTicking=$true
 try {
  Drain-WorkerLog
  if($t.Async.IsCompleted){
   $workerTimer.Stop()
   $res=$null;$err=''
   try{$out=@($t.PS.EndInvoke($t.Async));if($out.Count -gt 0){$res=$out[$out.Count-1]}}catch{$err=$_.Exception.Message}
   $script:swTask=$null
   Stop-Task $t
   Drain-WorkerLog
   if($res -and $res.OK){
    Write-Log '后台任务完成：Wi-Fi 与打印端口已验证。'
    Finish-Switch $true '' $res.Assessment ([string]$res.Queue)
   } else {
    $msg=if($res -and $res.Message){[string]$res.Message}else{'后台任务未返回结果。'}
    if($err){$msg+=' '+$err}
    if($res -and $res.Assessment){try{Show-Assessment $script:pendingMode $res.Assessment}catch{}}
    Finish-Switch $false $msg
   }
  }
 } finally {$script:workerTicking=$false}
})
$timer=New-Object Windows.Forms.Timer;$timer.Interval=3000
$timer.Add_Tick({
 if($script:busy -or $script:bgTask -or $script:pollTask -or $script:swTask){return}
 Start-Poll $false
})
$cancelButton.Add_Click({
 if(-not $script:busy -or -not $script:swTask){return}
 $workerTimer.Stop()
 $task=$script:swTask;$script:swTask=$null
 try {
  $state=@($task.PS,$task.RS)
  $cb=[System.AsyncCallback]{param($ar) $pair=$ar.AsyncState;try{$pair[0].EndStop($ar)}catch{};try{$pair[0].Dispose()}catch{};try{$pair[1].Close();$pair[1].Dispose()}catch{}}
  $null=$task.PS.BeginStop($cb,$state)
 } catch {try{$task.PS.Dispose()}catch{};try{$task.RS.Close();$task.RS.Dispose()}catch{}}
 Drain-WorkerLog
 Finish-Switch $false '用户已取消连接操作。'
})
$form.Add_FormClosing({param($s,$e)
 $timer.Stop();$bgTimer.Stop();$workerTimer.Stop()
 try{if($script:usbDebounce){$script:usbDebounce.Stop()}}catch{}
 try{if($script:usbWatch){$script:usbWatch.Unhook()}}catch{}
 foreach($t in @($script:swTask,$script:bgTask,$script:pollTask)){if($t){try{$t.PS.BeginStop($null,$null)}catch{}}}
 $script:swTask=$null;$script:bgTask=$null;$script:pollTask=$null
})
$form.Add_FormClosed({$timer.Stop();$timer.Dispose();$bgTimer.Stop();$bgTimer.Dispose();$workerTimer.Stop();$workerTimer.Dispose()
 try{if($script:usbDebounce){$script:usbDebounce.Stop();$script:usbDebounce.Dispose()}}catch{}
})
try {
 $bitmap=New-Object Drawing.Bitmap(32,32);$g=[Drawing.Graphics]::FromImage($bitmap)
 $g.Clear($blue);$g.FillRectangle([Drawing.Brushes]::White,8,3,16,11);$g.FillRectangle([Drawing.Brushes]::White,5,12,22,12)
 $g.FillRectangle([Drawing.Brushes]::White,9,20,14,9);$g.DrawLine([Drawing.Pens]::SteelBlue,11,24,21,24);$g.Dispose()
 $form.Icon=[Drawing.Icon]::FromHandle($bitmap.GetHicon())
}catch{}
$form.Add_Shown({
 $script:driverOK=Test-DriverInstalled $driver
 if(-not $script:driverOK){
  Write-Log ('启动检测：未安装 Brother 官方打印驱动（'+$driver+'）。')
  $msg="未检测到 Brother 官方打印驱动（"+$driver+"）。`r`n`r`n未安装官方驱动时继续使用本工具，可能导致原本可用的 USB 打印失效，且「自动配置」无法创建 LAN / Wi-Fi Direct 队列。`r`n`r`n建议先安装官方驱动后再使用。`r`n`r`n是(Y)：仍然继续使用（不推荐，自动配置与切换将被禁用）`r`n否(N)：打开官方驱动下载页并退出`r`n取消：退出程序"
  $ans=[Windows.Forms.MessageBox]::Show($form,$msg,'Brother 打印助手 · 驱动检测','YesNoCancel','Warning','Button2')
  if($ans -eq 'Yes'){
   Write-Log '用户选择在未安装官方驱动的状态下继续：自动配置与切换已禁用，不会修改任何打印机与端口，USB 打印保持原样。'
  } elseif($ans -eq 'No'){
   Write-Log '用户选择安装驱动：打开官方下载页并退出。'
   try { Start-Process 'https://support.brother.com/g/b/downloadtop.aspx?c=cn&lang=zh&prod=dcpt725dw_cn' } catch {}
   $form.Close();return
  } else {
   Write-Log '用户选择退出：未安装官方驱动，程序退出，未做任何修改。'
   $form.Close();return
  }
 } else {
  Write-Log '启动检测：Brother 官方驱动已安装。'
 }
 try {
  $script:usbWatch=New-Object UsbWatcher
  $script:usbWatch.Hook()
  $script:usbDebounce=New-Object Windows.Forms.Timer;$script:usbDebounce.Interval=1600
  $script:usbDebounce.Add_Tick({try{$script:usbDebounce.Stop();On-UsbChanged}catch{}})
  [UsbWatcher]::add_Changed({try{$script:usbDebounce.Stop();$script:usbDebounce.Start()}catch{}})
  Write-Log '已启用 USB 插拔监听（WM_DEVICECHANGE，去抖 1.6 秒）。'
 } catch { Write-Log ('USB 插拔监听启用失败：'+$_.Exception.Message) }
 if($script:autoUsbOn -eq '1'){Write-Log '设置：插入 USB 自动切换已开启。'}
 Set-UIBusy $true
 $script:refreshBusy=$true
 if(-not (Start-Bg 'status' '$cfg,$names,$driver,$lastMode,[bool]$force' $statusBody @($cfg,$names,$driver,'',$true))){$script:refreshBusy=$false}
 $timer.Start()
})
[void]$form.ShowDialog()
