<#
  Hallow Toolkit - tune-up, monitor, health, gaming, games, network, storage and quick tools for this PC.
  Double-click "Hallow Toolkit.bat" (or the Desktop shortcut) and click Yes on the admin prompt.

  Headless modes:
    -Mode Report   print a health report
    -Mode Quick    run the Quick Clean-up (add -NoRecycleBin to keep the Recycle Bin)
    -Mode Crash    print the crash detective report
    -Mode SessionStart / SessionEnd   game session on / off (used by Hallow Hub when a game starts and closes)
    -Mode Clean    scheduled clean-up (the daily task; cleans when the weekly / monthly slot is due; -DryRun measures only)
#>
param(
    [ValidateSet('Gui', 'Report', 'Quick', 'Crash', 'Backup', 'SessionStart', 'SessionEnd', 'Clean')]
    [string]$Mode = 'Gui',
    [switch]$NoRecycleBin,
    [string]$StartPage = 'Tune-up',
    [string]$Run = '',      # PreGame: run the pre-game check when the window opens (tray menu)
    [switch]$DryRun        # with -Mode Clean: measure only, delete nothing
)

$ErrorActionPreference = 'Continue'
$script:LogBox = $null
. (Join-Path $PSScriptRoot 'HallowCore.ps1')
# v5.8: any error nothing else caught is written to the crashes folder (the toolkit carries on as before)
trap { Write-HallowCrash $_ | Out-Null; continue }

if ($Mode -eq 'Gui' -and -not $IsAdmin -and -not $env:HALLOW_NO_ELEVATE) {
    try {
        Start-Process powershell.exe -Verb RunAs -ErrorAction Stop -ArgumentList @(
            '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$PSCommandPath`"", '-StartPage', $StartPage, '-Run', $(if ($Run) { $Run } else { 'none' }))
        exit
    } catch { $env:HALLOW_NO_ELEVATE = '1' }
}

if ($Mode -eq 'Report') { Invoke-HealthReport; return }
if ($Mode -eq 'Quick') { Invoke-QuickClean (-not $NoRecycleBin); return }
if ($Mode -eq 'Crash') { Invoke-CrashDetective; return }
if ($Mode -eq 'SessionStart') { Start-GameSession; return }
if ($Mode -eq 'SessionEnd') { Stop-GameSession; return }
if ($Mode -eq 'Clean') { [void](Invoke-ScheduledClean -DryRun:$DryRun); return }
if ($Mode -eq 'Backup' -and (Test-FamilyInstalled 'Vault')) { Log 'Weekly game-save backup skipped - Hallow Vault is installed and backs up your game saves.'; return }
if ($Mode -eq 'Backup') { & $SaveBackupWork (Get-DefaultBackupDir) 5 $false | ForEach-Object { Log "$_" }; return }

# ================================================================ WINDOW

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
try { [System.Windows.Forms.Application]::SetUnhandledExceptionMode([System.Windows.Forms.UnhandledExceptionMode]::CatchException) } catch { }
[System.Windows.Forms.Application]::add_ThreadException({ param($s, $e) Write-HallowCrash $e.Exception | Out-Null; Log "ERROR: $($e.Exception.Message)" })
# v5.8: "Hallow Toolkit closed unexpectedly last time" - once per crash report
function Show-CrashNotice {
    if ($env:HALLOW_SNAP) { return }   # v5.16: never pop a dialog while rendering snapshots
    $f = Get-NewCrashReport; if (-not $f) { return }
    $s = Get-Settings; $s | Add-Member LastCrashShown $f.Name -Force; Save-Settings $s
    $d = New-Object System.Windows.Forms.Form
    $d.Text = $AppName; $d.FormBorderStyle = 'FixedDialog'; $d.MaximizeBox = $false; $d.MinimizeBox = $false; $d.StartPosition = 'CenterParent'
    $d.ClientSize = New-Object System.Drawing.Size(440, 150); $d.BackColor = $C.Panel; $d.ForeColor = $C.Text; $d.Font = New-Font 9.5
    $l = New-Object System.Windows.Forms.Label
    $l.Text = "Hallow Toolkit closed unexpectedly last time ($($f.LastWriteTime.ToString('ddd h:mm tt'))).`n`nA crash report is kept on this PC only - nothing is sent anywhere."
    $l.Location = New-Object System.Drawing.Point(18, 16); $l.Size = New-Object System.Drawing.Size(404, 70); $d.Controls.Add($l)
    $x = 18
    foreach ($b in @(@('Show details', { Start-Process notepad.exe "`"$($f.FullName)`"" }), @('Open folder', { Start-Process explorer.exe "`"$CrashDir`"" }), @('OK', $null))) {
        $btn = New-Object System.Windows.Forms.Button
        $btn.Text = $b[0]; $btn.FlatStyle = 'Flat'; $btn.BackColor = $(if ($b[0] -eq 'OK') { $C.AccentFill } else { $C.PanelHi }); $btn.ForeColor = $(if ($b[0] -eq 'OK') { $C.AccentText } else { $C.Text })
        $btn.Size = New-Object System.Drawing.Size(128, 34); $btn.Location = New-Object System.Drawing.Point($x, 100); $x += 140
        $btn.Tag = $b[1]; $btn.Add_Click({ if ($this.Tag) { & $this.Tag }; $this.FindForm().Close() })
        $d.Controls.Add($btn); if ($b[0] -eq 'OK') { $d.AcceptButton = $btn }
    }
    Set-RoundLook $d
    try { Set-DarkChrome $d } catch { }
    [void]$d.ShowDialog($form); $d.Dispose()
}

function RGB($r, $g, $b) { [System.Drawing.Color]::FromArgb($r, $g, $b) }
# ---- themes (Tools tab > Theme; saved in settings.json). Accent = buttons/highlights, Second = section headers.
$ThemeAccents = [ordered]@{
    'Orange' = @{ Accent = RGB 255 122 26;  Hover = RGB 255 150 70;  Second = RGB 160 110 255 }
    'Purple' = @{ Accent = RGB 168 112 255; Hover = RGB 190 148 255; Second = RGB 90 200 200 }
    'Blue'   = @{ Accent = RGB 70 150 255;  Hover = RGB 110 175 255; Second = RGB 168 120 255 }
    'Green'  = @{ Accent = RGB 60 205 125;  Hover = RGB 100 225 155; Second = RGB 120 170 255 }
    'Red'    = @{ Accent = RGB 245 75 85;   Hover = RGB 255 110 118; Second = RGB 255 170 90 }
    'Pink'   = @{ Accent = RGB 255 105 185; Hover = RGB 255 140 205; Second = RGB 160 120 255 }
}
$ThemeBases = [ordered]@{
    'Hallow'   = @{ Bg = RGB 15 17 20; Nav = RGB 15 17 20; Panel = RGB 22 25 29; PanelHi = RGB 31 35 41; Muted = RGB 143 149 159; Grid = RGB 41 46 53 }   # v5.23: the family's Graphite look (0F1114 / 16191D / 1F2329)
    'Graphite' = @{ Bg = RGB 20 20 22; Nav = RGB 28 28 31; Panel = RGB 38 38 42; PanelHi = RGB 55 55 61; Muted = RGB 158 158 166; Grid = RGB 60 60 66 }
    'Navy'     = @{ Bg = RGB 13 17 27; Nav = RGB 19 25 39; Panel = RGB 29 37 55; PanelHi = RGB 43 53 77; Muted = RGB 150 160 184; Grid = RGB 52 62 86 }
    'OLED'     = @{ Bg = RGB 0 0 0;    Nav = RGB 10 10 12; Panel = RGB 22 22 26; PanelHi = RGB 40 40 46; Muted = RGB 150 150 160; Grid = RGB 50 50 56 }
}
$ts = Get-Settings
$ta = $ThemeAccents["$($ts.Theme)"]; if (-not $ta) { $ta = $ThemeAccents['Orange'] }
# v5.8: theme "Hallow accent" = the colour picked on the Hallow tab for all the Hallow apps (theme.json); text on it stays readable
$accentText = RGB 20 12 4
if ("$($ts.Theme)" -eq 'Shared') {
    $sh = Get-HallowAccentHex
    if ($sh) {
        $sc = ConvertFrom-HexColor $sh
        $ta = @{ Accent = $sc; Hover = (RGB ([math]::Min(255, $sc.R + 30)) ([math]::Min(255, $sc.G + 30)) ([math]::Min(255, $sc.B + 30))); Second = RGB 160 110 255 }
        if ((0.299 * $sc.R + 0.587 * $sc.G + 0.114 * $sc.B) -lt 140) { $accentText = RGB 255 255 255 }
    }
}
$tb = $ThemeBases["$($ts.ThemeBase)"]; if (-not $tb) { $tb = $ThemeBases['Hallow'] }
# v5.16: light or dark. Dark = the background picked above (unchanged). Light = the Hallow light palette; text and thin
# lines use the accent darkened until it reads on white, filled buttons keep the real accent (AccentFill).
function Get-ToolkitPalette([bool]$Light) {
    if (-not $Light) {
        return @{
            Bg = $tb.Bg; Nav = $tb.Nav; Panel = $tb.Panel; PanelHi = $tb.PanelHi; Grid = $tb.Grid
            Accent = $ta.Accent; AccentHover = $ta.Hover; AccentText = $accentText; Purple = $ta.Second
            AccentFill = $ta.Accent; AccentFillHover = $ta.Hover
            Text = RGB 236 238 241; Muted = $tb.Muted; Good = RGB 110 210 140; Warn = RGB 240 190 90; Bad = RGB 240 90 90
            Line = [System.Drawing.Color]::FromArgb(70, $tb.Grid); LineHot = $tb.Grid; BarLine = $tb.PanelHi; SwitchOff = RGB 85 91 102; Light = $false
        }
    }
    $txt = Get-LightTextAccent $ta.Accent 4.5 (RGB 235 237 241); $fill = Get-LightAccentFill $ta.Accent
    $fh = RGB ([int]($fill.R * 0.9)) ([int]($fill.G * 0.9)) ([int]($fill.B * 0.9))
    @{
        Bg = RGB 245 246 248; Nav = RGB 245 246 248; Panel = RGB 255 255 255; PanelHi = RGB 235 237 241; Grid = RGB 217 221 227
        Accent = $txt; AccentHover = $txt; AccentText = (Get-AccentFillText $fill); Purple = RGB 122 92 192
        AccentFill = $fill; AccentFillHover = $fh
        Text = RGB 22 24 28; Muted = RGB 95 101 112; Good = RGB 27 122 68; Warn = RGB 143 91 0; Bad = RGB 194 51 63
        Line = RGB 217 221 227; LineHot = RGB 180 186 196; BarLine = RGB 224 227 232; SwitchOff = RGB 125 131 142; Light = $true
    }
}
$script:LookLight = ((Resolve-HallowLook "$($ts.Look)" (Get-HallowMode)) -eq 'light')
if ($env:HALLOW_LOOK -in 'light', 'dark') { $script:LookLight = ($env:HALLOW_LOOK -eq 'light') }   # developer snapshots only
$C = Get-ToolkitPalette $script:LookLight
function New-Font([float]$Size, [string]$Style = 'Regular', [string]$Family = 'Segoe UI') { New-Object System.Drawing.Font($Family, $Size, [System.Drawing.FontStyle]$Style) }
# v5.1 look: rounded shapes, dark title bar and dark scrollbars
function New-RoundPath([float]$X, [float]$Y, [float]$W, [float]$H, [float]$R) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $d = $R * 2
    $p.AddArc($X, $Y, $d, $d, 180, 90); $p.AddArc(($X + $W - $d), $Y, $d, $d, 270, 90)
    $p.AddArc(($X + $W - $d), ($Y + $H - $d), $d, $d, 0, 90); $p.AddArc($X, ($Y + $H - $d), $d, $d, 90, 90); $p.CloseFigure(); $p
}
if (-not ('HallowDark' -as [type])) {
    Add-Type -Namespace '' -Name HallowDark -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(System.IntPtr h, int a, ref int v, int s);
[System.Runtime.InteropServices.DllImport("uxtheme.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)] public static extern int SetWindowTheme(System.IntPtr h, string app, string id);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern System.IntPtr SendMessage(System.IntPtr h, int m, System.IntPtr w, System.IntPtr l);
'@
}
function Set-DarkChrome($Control, [switch]$Live) {
    try {
        # v5.17: number boxes (NumericUpDown) draw their own border with the Edit visual style, and a window theme on them
        # makes that fail (a red cross, then no more painting until the toolkit reopens). Their colours come from
        # BackColor / ForeColor, which the live switch swaps, so they get no window theme in either look.
        if ($Control -is [System.Windows.Forms.UpDownBase]) { return }
        if ($Control -is [System.Windows.Forms.Form]) { $v = $(if ($script:LookLight) { 0 } else { 1 }); [void][HallowDark]::DwmSetWindowAttribute($Control.Handle, 20, [ref]$v, 4) }
        elseif ($Control -is [System.Windows.Forms.ScrollableControl] -or $Control -is [System.Windows.Forms.TextBoxBase] -or $Control -is [System.Windows.Forms.ListView] -or $Control -is [System.Windows.Forms.ListBox]) {
            [void][HallowDark]::SetWindowTheme($Control.Handle, $(if (-not $script:LookLight) { 'DarkMode_Explorer' } elseif ($Control -is [System.Windows.Forms.ListView]) { 'Explorer' } else { [NullString]::Value }), [NullString]::Value)   # NULL = the default theme ($null would pass "" and switch theming off; v5.23: in dark too, so its scroll bars are dark)
        }
        if ($Control -is [System.Windows.Forms.ListView]) {   # v5.23: the header's empty end too (it stayed white in dark); 0x101F = LVM_GETHEADER
            $hd = [HallowDark]::SendMessage($Control.Handle, 0x101F, [IntPtr]::Zero, [IntPtr]::Zero)
            if ($hd -ne [IntPtr]::Zero) { [void][HallowDark]::SetWindowTheme($hd, $(if ($script:LookLight) { 'ItemsView' } else { 'DarkMode_ItemsView' }), [NullString]::Value) }
        }
        foreach ($c in $Control.Controls) { Set-DarkChrome $c -Live:$Live }
    } catch { }
}
# v5.23 look (Graphite, matches Hallow Hub): the pages as icons in a slim bar on the left - muted until open, the open one in
# normal text on the lighter panel colour. Pages that don't fit a very low window go into the More button at the end of the bar.
$script:RailFont = New-Object System.Drawing.Font('Segoe UI Semibold', [float]8.25, [System.Drawing.FontStyle]::Regular)
$script:CueProp = [System.Windows.Forms.Control].GetProperty('ShowFocusCues', [System.Reflection.BindingFlags]'NonPublic, Instance')
function Test-FocusCue($Control) { $Control.Focused -and [bool]$script:CueProp.GetValue($Control, $null) }   # focused from the keyboard
# a rounded outline inside the control: the keyboard focus, a picked colour
function Draw-Ring($g, [float]$Inset, [int]$W, [int]$H, [float]$R, $Color, [float]$Thick) {
    $rp = New-RoundPath $Inset $Inset ($W - 1 - 2 * $Inset) ($H - 1 - 2 * $Inset) ([math]::Max(1, $R - $Inset))
    $pen = New-Object System.Drawing.Pen($Color, $Thick); $g.DrawPath($pen, $rp); $pen.Dispose(); $rp.Dispose()
}
$script:RailPaint = {
    param($s, $e)
    $g = $e.Graphics; $w = $s.Width; $h = $s.Height
    $on = $(if ($s.Tag -eq '*more*') { $script:MorePages -contains $script:CurrentPage } else { $s.Tag -eq $script:CurrentPage })
    $hot = $s.ClientRectangle.Contains($s.PointToClient([System.Windows.Forms.Cursor]::Position))
    $g.Clear($s.Parent.BackColor); $g.SmoothingMode = 'AntiAlias'
    if ($on -or $hot) {
        $rp = New-RoundPath 0 0 ($w - 1) ($h - 1) ([math]::Min(14, $h / 2.6))
        $br = New-Object System.Drawing.SolidBrush($(if ($on) { $C.PanelHi } else { $C.Panel })); $g.FillPath($br, $rp); $br.Dispose(); $rp.Dispose()
    }
    if (Test-FocusCue $s) { Draw-Ring $g 1 $w $h ([math]::Min(14, $h / 2.6)) $C.Text 1.5 }
    $g.SmoothingMode = 'Default'
    $col = $(if ($on -or $hot) { $C.Text } else { $C.Muted })
    $name = $(if ($s.Tag -eq '*more*') { 'ellipsis' } else { $PageIcons["$($s.Tag)"] })
    $img = $(if ($name) { Get-Icon $name $col 22 } else { $null })
    if ($img) { $g.DrawImage($img, [int](($w - 22) / 2), [int](($h - 22) / 2), 22, 22) }
    else {   # no icon font: the start of the page's name
        $t = "$($s.Text)"; if ($t.Length -gt 5) { $t = $t.Substring(0, 5) }
        [System.Windows.Forms.TextRenderer]::DrawText($g, $t, $script:RailFont, (New-Object System.Drawing.Rectangle(0, 0, $w, $h)), $col, [System.Windows.Forms.TextFormatFlags]'HorizontalCenter, VerticalCenter, SingleLine, NoPrefix, NoPadding')
    }
}
# v5.23: round corners for everything Windows draws square. Buttons are painted (their colours stay in BackColor / FlatAppearance, so
# the live light / dark switch keeps working), cards too; lists and drop-downs are clipped; text boxes sit in a rounded field.
$script:RoundPaint = {
    param($s, $e)
    $g = $e.Graphics; $w = $s.Width; $h = $s.Height; $flat = $s.FlatAppearance; $r = [math]::Min(12, $h / 2)
    $hot = $s.Enabled -and $s.ClientRectangle.Contains($s.PointToClient([System.Windows.Forms.Cursor]::Position))
    $bg = $(if ($hot -and -not $flat.MouseOverBackColor.IsEmpty) { $flat.MouseOverBackColor } else { $s.BackColor })
    $g.Clear($(if ($s.Parent) { $s.Parent.BackColor } else { $C.Bg })); $g.SmoothingMode = 'AntiAlias'
    $in = $(if ($flat.BorderSize -ge 3) { 4 } else { 0 })   # the picked colour: a ring with a gap around it
    $rp = New-RoundPath $in $in ($w - 1 - 2 * $in) ($h - 1 - 2 * $in) ($r - $in / 2)
    $br = New-Object System.Drawing.SolidBrush($bg); $g.FillPath($br, $rp); $br.Dispose(); $rp.Dispose()
    if ($in) { Draw-Ring $g 1 $w $h $r $C.Text 2 } elseif ($flat.BorderSize -gt 0) { Draw-Ring $g 0 $w $h $r $C.Grid 1 }
    if (Test-FocusCue $s) { Draw-Ring $g $(if ($in) { 5 } else { 2 }) $w $h $r $s.ForeColor 1.5 }
    $g.SmoothingMode = 'Default'
    $tf = [System.Windows.Forms.TextFormatFlags]'VerticalCenter, SingleLine, EndEllipsis, NoPrefix'
    $t = "$($s.Text)"; $img = $s.Image; $x = 6; $tw = $w - 12
    if ($img) {
        $need = $img.Width + $(if ($t) { 6 + [System.Windows.Forms.TextRenderer]::MeasureText($g, $t, $s.Font, (New-Object System.Drawing.Size(1000, 100)), $tf).Width } else { 0 })
        $x = [math]::Max(6, [int](($w - $need) / 2)); $g.DrawImage($img, $x, [int](($h - $img.Height) / 2), $img.Width, $img.Height); $x += $img.Width + 6; $tw = $w - $x - 4
    } else { $tf = $tf -bor [System.Windows.Forms.TextFormatFlags]::HorizontalCenter }
    if ($t) { [System.Windows.Forms.TextRenderer]::DrawText($g, $t, $s.Font, (New-Object System.Drawing.Rectangle($x, 0, $tw, $h)), $(if ($s.Enabled) { $s.ForeColor } else { $C.Muted }), $tf) }
}
$script:CardPaint = {
    param($s, $e)
    $g = $e.Graphics; $g.Clear($(if ($s.Parent) { $s.Parent.BackColor } else { $C.Bg })); $g.SmoothingMode = 'AntiAlias'
    $rp = New-RoundPath 0 0 ($s.Width - 1) ($s.Height - 1) ([math]::Min(16, $s.Height / 2.8))
    $br = New-Object System.Drawing.SolidBrush($s.BackColor); $g.FillPath($br, $rp); $br.Dispose(); $rp.Dispose(); $g.SmoothingMode = 'Default'
}
function Set-RoundCard($Panel) { $Panel.Add_Paint($script:CardPaint); $Panel.Add_Resize({ $this.Invalidate() }) }
$script:RoundClips = New-Object 'System.Runtime.CompilerServices.ConditionalWeakTable[object,object]'
function Update-RoundClip($Control) {
    $r = 0; if (-not $script:RoundClips.TryGetValue($Control, [ref]$r) -or $Control.Width -lt 4 -or $Control.Height -lt 4) { return }
    $p = New-RoundPath 0 0 $Control.Width $Control.Height ([math]::Min([float]$r, $Control.Height / 2)); $old = $Control.Region
    $Control.Region = New-Object System.Drawing.Region $p; $p.Dispose(); if ($old) { $old.Dispose() }
}
function Set-RoundClip($Control, [int]$Radius) { $script:RoundClips.Add($Control, $Radius); Update-RoundClip $Control; $Control.Add_Resize({ Update-RoundClip $this }) }
# a text box in a flow: its place is taken by a rounded field with the box, without its square border, inside
function Set-RoundField($Box) {
    $flow = $Box.Parent; $i = $flow.Controls.GetChildIndex($Box); $break = $flow.GetFlowBreak($Box); $w = $Box.Width; $m = $Box.Margin
    $p = New-Object System.Windows.Forms.Panel; $p.BackColor = $Box.BackColor; $p.Margin = $m; $p.Cursor = [System.Windows.Forms.Cursors]::IBeam
    $Box.BorderStyle = 'None'; $Box.Margin = New-Object System.Windows.Forms.Padding(0)
    $h = $Box.PreferredHeight; $p.Size = New-Object System.Drawing.Size($w, ($h + 14))
    $p.Controls.Add($Box); $Box.Location = New-Object System.Drawing.Point(12, 7); $Box.Width = $w - 24
    $p.Tag = $Box; $p.Add_Click({ [void]$this.Tag.Focus() }); Set-RoundCard $p
    $Box.Tag = $p; $p.Add_Paint({ param($s, $e) if ($s.Tag.Focused) { $e.Graphics.SmoothingMode = 'AntiAlias'; Draw-Ring $e.Graphics 0 $s.Width $s.Height ([math]::Min(16, $s.Height / 2.8)) $C.Accent 1.5 } })
    $Box.Add_GotFocus({ $this.Parent.Invalidate() }); $Box.Add_LostFocus({ $this.Parent.Invalidate() })
    $flow.Controls.Add($p); $flow.Controls.SetChildIndex($p, $i); $flow.SetFlowBreak($p, $break)
}
# drop-downs: Windows draws a square frame and a bright arrow button; this paints a quiet field and a small arrow over them
Import-HallowType 'HallowComboSkin' @'
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Windows.Forms;
public class HallowComboSkin : NativeWindow {
    readonly ComboBox box;
    public HallowComboSkin(ComboBox b) {
        box = b;
        if (b.IsHandleCreated) AssignHandle(b.Handle);
        b.HandleCreated += delegate { AssignHandle(box.Handle); };
        b.GotFocus += delegate { box.Invalidate(); };
        b.LostFocus += delegate { box.Invalidate(); };
    }
    protected override void WndProc(ref Message m) {
        if (m.Msg == 0x82) { ReleaseHandle(); return; }
        base.WndProc(ref m);
        if (m.Msg != 0x0F || box.IsDisposed || box.Width < 40) return;
        using (Graphics g = Graphics.FromHwnd(m.HWnd)) {
            int w = box.Width, h = box.Height, a = SystemInformation.VerticalScrollBarWidth + 3;
            using (SolidBrush br = new SolidBrush(box.BackColor)) {
                g.FillRectangle(br, w - a, 0, a, h); g.FillRectangle(br, 0, 0, w, 3); g.FillRectangle(br, 0, h - 3, w, 3); g.FillRectangle(br, 0, 0, 2, h);
            }
            g.SmoothingMode = SmoothingMode.AntiAlias;
            using (Pen p = new Pen(box.Enabled ? box.ForeColor : SystemColors.GrayText, 1.5f)) {
                float x = w - 14, y = h / 2f - 1.5f;
                g.DrawLines(p, new PointF[] { new PointF(x - 4, y), new PointF(x, y + 4), new PointF(x + 4, y) });
                if (box.Focused) using (GraphicsPath gp = new GraphicsPath()) {
                    float d = 16, W = w - 2, H = h - 2;
                    gp.AddArc(1, 1, d, d, 180, 90); gp.AddArc(W - d, 1, d, d, 270, 90); gp.AddArc(W - d, H - d, d, d, 0, 90); gp.AddArc(1, H - d, d, d, 90, 90); gp.CloseFigure();
                    g.DrawPath(p, gp);
                }
            }
        }
    }
}
'@ @('System.Windows.Forms', 'System.Drawing')
$script:ComboSkins = New-Object System.Collections.ArrayList
function Set-RoundLook($Root) {
    foreach ($c in @($Root.Controls)) {
        if ($c -is [System.Windows.Forms.Button]) { if (-not $allButtons.Contains($c) -and -not $navButtons.Contains($c) -and $c -ne $moreBtn) { $c.Add_Paint($script:RoundPaint) } }
        elseif ($c -is [System.Windows.Forms.ListView]) { Set-RoundClip $c 14 }
        elseif ($c -is [System.Windows.Forms.CheckedListBox]) { Set-RoundClip $c 6 }   # small: the first tick box sits in the corner
        elseif ($c -is [System.Windows.Forms.ComboBox]) { [void]$script:ComboSkins.Add((New-Object HallowComboSkin $c)); Set-RoundClip $c 9 }
        elseif ($c -is [System.Windows.Forms.TextBox] -and $c.BorderStyle -eq 'FixedSingle' -and $c.Parent -is [System.Windows.Forms.FlowLayoutPanel]) { Set-RoundField $c }
        elseif ($c -isnot [System.Windows.Forms.UpDownBase]) { Set-RoundLook $c }
    }
}
# Slim scroll bars (like Hallow Hub's): the real scroll bar is clipped off the right edge and this thin one is drawn instead.
Import-HallowType 'HallowSlimBar' @'
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Windows.Forms; using System.Runtime.InteropServices;
public class HallowSlimBar : Control {
    [StructLayout(LayoutKind.Sequential)] struct SI { public int cbSize, fMask, nMin, nMax, nPage, nPos, nTrackPos; }
    [DllImport("user32.dll")] static extern bool GetScrollInfo(IntPtr h, int bar, ref SI si);
    [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr h, int msg, IntPtr w, IntPtr l);
    public Control Target;
    Timer timer; bool drag, hot; int dragOff; string last = "";
    public HallowSlimBar() {
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
        Width = 10; Cursor = Cursors.Default; TabStop = false;
        timer = new Timer(); timer.Interval = 120; timer.Tick += delegate { Poll(); }; timer.Start();
    }
    protected override void Dispose(bool d) { if (d && timer != null) { timer.Dispose(); timer = null; } base.Dispose(d); }
    bool Info(out int min, out int range, out int page, out int pos) {
        min = 0; range = 0; page = 0; pos = 0;
        if (Target == null || !Target.IsHandleCreated) return false;
        SI si = new SI(); si.cbSize = Marshal.SizeOf(typeof(SI)); si.fMask = 0x17;
        if (!GetScrollInfo(Target.Handle, 1, ref si)) return false;
        min = si.nMin; range = si.nMax - si.nMin + 1; page = si.nPage; pos = si.nPos;
        return page > 0 && range > page;
    }
    void Poll() {
        if (!Visible || Target == null) return;
        int a, b, c, d; bool ok = Info(out a, out b, out c, out d);
        string s = ok + "|" + a + "|" + b + "|" + c + "|" + d + "|" + Height;
        if (s != last) { last = s; Invalidate(); }
    }
    Rectangle Thumb() {
        int min, range, page, pos; if (!Info(out min, out range, out page, out pos)) return Rectangle.Empty;
        int h = Height - 4; int th = Math.Max(28, (int)((long)h * page / range));
        int ty = 2 + (int)((long)(h - th) * (pos - min) / Math.Max(1, range - page));
        return new Rectangle(0, ty, Width, th);
    }
    void ScrollTo(int thumbTop) {
        int min, range, page, pos; if (!Info(out min, out range, out page, out pos)) return;
        Rectangle t = Thumb(); int h = Height - 4 - t.Height; if (h <= 0) return;
        int p = min + (int)((long)Math.Max(0, Math.Min(h, thumbTop - 2)) * (range - page) / h);
        ScrollableControl sc = Target as ScrollableControl;
        if (sc != null) { sc.AutoScrollPosition = new Point(-sc.AutoScrollPosition.X, p); }
        else { SendMessage(Target.Handle, 0x115, (IntPtr)(4 | (p << 16)), IntPtr.Zero); SendMessage(Target.Handle, 0x115, (IntPtr)8, IntPtr.Zero); }
        Poll();
    }
    protected override void OnPaint(PaintEventArgs e) {
        e.Graphics.Clear(BackColor);
        Rectangle t = Thumb(); if (t.IsEmpty) return;
        int w = (hot || drag) ? 6 : 4; int x = Width - w - 2;
        e.Graphics.SmoothingMode = SmoothingMode.AntiAlias;
        using (GraphicsPath p = new GraphicsPath()) {
            p.AddArc(x, t.Y, w, w, 180, 180); p.AddArc(x, t.Bottom - w, w, w, 0, 180); p.CloseFigure();
            using (SolidBrush br = new SolidBrush(Color.FromArgb((hot || drag) ? 170 : 110, ForeColor))) e.Graphics.FillPath(br, p);
        }
    }
    protected override void OnMouseEnter(EventArgs e) { hot = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { hot = false; Invalidate(); base.OnMouseLeave(e); }
    protected override void OnMouseDown(MouseEventArgs e) {
        Rectangle t = Thumb(); if (t.IsEmpty || e.Button != MouseButtons.Left) return;
        if (t.Contains(0, e.Y)) { drag = true; dragOff = e.Y - t.Y; Capture = true; }
        else { ScrollTo(e.Y - t.Height / 2); }
        Invalidate();
    }
    protected override void OnMouseMove(MouseEventArgs e) { if (drag) ScrollTo(e.Y - dragOff); base.OnMouseMove(e); }
    protected override void OnMouseUp(MouseEventArgs e) { drag = false; Capture = false; Invalidate(); base.OnMouseUp(e); }
    protected override void OnMouseWheel(MouseEventArgs e) {
        Rectangle t = Thumb(); if (t.IsEmpty) return;
        ScrollableControl sc = Target as ScrollableControl;
        if (sc != null) { sc.AutoScrollPosition = new Point(-sc.AutoScrollPosition.X, Math.Max(0, -sc.AutoScrollPosition.Y - e.Delta)); Poll(); }
        else { SendMessage(Target.Handle, 0x115, (IntPtr)(e.Delta > 0 ? 0 : 1), IntPtr.Zero); SendMessage(Target.Handle, 0x115, (IntPtr)(e.Delta > 0 ? 0 : 1), IntPtr.Zero); SendMessage(Target.Handle, 0x115, (IntPtr)(e.Delta > 0 ? 0 : 1), IntPtr.Zero); Poll(); }
    }
}
'@ @('System.Windows.Forms', 'System.Drawing')
# Puts $Inner (a scrolling control) in a clip panel inside $Outer, its own scroll bar hidden past the right edge, with a slim bar beside it.
function Add-SlimScroll($Outer, $Inner) {
    $clip = New-Object System.Windows.Forms.Panel; $clip.Dock = 'Fill'
    $Outer.Controls.Add($clip)
    $bar = New-Object HallowSlimBar; $bar.Dock = 'Right'; $bar.Target = $Inner; $bar.ForeColor = $C.Muted
    $Outer.Controls.Add($bar)
    $Inner.Location = New-Object System.Drawing.Point(0, 0); $Inner.Anchor = 'Top, Left'
    $clip.Controls.Add($Inner)
    $clip.Tag = $Inner
    $clip.Add_Resize({ $in = $this.Tag; $in.Size = New-Object System.Drawing.Size(($this.Width + [System.Windows.Forms.SystemInformation]::VerticalScrollBarWidth), $this.Height) })
    $bar
}

$form = New-Object System.Windows.Forms.Form
$form.Text = $AppName
$form.Size = New-Object System.Drawing.Size(1200, 800)
$form.MinimumSize = New-Object System.Drawing.Size(1040, 680)   # v5.23: 40 wider for the icon bar
$form.StartPosition = 'CenterScreen'
$form.BackColor = $C.Bg
$form.ForeColor = $C.Text
$form.Font = New-Font 10
$iconPath = Join-Path $PSScriptRoot 'hallow.ico'
if (Test-Path $iconPath) { try { $form.Icon = New-Object System.Drawing.Icon $iconPath } catch { } }

# ---- v5.23 layout (like Hallow Hub): the pages as icons on the left, the page, the activity log under it, a slim status
# line at the bottom. Fill is added first so the docked edges win.
$right = New-Object System.Windows.Forms.Panel
$right.Dock = 'Fill'
$right.Padding = New-Object System.Windows.Forms.Padding(24, 16, 14, 12)
$form.Controls.Add($right)

$pagesHost = New-Object System.Windows.Forms.Panel
$pagesHost.Dock = 'Fill'
$right.Controls.Add($pagesHost)

$logWrap = New-Object System.Windows.Forms.Panel
$logWrap.Dock = 'Bottom'; $logWrap.Height = 184
$logWrap.Padding = New-Object System.Windows.Forms.Padding(0, 10, 10, 0)
$right.Controls.Add($logWrap)

$logCard = New-Object System.Windows.Forms.Panel
$logCard.Dock = 'Fill'; $logCard.BackColor = $C.Panel; $logCard.Padding = New-Object System.Windows.Forms.Padding(12, 8, 2, 8)
$logWrap.Controls.Add($logCard); Set-RoundCard $logCard
$log = New-Object System.Windows.Forms.TextBox
$log.Multiline = $true; $log.ScrollBars = 'Vertical'; $log.ReadOnly = $true; $log.WordWrap = $true
$log.BackColor = $C.Panel; $log.ForeColor = $C.Text; $log.BorderStyle = 'None'
$log.Font = New-Font 9.5 'Regular' 'Consolas'
$script:LogScroll = Add-SlimScroll $logCard $log
$logTitle = New-Object System.Windows.Forms.Label
$logTitle.Text = 'ACTIVITY'; $logTitle.Dock = 'Top'; $logTitle.Height = 24; $logTitle.ForeColor = $C.Muted; $logTitle.Font = New-Font 8.25 'Regular' 'Segoe UI Semibold'
$logTitle.TextAlign = 'TopLeft'
$logWrap.Controls.Add($logTitle)
$script:LogBox = $log

# ---- status bar: background work on the left (with a slim moving bar), admin mode and version on the right
$status = New-Object System.Windows.Forms.Panel
$status.Dock = 'Bottom'; $status.Height = 28; $status.BackColor = $C.Bg
$status.Padding = New-Object System.Windows.Forms.Padding(24, 0, 24, 4)
$form.Controls.Add($status)
$statusText = New-Object System.Windows.Forms.Label
$statusText.Dock = 'Fill'; $statusText.TextAlign = 'MiddleLeft'; $statusText.ForeColor = $C.Muted; $statusText.Font = New-Font 8.75
$statusText.UseMnemonic = $false; $statusText.AutoEllipsis = $true; $statusText.Text = 'Ready'
$status.Controls.Add($statusText)
$statusProg = New-Object System.Windows.Forms.Panel
$statusProg.Dock = 'Left'; $statusProg.Width = 0
$script:ProgPhase = 0
$statusProg.Add_Paint({
    param($s, $e)
    $g = $e.Graphics; $g.Clear($s.Parent.BackColor)
    $y = [int](($s.Height - 4) / 2); $w = $s.Width - 12
    if ($w -le 0) { return }
    $tb = New-Object System.Drawing.SolidBrush($C.PanelHi); $g.FillRectangle($tb, 0, $y, $w, 4); $tb.Dispose()
    $seg = [int]($w * 0.35); $x = [int](($script:ProgPhase % 100) / 100 * ($w + $seg)) - $seg
    $x0 = [math]::Max(0, $x); $x1 = [math]::Min($w, $x + $seg)
    if ($x1 -gt $x0) { $ab = New-Object System.Drawing.SolidBrush($C.AccentFill); $g.FillRectangle($ab, $x0, $y, ($x1 - $x0), 4); $ab.Dispose() }
})
$status.Controls.Add($statusProg)
$brand2 = New-Object System.Windows.Forms.Label
$brand2.Text = "v$AppVersion"; $brand2.Font = New-Font 8.75; $brand2.ForeColor = $C.Muted
$brand2.Dock = 'Right'; $brand2.AutoSize = $true; $brand2.TextAlign = 'MiddleRight'; $brand2.Padding = New-Object System.Windows.Forms.Padding(14, 4, 0, 0)
$status.Controls.Add($brand2)
$adminLbl = New-Object System.Windows.Forms.Label
$adminLbl.Dock = 'Right'; $adminLbl.AutoSize = $true; $adminLbl.TextAlign = 'MiddleRight'; $adminLbl.Padding = New-Object System.Windows.Forms.Padding(14, 4, 0, 0)
$adminLbl.Font = New-Font 8.75; $adminLbl.UseMnemonic = $false
if ($IsAdmin) { $adminLbl.Text = 'Admin mode - all tools available'; $adminLbl.ForeColor = $C.Muted }
else { $adminLbl.Text = 'Limited mode (no admin) - some tools are skipped'; $adminLbl.ForeColor = $C.Warn }
$status.Controls.Add($adminLbl)
$progTimer = New-Object System.Windows.Forms.Timer
$progTimer.Interval = 40
$progTimer.Add_Tick({ $script:ProgPhase = ($script:ProgPhase + 1) % 100; $statusProg.Invalidate() })
# called by the job timer: what is running in the background right now
function Update-StatusBar {
    $n = $script:Jobs.Count
    if ($n) {
        $statusText.Text = "$($script:Jobs[0].Name) - running in the background$(if ($n -gt 1) { " (+$($n - 1) more)" })"
        if ($statusProg.Width -eq 0) { $statusProg.Width = 108; $progTimer.Start() }
    } else {
        $statusText.Text = 'Ready'
        if ($statusProg.Width) { $statusProg.Width = 0; $progTimer.Stop() }
    }
}

# ---- v5.23: the icon bar - the toolkit's icon, then one button for each page (added last, so it takes the full height)
$RailWidth = 64
$rail = New-Object System.Windows.Forms.Panel
$rail.Dock = 'Left'; $rail.Width = $RailWidth; $rail.BackColor = $C.Bg
$rail.Add_Paint({ param($s, $e) $pen = New-Object System.Drawing.Pen($C.BarLine, 1); $e.Graphics.DrawLine($pen, ($s.Width - 1), 0, ($s.Width - 1), $s.Height); $pen.Dispose() })
$form.Controls.Add($rail)

$logo = New-Object System.Windows.Forms.PictureBox
$logo.Size = New-Object System.Drawing.Size(30, 30); $logo.Location = New-Object System.Drawing.Point(16, 12); $logo.SizeMode = 'Zoom'
# the .ico holds PNG images: take the largest one straight from the file (Icon.ToBitmap can't read PNG entries)
function Get-IcoImage([string]$Path) {
    try {
        $b = [IO.File]::ReadAllBytes($Path); $n = [BitConverter]::ToUInt16($b, 4); $best = -1; $bw = 0
        for ($i = 0; $i -lt $n; $i++) { $o = 6 + 16 * $i; $w = $b[$o]; if ($w -eq 0) { $w = 256 }; if ($w -gt $bw) { $bw = $w; $best = $o } }
        $len = [BitConverter]::ToInt32($b, $best + 8); $off = [BitConverter]::ToInt32($b, $best + 12)
        $ms = New-Object IO.MemoryStream(, $b[$off..($off + $len - 1)]); [System.Drawing.Image]::FromStream($ms)
    } catch { $null }
}
if (Test-Path $iconPath) { $logo.Image = Get-IcoImage $iconPath }
$logo.AccessibleName = $AppName
$rail.Controls.Add($logo)

$pages = [ordered]@{}
$script:PageFlows = @{}
$navButtons = New-Object System.Collections.Generic.List[System.Windows.Forms.Button]
$allButtons = New-Object System.Collections.Generic.List[System.Windows.Forms.Button]
$script:CurrentPage = ''
$script:MorePages = @()

# the page's name under the mouse, right of its button ("Gaming (Ctrl+4)")
$railTips = New-Object System.Windows.Forms.ToolTip
function Get-RailTip($Button) {
    if ($Button.Tag -eq '*more*') { return 'More pages' }
    $i = $navButtons.IndexOf($Button)
    "$($Button.Tag)$(if ($i -ge 0 -and $i -lt 9) { " (Ctrl+$($i + 1))" })"
}
function New-RailButton([string]$Text, $Tag) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $Text; $b.Tag = $Tag; $b.UseMnemonic = $false; $b.AccessibleName = $Text; $b.AccessibleRole = 'PageTab'
    $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = 0; $b.FlatAppearance.MouseOverBackColor = $C.Bg; $b.FlatAppearance.MouseDownBackColor = $C.Bg
    $b.BackColor = $C.Bg; $b.ForeColor = $C.Text; $b.Font = $script:RailFont; $b.TabStop = $false
    $b.Size = New-Object System.Drawing.Size(46, 46); $b.Location = New-Object System.Drawing.Point(8, 54)
    $b.Cursor = [System.Windows.Forms.Cursors]::Hand
    $b.Add_Paint($script:RailPaint)
    $b.Add_MouseEnter({ $this.Invalidate(); $railTips.Show((Get-RailTip $this), $this, 54, [int](($this.Height - 20) / 2)) })
    $b.Add_MouseLeave({ $this.Invalidate(); $railTips.Hide($this) })
    $rail.Controls.Add($b)
    $b
}
# the menu behind More, in the toolkit's colours
Import-HallowType 'HallowMenuColors' @'
using System.Drawing; using System.Windows.Forms;
public class HallowMenuColors : ProfessionalColorTable {
    public static Color Back = Color.FromArgb(22, 25, 29), Hot = Color.FromArgb(31, 35, 41), Edge = Color.FromArgb(41, 46, 53);
    public HallowMenuColors() { UseSystemColors = false; }
    public override Color ToolStripDropDownBackground { get { return Back; } }
    public override Color ImageMarginGradientBegin { get { return Back; } }
    public override Color ImageMarginGradientMiddle { get { return Back; } }
    public override Color ImageMarginGradientEnd { get { return Back; } }
    public override Color MenuBorder { get { return Edge; } }
    public override Color MenuItemBorder { get { return Hot; } }
    public override Color MenuItemSelected { get { return Hot; } }
    public override Color MenuItemSelectedGradientBegin { get { return Hot; } }
    public override Color MenuItemSelectedGradientEnd { get { return Hot; } }
    public override Color SeparatorDark { get { return Edge; } }
    public override Color SeparatorLight { get { return Back; } }
}
'@ @('System.Windows.Forms', 'System.Drawing')
$moreBtn = New-RailButton 'More' '*more*'
$moreBtn.Visible = $false
$moreBtn.Add_Click({
    [HallowMenuColors]::Back = $C.Panel; [HallowMenuColors]::Hot = $C.PanelHi; [HallowMenuColors]::Edge = $C.Grid
    $m = New-Object System.Windows.Forms.ContextMenuStrip
    $r = New-Object System.Windows.Forms.ToolStripProfessionalRenderer((New-Object HallowMenuColors)); $r.RoundedEdges = $false; $m.Renderer = $r
    $m.BackColor = $C.Panel; $m.ShowImageMargin = $false; $m.Font = New-Font 10
    foreach ($p in $script:MorePages) {
        $it = $m.Items.Add($p); $it.Tag = $p; $it.Padding = New-Object System.Windows.Forms.Padding(8, 4, 24, 4)
        $it.ForeColor = $(if ($p -eq $script:CurrentPage) { $C.Accent } else { $C.Text })
        $it.Add_Click({ Show-Page $this.Tag })
    }
    $m.Add_Closed({ $moreBtn.Invalidate() })
    $m.Add_Opened({ Set-RoundClip $this 14 })
    $m.Show($this, (New-Object System.Drawing.Point(54, 0)))
})
# lays the page buttons out top to bottom, the last page (Tools: theme, look, updates) at the bottom. A low window makes them smaller
# and closer; at the smallest window they all still show, and only a screen lower than that puts the rest behind More.
function Update-RailLayout {
    $first = 54; $avail = $rail.ClientSize.Height - $first - 8; $n = $navButtons.Count
    if (-not $n -or $avail -lt 80) { return }
    $each = $avail / $n
    $size = [int][math]::Floor([math]::Max(30, [math]::Min(46, $each - 2))); $gap = [int][math]::Floor([math]::Max(2, [math]::Min(6, $each - $size)))
    $fit = [int][math]::Floor($avail / ($size + $gap)); $script:MorePages = @()
    $y = $first; $x = [int](($RailWidth - 1 - 46) / 2)
    for ($i = 0; $i -lt $n; $i++) {
        $b = $navButtons[$i]
        if ($fit -lt $n -and $i -ge $fit - 1) { $b.Visible = $false; $script:MorePages += $b.Tag; continue }
        $b.SetBounds($x, $(if ($i -eq $n - 1) { $rail.ClientSize.Height - 8 - $size } else { $y }), 46, $size); $b.Visible = $true; $y += $size + $gap
    }
    $moreBtn.SetBounds($x, $y, 46, $size); $moreBtn.Visible = [bool]$script:MorePages.Count; $moreBtn.Invalidate()
}
$rail.Add_Resize({ Update-RailLayout })

function Show-Page([string]$Name) {
    foreach ($k in $pages.Keys) { $pages[$k].Visible = ($k -eq $Name) }
    $script:CurrentPage = $Name
    foreach ($b in $navButtons) { $b.Invalidate() }; $moreBtn.Invalidate()
    if ($Name -eq 'Games' -and -not $script:GamesLoaded) { Update-GameList }
    if ($Name -eq 'Monitor') { [void]$form.BeginInvoke([Action]{ try { Update-Monitor } catch { } }) }
    if ($Name -eq 'Uninstall' -and -not $script:ProgramsLoading) { Update-ProgramList }
    if ($script:PageShowHooks -and $script:PageShowHooks.ContainsKey($Name)) { $h = $script:PageShowHooks[$Name]; $script:PageShowHooks.Remove($Name); & $h }
}

# v5.23: the page's icon in the bar (the page files name their own where they add a page)
$PageIcons = @{
    'Tune-up' = 'wand-magic-sparkles'; 'Monitor' = 'gauge-high'; 'Health' = 'heart-pulse'; 'Gaming' = 'rocket'; 'Games' = 'gamepad'; 'Network' = 'wifi'
    'Server' = 'server'; 'Storage' = 'hard-drive'; 'Uninstall' = 'trash-can'; 'Tweaks' = 'sliders'; 'Dev' = 'code'; 'Drivers' = 'microchip'
    'Mic' = 'microphone'; 'Apps' = 'store'; 'Hallow' = 'layer-group'; 'System' = 'circle-info'; 'Tools' = 'screwdriver-wrench'
}
function Add-Page([string]$Name, [string]$Glyph, [string]$Subtitle) {
    $page = New-Object System.Windows.Forms.Panel
    $page.Dock = 'Fill'; $page.Visible = $false
    $pagesHost.Controls.Add($page)
    $body = New-Object System.Windows.Forms.Panel
    $body.Dock = 'Fill'
    $page.Controls.Add($body)
    $flow = New-Object System.Windows.Forms.FlowLayoutPanel
    $flow.AutoScroll = $true; $flow.WrapContents = $true
    # right padding = the hidden real scroll bar, so cards never sit under the clipped edge
    $flow.Padding = New-Object System.Windows.Forms.Padding(0, 2, [System.Windows.Forms.SystemInformation]::VerticalScrollBarWidth, 0)
    [void](Add-SlimScroll $body $flow)
    $head = New-Object System.Windows.Forms.Panel
    $head.Dock = 'Top'; $head.Height = 66
    $page.Controls.Add($head)
    $t = New-Object System.Windows.Forms.Label
    $t.Text = $Name; $t.Font = New-Font 17 'Regular' 'Segoe UI Semibold'; $t.AutoSize = $true; $t.Location = New-Object System.Drawing.Point(-2, 0)
    $head.Controls.Add($t)
    $s = New-Object System.Windows.Forms.Label
    $s.Text = $Subtitle; $s.ForeColor = $C.Muted; $s.Font = New-Font 9.75; $s.AutoSize = $true; $s.Location = New-Object System.Drawing.Point(0, 36)
    $head.Controls.Add($s)
    $pages[$Name] = $page; $script:PageFlows[$Name] = $flow

    $nb = New-RailButton $Name $Name
    $nb.Add_Click({ Show-Page $this.Tag })
    $navButtons.Add($nb)
    Update-RailLayout
    return $flow
}

function Add-Section($Flow, [string]$Text, [string]$Icon) {
    $l = New-Object System.Windows.Forms.Label
    # v5.19: small UPPERCASE semibold label in the muted colour, no icon ($Icon is kept so callers don't change)
    $l.UseMnemonic = $false; $l.Text = $Text.ToUpper(); $l.ForeColor = $C.Muted; $l.Font = New-Font 8.25 'Regular' 'Segoe UI Semibold'
    $l.AccessibleName = 'hallow-section'; $l.Tag = $Text   # v5.22: Find a tool reads these
    $l.AutoSize = $false; $l.Width = 860; $l.Height = 30; $l.TextAlign = 'BottomLeft'
    $l.Margin = New-Object System.Windows.Forms.Padding(0, $(if ($Flow.Controls.Count) { 14 } else { 0 }), 0, 6)
    if ($Flow.Controls.Count) { $Flow.SetFlowBreak($Flow.Controls[$Flow.Controls.Count - 1], $true) }   # a section starts a new row
    $Flow.Controls.Add($l); $Flow.SetFlowBreak($l, $true)
}

function Add-Note($Flow, [string]$Text) {
    $l = New-Object System.Windows.Forms.Label
    $l.UseMnemonic = $false; $l.Text = $Text; $l.ForeColor = $C.Muted; $l.Font = New-Font 9
    $l.AutoSize = $false; $l.Width = 860; $l.Height = 22
    $l.Margin = New-Object System.Windows.Forms.Padding(2, 0, 0, 6)
    $Flow.Controls.Add($l); $Flow.SetFlowBreak($l, $true)
    $l
}

$tips = New-Object System.Windows.Forms.ToolTip
# Tool buttons are drawn by hand: icon in its own column, title on top, a smaller dimmer description under it.
# The button's Text stays "Title`nDescription" (tooltips, screen readers and code that renames a button keep working).
$script:PrimaryButtons = New-Object 'System.Collections.Generic.HashSet[object]'
$script:PagesWithPrimary = New-Object 'System.Collections.Generic.HashSet[object]'
$script:BtnTitleFont = New-Object System.Drawing.Font('Segoe UI Semibold', [float]9.75, [System.Drawing.FontStyle]::Regular)
$script:BtnDescFont = New-Object System.Drawing.Font('Segoe UI', [float]8.75, [System.Drawing.FontStyle]::Regular)
$script:ToggleStates = @{}   # button -> scriptblock returning $true when the setting is on
$script:ToggleCache = @{}    # button -> last known state (painted as a toggle switch)
# A phone-style toggle switch, 40x22: green track with the knob on the right = on, grey with the knob on the left = off.
# -Pending draws a yellow ring (changed but not applied yet).
function Draw-Switch($g, [int]$X, [int]$Y, [bool]$On, [switch]$Pending, [bool]$Enabled = $true) {
    $W = 40; $H = 22
    $old = $g.SmoothingMode; $g.SmoothingMode = 'AntiAlias'
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddArc($X, $Y, $H, $H, 90, 180); $path.AddArc(($X + $W - $H), $Y, $H, $H, 270, 180); $path.CloseFigure()
    $track = if ($On) { $C.Good } else { $C.SwitchOff }
    if (-not $Enabled) { $track = [System.Drawing.Color]::FromArgb(140, $track) }
    $br = New-Object System.Drawing.SolidBrush($track); $g.FillPath($br, $path); $br.Dispose()
    if ($Pending) { $pen = New-Object System.Drawing.Pen($C.Warn, 2); $g.DrawPath($pen, $path); $pen.Dispose() }
    $path.Dispose()
    $k = $H - 6; $kx = $(if ($On) { $X + $W - $k - 3 } else { $X + 3 })
    $kb = New-Object System.Drawing.SolidBrush($(if ($On) { [System.Drawing.Color]::White } else { [System.Drawing.Color]::FromArgb(211, 214, 219) }))
    $g.FillEllipse($kb, $kx, ($Y + 3), $k, $k); $kb.Dispose()
    $g.SmoothingMode = $old
}
function Update-ToggleStates {
    foreach ($b in @($script:ToggleStates.Keys)) {
        try { $script:ToggleCache[$b] = [bool](& $script:ToggleStates[$b]) } catch { [void]$script:ToggleCache.Remove($b) }
        $b.Invalidate()
    }
}
$script:ToolPaint = {
    param($s, $e)
    $g = $e.Graphics; $w = $s.Width; $h = $s.Height
    $prim = $script:PrimaryButtons.Contains($s)
    $hot = $s.Enabled -and $s.ClientRectangle.Contains($s.PointToClient([System.Windows.Forms.Cursor]::Position))
    $bg = if ($prim) { if ($hot) { $C.AccentFillHover } else { $C.AccentFill } } else { if ($hot) { $C.PanelHi } else { $C.Panel } }
    # v5.19: a calm rounded card - panel colour, no border; hover lifts it to the lighter panel colour (v5.23: rounder)
    $r = $(if ($h -ge 56) { 16 } else { 12 })
    $g.Clear($(if ($s.Parent) { $s.Parent.BackColor } else { $C.Bg }))
    $g.SmoothingMode = 'AntiAlias'
    $rp = New-RoundPath 0 0 ($w - 1) ($h - 1) $r
    $br = New-Object System.Drawing.SolidBrush($bg); $g.FillPath($br, $rp); $br.Dispose()
    if ($script:FlashControl -eq $s) { Draw-Ring $g 1 $w $h $r $C.Accent 2 }   # v5.22: found with Find
    elseif (Test-FocusCue $s) { Draw-Ring $g 2 $w $h $r $(if ($prim) { $C.AccentText } else { $C.Text }) 1.5 }   # v5.23: the keyboard's place
    $rp.Dispose(); $g.SmoothingMode = 'Default'
    $x = 14
    if ($s.Image) {
        $img = $s.Image
        if ($s.Enabled) { $g.DrawImage($img, $x, [int](($h - $img.Height) / 2), $img.Width, $img.Height) }
        else { [System.Windows.Forms.ControlPaint]::DrawImageDisabled($g, $img, $x, [int](($h - $img.Height) / 2), $bg) }
        $x += 20 + 12
    }
    $parts = "$($s.Text)" -split "`n", 2
    $title = $parts[0]; $desc = $(if ($parts.Count -gt 1) { $parts[1] } else { '' })
    # description colour: muted on panels; on the accent button, text colour blended 25% toward the background
    $dc = if ($prim) { [System.Drawing.Color]::FromArgb([int]($C.AccentText.R * 0.75 + $bg.R * 0.25), [int]($C.AccentText.G * 0.75 + $bg.G * 0.25), [int]($C.AccentText.B * 0.75 + $bg.B * 0.25)) } else { $C.Muted }
    $tc = if ($prim) { if ($s.Enabled) { $C.AccentText } else { $dc } } elseif ($s.Enabled) { $C.Text } else { $C.Muted }
    $tw = $w - $x - 10
    # on/off settings: a toggle switch on the right shows the current state
    if ($script:ToggleCache.ContainsKey($s)) {
        Draw-Switch $g ($w - 52) ([int](($h - 22) / 2)) $script:ToggleCache[$s] -Enabled:$s.Enabled
        $tw -= 50
    }
    $flagsT = [System.Windows.Forms.TextFormatFlags]'Left, Top, SingleLine, EndEllipsis, NoPrefix'
    $flagsD = [System.Windows.Forms.TextFormatFlags]'Left, Top, WordBreak, EndEllipsis, NoPrefix'
    $th = [System.Windows.Forms.TextRenderer]::MeasureText($g, $title, $script:BtnTitleFont, (New-Object System.Drawing.Size($tw, 100)), $flagsT).Height
    $dh = if ($desc) { [math]::Min(32, [System.Windows.Forms.TextRenderer]::MeasureText($g, $desc, $script:BtnDescFont, (New-Object System.Drawing.Size($tw, 100)), $flagsD).Height) } else { 0 }
    $y = [int](($h - $th - $dh - $(if ($desc) { 1 } else { 0 })) / 2)
    [System.Windows.Forms.TextRenderer]::DrawText($g, $title, $script:BtnTitleFont, (New-Object System.Drawing.Rectangle($x, $y, $tw, $th)), $tc, $flagsT)
    if ($desc) { [System.Windows.Forms.TextRenderer]::DrawText($g, $desc, $script:BtnDescFont, (New-Object System.Drawing.Rectangle($x, ($y + $th + 1), $tw, $dh)), $dc, $bg, $flagsD) }
}
function Add-Tool($Flow, [string]$Title, [string]$Desc, [scriptblock]$Action, [switch]$Primary, [int]$Width = 278, [string]$Icon, [scriptblock]$State) {
    $b = New-Object System.Windows.Forms.Button
    $b.UseMnemonic = $false; $b.Text = "$Title`n$Desc"
    # v5.19: one accent action per page - the first primary button on a page is filled, later ones are normal cards
    if ($Primary -and $script:PageFlows.Values -contains $Flow) {
        if ($script:PagesWithPrimary.Contains($Flow)) { $Primary = $false } else { [void]$script:PagesWithPrimary.Add($Flow) }
    }
    if (Test-IconFont) {
        if (-not $Icon) { $Icon = Get-ToolIconName $Title }
        $b.Image = Get-Icon $Icon $(if ($Primary) { $C.AccentText } else { $C.Muted }) 20
        $b.ImageAlign = 'MiddleLeft'; $b.TextImageRelation = 'ImageBeforeText'
    }
    if ($Primary) { [void]$script:PrimaryButtons.Add($b) }
    $b.Add_Paint($script:ToolPaint)
    $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = 0
    $b.BackColor = $(if ($Primary) { $C.AccentFill } else { $C.Panel })
    $b.ForeColor = $(if ($Primary) { $C.AccentText } else { $C.Text })
    $b.FlatAppearance.MouseOverBackColor = $(if ($Primary) { $C.AccentFillHover } else { $C.PanelHi })
    $b.Size = New-Object System.Drawing.Size($Width, 64)
    $b.Margin = New-Object System.Windows.Forms.Padding(0, 0, 10, 10)
    $b.TextAlign = 'MiddleLeft'; $b.Padding = New-Object System.Windows.Forms.Padding(12, 0, 6, 0)
    $b.Font = New-Font 9.5
    $b.Cursor = [System.Windows.Forms.Cursors]::Hand
    $b.Tag = $Action
    if ($State) { $script:ToggleStates[$b] = $State; $Desc = "$Desc. Green switch = on right now, grey = off. Click to switch." }
    $tips.SetToolTip($b, $Desc)
    $b.Add_Click({
        $act = $this.Tag
        foreach ($x in $allButtons) { $x.Enabled = $false }
        $form.UseWaitCursor = $true
        try { & $act } catch { Log "ERROR: $($_.Exception.Message) (line $($_.InvocationInfo.ScriptLineNumber))" }
        finally { $form.UseWaitCursor = $false; foreach ($x in $allButtons) { $x.Enabled = $true }; if ($script:ToggleStates.ContainsKey($this)) { Update-ToggleStates } }
    })
    $Flow.Controls.Add($b); $allButtons.Add($b)
    $b
}

# v5.19: choice buttons (Look, light / dark) as quiet pills - no border; the picked one on the lighter panel colour, semibold
function Set-PillState($B, [bool]$On) {
    $B.FlatAppearance.BorderSize = 0; $B.BackColor = $(if ($On) { $C.PanelHi } else { $C.Panel }); $B.FlatAppearance.MouseOverBackColor = $C.PanelHi
    $B.Font = New-Font 9.5 'Regular' $(if ($On) { 'Segoe UI Semibold' } else { 'Segoe UI' })
}
$script:ListHeadFont = New-Object System.Drawing.Font('Segoe UI Semibold', [float]8.25, [System.Drawing.FontStyle]::Regular)
# Dark list with optional checkboxes. Columns: @(@('Title', width), ...)
function New-DarkList($Flow, $Columns, [int]$Width, [int]$Height, [bool]$Checks) {
    $lv = New-Object System.Windows.Forms.ListView
    $lv.View = 'Details'; $lv.FullRowSelect = $true; $lv.CheckBoxes = $Checks; $lv.HideSelection = $false
    $lv.BackColor = $C.Panel; $lv.ForeColor = $C.Text; $lv.BorderStyle = 'None'
    $lv.Font = New-Font 9.5; $lv.Size = New-Object System.Drawing.Size($Width, $Height)
    $lv.Margin = New-Object System.Windows.Forms.Padding(0, 0, 10, 10)
    foreach ($c in $Columns) { [void]$lv.Columns.Add($c[0], $c[1]) }
    $lv.OwnerDraw = $true
    $lv.Add_DrawColumnHeader({
        param($s, $e)
        # v5.19: quiet header - the list's own colour, small uppercase muted labels
        $e.Graphics.FillRectangle((New-Object System.Drawing.SolidBrush $C.Panel), $e.Bounds)
        [System.Windows.Forms.TextRenderer]::DrawText($e.Graphics, $e.Header.Text.ToUpper(), $script:ListHeadFont,
            (New-Object System.Drawing.Rectangle(($e.Bounds.X + 6), $e.Bounds.Y, $e.Bounds.Width, $e.Bounds.Height)), $C.Muted, 'VerticalCenter, Left, NoPrefix, EndEllipsis')
    })
    $lv.Add_DrawItem({ param($s, $e) $e.DrawDefault = $true })
    $lv.Add_DrawSubItem({ param($s, $e) $e.DrawDefault = $true })
    $Flow.Controls.Add($lv)
    $lv
}

# ---- background jobs (long tasks run off the UI thread)
$script:Jobs = New-Object System.Collections.ArrayList
function Start-Background([string]$Name, [scriptblock]$Work, [object[]]$ArgList, [scriptblock]$OnDone) {
    $ps = [powershell]::Create()
    [void]$ps.AddScript($Work.ToString())
    foreach ($a in $ArgList) { [void]$ps.AddArgument($a) }
    [void]$script:Jobs.Add([pscustomobject]@{ Name = $Name; PS = $ps; Handle = $ps.BeginInvoke(); Started = Get-Date; OnDone = $OnDone })
    Log "$Name - running in the background, you can keep using the toolkit..."
    Update-StatusBar
}
$jobTimer = New-Object System.Windows.Forms.Timer
$jobTimer.Interval = 500
$jobTimer.Add_Tick({
    foreach ($j in @($script:Jobs)) {
        if (-not $j.Handle.IsCompleted) { continue }
        $script:Jobs.Remove($j)
        try {
            $out = @($j.PS.EndInvoke($j.Handle))
            if ($j.OnDone) { & $j.OnDone $out } else { foreach ($line in $out) { Log "$line" } }
        } catch { Log "$($j.Name) failed: $($_.Exception.Message)" }
        Log ("{0} - finished in {1:N0}s" -f $j.Name, ((Get-Date) - $j.Started).TotalSeconds)
        $j.PS.Dispose()
    }
    Update-StatusBar
})
$jobTimer.Start()

# ================================================================ PAGE: TUNE-UP
$script:Drives = @(Get-DriveSpace)
$script:AfterShown = New-Object System.Collections.ArrayList   # slow list-filling runs right after the window appears
[void]$script:AfterShown.Add({ Update-ToggleStates })
$f = Add-Page 'Tune-up' ([char]0x2726) 'Clean junk, check health and keep Windows up to date'
Add-Section $f 'One click'
Add-Tool $f 'Quick Clean-up' 'Temp files, caches, DNS, SSD TRIM' { Invoke-QuickClean $script:recycle.Checked } -Primary | Out-Null
Add-Tool $f 'Health report' 'Updates, disks, RAM, crashes' { Invoke-HealthReport } | Out-Null
$script:recycle = New-Object System.Windows.Forms.CheckBox
$script:recycle.Text = 'Quick Clean-up also empties the Recycle Bin (permanent)'
$script:recycle.Checked = $true; $script:recycle.AutoSize = $true; $script:recycle.ForeColor = $C.Muted
$script:recycle.Margin = New-Object System.Windows.Forms.Padding(4, 20, 0, 0)
$f.Controls.Add($script:recycle); $f.SetFlowBreak($script:recycle, $true)
Add-Section $f 'Updates & repair'
Add-Tool $f 'Update all apps' 'Every app at once (new window)' { Invoke-UpdateApps } | Out-Null
Add-Tool $f 'Unblock Windows updates' 'Remove version pin, open Windows Update' { Invoke-UnblockWindowsUpdates } | Out-Null
Add-Tool $f 'Repair Windows files' 'DISM + SFC (new window, 10-30 min)' { Invoke-RepairWindows } | Out-Null
Add-Section $f 'App updates (checked each time the toolkit opens)'
Add-Tool $f 'Check app updates' 'Apps with a newer version' { Start-AppUpdateCheck } -Primary | Out-Null
Add-Tool $f 'Update ticked apps' 'Silent installs, one at a time' { Install-AppUpdates } | Out-Null
Add-Tool $f 'Tick all / none' 'Toggle every app in the list' {
    $all = @($appUpList.Items | Where-Object { -not $_.Checked }).Count -gt 0
    foreach ($i in $appUpList.Items) { $i.Checked = $all }
} | Out-Null
# v5.11: per-app Update and Ignore (like UniGetUI). Ignored updates are hidden until you show them again.
function Get-IgnoredUpdates { @((Get-Settings).IgnoredUpdates | Where-Object { $_ }) }
function Get-SelectedAppUpdate { if ($appUpList.SelectedItems.Count -and $appUpList.SelectedItems[0].Tag) { $appUpList.SelectedItems[0].Tag } else { Log 'Click an app in the list first.'; $null } }
Add-Tool $f 'Update this app' 'Just the one you clicked' { $a = Get-SelectedAppUpdate; if ($a) { Install-AppUpdates @($a) } } -Icon 'download' | Out-Null
Add-Tool $f 'Ignore / un-ignore' 'Hide this update (or bring it back)' {
    $a = Get-SelectedAppUpdate; if (-not $a) { return }
    $ign = @(Get-IgnoredUpdates)
    $s = Get-Settings
    if ($ign -contains $a.Id) { $s | Add-Member IgnoredUpdates @($ign | Where-Object { $_ -ne $a.Id }) -Force; Log "$($a.Name) updates are shown again." }
    else { $s | Add-Member IgnoredUpdates @($ign + $a.Id) -Force; Log "$($a.Name) updates are ignored - Show ignored brings them back." }
    Save-Settings $s; Start-AppUpdateCheck -Quiet
} -Icon 'eye-slash' | Out-Null
$script:ShowIgnored = $false
Add-Tool $f 'Show ignored' 'List ignored updates too' { $script:ShowIgnored = -not $script:ShowIgnored; Start-AppUpdateCheck -Quiet } -State { $script:ShowIgnored } -Icon 'list' | Out-Null
$appUpList = New-DarkList $f @(@('App', 300), @('Id', 250), @('Installed', 150), @('New version', 150)) 860 150 $true
$f.SetFlowBreak($appUpList, $true)
$script:AppQuiet = $false
function Start-AppUpdateCheck([switch]$Quiet) {
    $appUpList.Items.Clear(); $script:AppQuiet = [bool]$Quiet
    Start-Background 'App update check' $WingetListWork @() {
        param($out)
        $first = @($out)[0]
        if ($first -and $first.Error) { if (-not $script:AppQuiet) { Log $first.Error }; return }
        $n = 0; $ign = @(Get-IgnoredUpdates); $names = @()
        foreach ($a in $out) {
            if (-not $a.Id) { continue }
            $ignored = $ign -contains $a.Id
            if ($ignored -and -not $script:ShowIgnored) { continue }
            $li = New-Object System.Windows.Forms.ListViewItem("$($a.Name)$(if ($ignored) { '  (ignored)' })")
            foreach ($v in $a.Id, $a.Version, $a.Available) { [void]$li.SubItems.Add("$v") }
            $li.Tag = $a; $li.Checked = -not $ignored; $li.ForeColor = $(if ($ignored) { $C.Muted } else { $C.Accent })
            [void]$appUpList.Items.Add($li)
            if (-not $ignored) { $n++; $names += $a.Name }
        }
        if ($n) { Log "$n app update(s) available - Tune-up tab > App updates: $($names -join ', ')" }
        elseif (-not $script:AppQuiet) { Log 'All your apps are up to date.' }
    }
}
function Install-AppUpdates($Only) {
    $items = $(if ($Only) { @($Only) } else { @($appUpList.CheckedItems | ForEach-Object { $_.Tag }) })
    if (-not $items) { Log 'Tick at least one app first (or click Check app updates).'; return }
    $list = ($items | ForEach-Object { "  - $($_.Name)  $($_.Version) > $($_.Available)" }) -join "`n"
    if (-not (Confirm-Action "Update these apps?`n`n$list`n`nClose them first if they are open. Some installers show a UAC prompt - click Yes on it.")) { return }
    Start-Background "Updating $($items.Count) app(s)" $WingetUpgradeWork @(, [object[]]$items) {
        param($out)
        foreach ($l in $out) { Log "$l" }
        Start-AppUpdateCheck -Quiet
    }
}
[void]$script:AfterShown.Add({ Start-AppUpdateCheck -Quiet })
[void]$script:AfterShown.Add({ if (-not (Test-Path $IconFontFile)) { Start-Background 'Icon font' $IconFontFetchWork @($IconFontUrl, $IconFontFile, $IconFontSha) { param($o) foreach ($l in $o) { Log "$l" } } } })
Add-Section $f 'Automatic'
Add-Tool $f 'Weekly auto clean-up' 'Sundays 3 AM' { Invoke-ToggleWeeklyClean } -State { [bool](Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) } | Out-Null
Add-Tool $f 'Startup apps' 'Choose what launches with Windows' { Start-Process 'ms-settings:startupapps'; Log 'Opened Startup apps.' } | Out-Null

# ================================================================ PAGE: MONITOR
$f = Add-Page 'Monitor' ([char]0x25C9) 'Live usage - updates every 2 seconds while this page is open'
$tiles = @{}
function Add-Tile($Flow, [string]$Key, [string]$Title) {
    $p = New-Object System.Windows.Forms.Panel
    $p.Size = New-Object System.Drawing.Size(278, 118); $p.BackColor = $C.Panel
    $p.Margin = New-Object System.Windows.Forms.Padding(0, 0, 10, 10)
    $t = New-Object System.Windows.Forms.Label
    $t.Text = $Title.ToUpper(); $t.ForeColor = $C.Muted; $t.Font = New-Font 8.5 'Bold'
    $t.Location = New-Object System.Drawing.Point(14, 12); $t.AutoSize = $true
    $v = New-Object System.Windows.Forms.Label
    $v.Text = '...'; $v.Font = New-Font 22 'Bold'; $v.Location = New-Object System.Drawing.Point(11, 32); $v.AutoSize = $true
    $sub = New-Object System.Windows.Forms.Label
    $sub.Text = ''; $sub.ForeColor = $C.Muted; $sub.Font = New-Font 8.5; $sub.Location = New-Object System.Drawing.Point(14, 74); $sub.AutoSize = $true
    $bar = New-Object System.Windows.Forms.Panel
    $bar.Location = New-Object System.Drawing.Point(14, 98); $bar.Size = New-Object System.Drawing.Size(250, 6); $bar.BackColor = $C.PanelHi
    $fill = New-Object System.Windows.Forms.Panel
    $fill.Location = New-Object System.Drawing.Point(0, 0); $fill.Size = New-Object System.Drawing.Size(0, 6); $fill.BackColor = $C.AccentFill
    $bar.Controls.Add($fill)
    $p.Controls.AddRange(@($t, $v, $sub, $bar)); Set-RoundCard $p; Set-RoundClip $bar 3
    $Flow.Controls.Add($p)
    $tiles[$Key] = @{ Value = $v; Sub = $sub; Fill = $fill }
}
function Set-Tile([string]$Key, [string]$Value, [string]$Sub, [double]$Pct, [double]$WarnAt = 75, [double]$BadAt = 90) {
    $t = $tiles[$Key]; if (-not $t) { return }
    $t.Value.Text = $Value; $t.Sub.Text = $Sub
    $pct = [math]::Max(0.0, [math]::Min(100.0, $Pct))
    $t.Fill.Width = [int](250 * $pct / 100)
    $t.Fill.BackColor = $(if ($pct -ge $BadAt) { $C.Bad } elseif ($pct -ge $WarnAt) { $C.Warn } else { $C.AccentFill })
}
Add-Section $f 'Performance'
Add-Tile $f 'cpu' 'CPU load'
Add-Tile $f 'cputemp' 'CPU temperature'
Add-Tile $f 'ram' 'Memory'
Add-Tile $f 'gpu' 'GPU load'
Add-Tile $f 'gputemp' 'GPU temperature'
Add-Tile $f 'vram' 'GPU memory'
Add-Tile $f 'net' 'Network'
Add-Section $f 'Drives'
foreach ($d in $script:Drives) { Add-Tile $f ("disk" + $d.Drive) ("Drive {0} {1}" -f $d.Drive, $d.Label) }
Add-Section $f 'Top memory users'
$topList = New-Object System.Windows.Forms.Label
$topList.Font = New-Font 9.5 'Regular' 'Consolas'; $topList.ForeColor = $C.Text; $topList.AutoSize = $true
$f.Controls.Add($topList)

# performance counters are slow to create, so they are set up the first time the Monitor tab is opened
$script:cpuCounter = $null; $script:netCat = $null; $script:MonInit = $false
$netCounters = @{}
$nvsmi = $NvSmi
function Initialize-Monitor {
    if ($script:MonInit) { return }; $script:MonInit = $true
    try { $script:cpuCounter = New-Object System.Diagnostics.PerformanceCounter('Processor Information', '% Processor Utility', '_Total'); [void]$script:cpuCounter.NextValue() } catch {
        try { $script:cpuCounter = New-Object System.Diagnostics.PerformanceCounter('Processor', '% Processor Time', '_Total'); [void]$script:cpuCounter.NextValue() } catch { $script:cpuCounter = $null }
    }
    try { $script:netCat = New-Object System.Diagnostics.PerformanceCounterCategory('Network Interface') } catch { }
}
$script:monTick = 0
$script:lhmMissSince = $null

function Update-Monitor {
    Initialize-Monitor
    if ($cpuCounter) {
        $cpu = [math]::Min(100.0, $cpuCounter.NextValue())
        Set-Tile 'cpu' ('{0:N0}%' -f $cpu) "$env:NUMBER_OF_PROCESSORS threads" $cpu
    }
    if (-not $script:lhmMissSince -or ((Get-Date) - $script:lhmMissSince).TotalSeconds -gt 30) {
        $ct = Get-LhmCpuTemp
        if ($null -ne $ct) { $script:lhmMissSince = $null; Set-Tile 'cputemp' ("{0:N0} $([char]0xB0)C" -f $ct) 'Ryzen 7000 runs up to 95 C by design' $ct 85 95 }
        else { $script:lhmMissSince = Get-Date; Set-Tile 'cputemp' 'n/a' 'Tools > Install CPU temp sensor' 0 }
    }
    $os = Get-CimInstance Win32_OperatingSystem -Property TotalVisibleMemorySize, FreePhysicalMemory
    $tot = $os.TotalVisibleMemorySize / 1MB; $used = $tot - $os.FreePhysicalMemory / 1MB
    Set-Tile 'ram' ('{0:N1} GB' -f $used) ('of {0:N0} GB ({1:N0}%)' -f $tot, (100 * $used / $tot)) (100 * $used / $tot)
    if ($nvsmi) {
        $q = & $nvsmi '--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total,power.draw,name' '--format=csv,noheader,nounits' 2>$null | Select-Object -First 1
        if ($q) {
            $v = $q -split ',\s*'
            Set-Tile 'gpu' ("$($v[0])%") ("{0}  {1:N0} W" -f $v[5], [double]$v[4]) ([double]$v[0])
            Set-Tile 'gputemp' ("$($v[1]) $([char]0xB0)C") 'Under 83 C is normal under load' ([double]$v[1]) 75 83
            Set-Tile 'vram' ('{0:N1} GB' -f ([double]$v[2] / 1024)) ('of {0:N0} GB' -f ([double]$v[3] / 1024)) (100 * [double]$v[2] / [double]$v[3])
        }
    } else { Set-Tile 'gpu' 'n/a' 'NVIDIA driver tools not found' 0 }
    if ($netCat) {
        $down = 0; $upl = 0
        foreach ($inst in $netCat.GetInstanceNames()) {
            try {
                if (-not $netCounters.ContainsKey($inst)) {
                    $netCounters[$inst] = @(
                        (New-Object System.Diagnostics.PerformanceCounter('Network Interface', 'Bytes Received/sec', $inst)),
                        (New-Object System.Diagnostics.PerformanceCounter('Network Interface', 'Bytes Sent/sec', $inst)))
                }
                $r = $netCounters[$inst][0].NextValue(); $s = $netCounters[$inst][1].NextValue()
                if ($r -gt $down) { $down = $r }; if ($s -gt $upl) { $upl = $s }
            } catch { }
        }
        Set-Tile 'net' ('{0:N1} Mb/s' -f ($down * 8 / 1MB)) ('down  |  {0:N1} Mb/s up' -f ($upl * 8 / 1MB)) ([math]::Min(100.0, $down * 8 / 1MB / 10))
    }
    if ($script:monTick % 5 -eq 0) {
        foreach ($d in Get-DriveSpace) {
            Set-Tile ("disk" + $d.Drive) ('{0:N0} GB free' -f $d.FreeGB) ('of {0:N0} GB ({1}% free)' -f $d.SizeGB, $d.FreePct) (100 - $d.FreePct) 80 88
        }
        $topList.Text = (Get-Process | Group-Object ProcessName | ForEach-Object {
                [pscustomobject]@{ N = $_.Name; MB = ($_.Group | Measure-Object WorkingSet64 -Sum).Sum / 1MB }
            } | Sort-Object MB -Descending | Select-Object -First 8 | ForEach-Object { '{0,-30} {1,7:N0} MB' -f $_.N, $_.MB }) -join "`r`n"
    }
    $script:monTick++
}
$monTimer = New-Object System.Windows.Forms.Timer
$monTimer.Interval = 2000
$monTimer.Add_Tick({ if ($script:CurrentPage -eq 'Monitor' -and $form.WindowState -ne 'Minimized') { try { Update-Monitor } catch { if (-not $script:MonErrLogged) { $script:MonErrLogged = $true; Log "Monitor error: $($_.Exception.Message) (line $($_.InvocationInfo.ScriptLineNumber))" } } } })
$monTimer.Start()

# ================================================================ PAGE: HEALTH
$f = Add-Page 'Health' ([char]0x2665) 'Find out why the PC crashes and check RAM, drives and drivers'
Add-Section $f 'System check (run it after a BIOS update, EXPO change or new driver)'
Add-Tool $f 'Run system check' 'BIOS, EXPO, ReBAR, Secure Boot, temps, errors' { Start-SystemCheck } -Primary | Out-Null
Add-Tool $f 'Copy results' 'Paste into Discord or a forum' {
    if (-not $chkList.Items.Count) { Log 'Run the system check first.'; return }
    $txt = ($chkList.Items | ForEach-Object { "[{0}] {1}: {2}{3}" -f $_.SubItems[2].Text, $_.Text, $_.SubItems[1].Text, $(if ($_.SubItems[3].Text) { "  - $($_.SubItems[3].Text)" } else { '' }) }) -join "`r`n"
    [System.Windows.Forms.Clipboard]::SetText("Hallow Toolkit system check $(Get-Date -Format 'yyyy-MM-dd HH:mm')`r`n$txt"); Log 'System check copied to the clipboard.'
} | Out-Null
$chkList = New-DarkList $f @(@('Check', 200), @('Result', 270), @('Status', 60), @('What to do', 326)) 860 300 $false
$chkList.ShowItemToolTips = $true; $f.SetFlowBreak($chkList, $true)
function Start-SystemCheck {
    $chkList.Items.Clear()
    Start-Background 'System check' $SystemCheckWork @() {
        param($out)
        $fix = @(); $look = @()
        foreach ($r in $out) {
            if (-not $r.Check) { continue }
            $li = New-Object System.Windows.Forms.ListViewItem("$($r.Check)")
            $mark = switch ($r.Verdict) { 'Good' { 'OK' } 'Warn' { 'CHECK' } 'Bad' { 'FIX' } default { 'info' } }
            foreach ($v in $r.Value, $mark, $r.Advice) { [void]$li.SubItems.Add("$v") }
            $li.ToolTipText = "$($r.Advice)"; $li.Tag = $r
            $li.ForeColor = switch ($r.Verdict) { 'Good' { $C.Good } 'Warn' { $C.Warn } 'Bad' { $C.Bad } default { $C.Muted } }
            [void]$chkList.Items.Add($li)
            if ($r.Verdict -eq 'Bad') { $fix += $r } elseif ($r.Verdict -eq 'Warn') { $look += $r }
        }
        if (-not $fix -and -not $look) { Log 'System check: everything looks good.' }
        else {
            Log ("System check: {0} to fix, {1} to look at." -f $fix.Count, $look.Count)
            foreach ($r in $fix + $look) { Log ("  {0}: {1} - {2}" -f $r.Check, $r.Value, $r.Advice) }
        }
    }
}
# BIOS changed since last time (e.g. you just flashed it)? Run the check so you notice if EXPO got reset.
[void]$script:AfterShown.Add({
    $s = Get-Settings; $now = "$((Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion)".Trim()
    if ($s.LastBios -and $s.LastBios -ne $now) {
        Log "BIOS changed from $($s.LastBios) to $now - running a system check (BIOS updates usually turn EXPO off)."
        Show-Page 'Health'; Start-SystemCheck
    }
    if ($s.LastBios -ne $now) { $s.LastBios = $now; Save-Settings $s }
})
Add-Section $f 'Crashes'
Add-Tool $f 'Crash detective' 'What caused each crash, in plain English' { Invoke-CrashDetective } -Primary | Out-Null
Add-Tool $f 'Reliability history' 'Windows crash timeline' { Start-Process perfmon.exe '/rel'; Log 'Opened Reliability history.' } | Out-Null
Add-Section $f 'Startup speed' 'stopwatch'
Add-Tool $f 'Boot time' 'How long Windows takes to start + what slows it' { Invoke-BootTime } | Out-Null
Add-Tool $f 'Startup apps' 'Turn off apps that slow the start' { Show-Page 'Tweaks' } -Icon 'gear' | Out-Null
Add-Section $f 'Memory (RAM)'
Add-Tool $f 'Memory info' 'Speed, EXPO status, last test result' { Invoke-MemoryInfo } | Out-Null
Add-Tool $f 'Run memory test' 'Windows Memory Diagnostic (on restart)' { Invoke-MemoryTest } | Out-Null
Add-Section $f 'Drives & drivers'
Add-Tool $f 'Drive health' 'Wear, temperature, errors, space trend' { Start-DiskHealthCheck } | Out-Null
Add-Tool $f 'Driver check' 'GPU, chipset, audio, network driver ages' { Start-DriverAgeCheck } | Out-Null
Add-Tool $f 'Get NVIDIA driver' 'Opens the NVIDIA app or website' {
    $app = Get-ChildItem 'C:\Program Files\NVIDIA Corporation\NVIDIA app' -Recurse -Filter 'NVIDIA app.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($app) { Start-Process $app.FullName; Log 'Opened the NVIDIA app - go to Drivers.' }
    else { Start-Process 'https://www.nvidia.com/en-us/geforce/drivers/'; Log 'Opened the NVIDIA driver page.' }
} | Out-Null
Add-Tool $f 'Optional driver updates' 'From Windows Update' { Start-Process 'ms-settings:windowsupdate-optionalupdates'; Log 'Opened optional updates.' } | Out-Null

# ================================================================ PAGE: GAMING
$f = Add-Page 'Gaming' ([char]0x25B6) 'Free up the PC before you play'
Add-Section $f 'Game session (one click before you play, one after)'
$script:SessionNote = Add-Note $f ''
function Update-SessionNote {
    $g = Get-GameSession
    if ($g) {
        $d = [datetime]::MinValue; [void][datetime]::TryParse("$($g.Started)", [ref]$d)
        $script:SessionNote.Text = "ON since {0:HH:mm} - {1} app(s) closed, High performance{2}. Click End game session when you are done." -f $d, @($g.Reopen).Count, $(if ($g.PausedWU) { ', Windows Update paused' } else { '' })
        $script:SessionNote.ForeColor = $C.Accent
    } else {
        $script:SessionNote.Text = 'Off. Start closes your Auto Boost apps (list below), switches to High performance and pauses Windows Update. End puts it all back.'
        $script:SessionNote.ForeColor = $C.Muted
    }
}
Add-Tool $f 'Start game session' 'Close Boost apps, max power, pause updates' { Start-GameSession; Update-SessionNote; Update-AppList } -Primary | Out-Null
Add-Tool $f 'End game session' 'Put everything back the way it was' { Stop-GameSession; Update-SessionNote } | Out-Null
Update-SessionNote
Add-Section $f 'Boost'
Add-Tool $f 'Gaming tweaks' 'Game Mode + GPU scheduling on' { Invoke-GamingTweaks } -Primary | Out-Null
Add-Tool $f 'Power: Balanced' 'Best for Ryzen 7000 (recommended)' { Set-PowerPlan 'SCHEME_BALANCED' } | Out-Null
Add-Tool $f 'Power: High performance' 'Max clocks, more heat & power' { Set-PowerPlan 'SCHEME_MIN' } | Out-Null
Add-Tool $f 'Mouse acceleration' 'Toggle "Enhance pointer precision"' { Set-MouseAccel (-not (Get-MouseAccel)) } | Out-Null
Add-Tool $f 'Clear shader cache' 'Fixes stutter after driver updates' { Clear-ShaderCache } | Out-Null
Add-Tool $f 'Shader cache size' 'Bigger NVIDIA cache = less stutter' { Show-ShaderCacheTip } | Out-Null
Add-Tool $f 'PBO + Curve Optimizer' 'Step-by-step BIOS guide for Ryzen' { Show-PboGuide } | Out-Null
Add-Section $f 'Games on the graphics card (stops Windows using the weak CPU graphics)'
Add-Tool $f 'Find my games' 'Lists each game and its GPU setting' {
    $gpuList.Items.Clear()
    $all = @(Get-GameExes)
    foreach ($g in $all) {
        $li = New-Object System.Windows.Forms.ListViewItem($g.Game)
        [void]$li.SubItems.Add($g.Exe); [void]$li.SubItems.Add($(if ($g.Pinned) { 'Graphics card' } else { 'Let Windows decide' }))
        $li.Tag = $g; $li.ToolTipText = $g.Path; $li.Checked = -not $g.Pinned
        $li.ForeColor = $(if ($g.Pinned) { $C.Good } else { $C.Text })
        [void]$gpuList.Items.Add($li)
    }
    $todo = @($all | Where-Object { -not $_.Pinned }).Count
    Log ("Found {0} game program(s); {1} not pinned to the graphics card yet{2}." -f $all.Count, $todo, $(if ($todo) { ' - they are ticked, click Pin ticked games' } else { '' }))
} -Primary | Out-Null
Add-Tool $f 'Pin ticked games' 'Always use the graphics card' {
    $paths = @($gpuList.CheckedItems | ForEach-Object { $_.Tag.Path })
    if (-not $paths) { Log 'Click Find my games, then tick the ones to pin.'; return }
    Set-GameGpu $paths
    foreach ($i in $gpuList.CheckedItems) { $i.SubItems[2].Text = 'Graphics card'; $i.ForeColor = $C.Good; $i.Checked = $false }
} | Out-Null
$gpuList = New-DarkList $f @(@('Game', 300), @('Program', 330), @('Runs on', 220)) 860 170 $true
$gpuList.ShowItemToolTips = $true; $f.SetFlowBreak($gpuList, $true)
Add-Section $f 'Close background apps (tick, then Close selected)'
$appList = New-Object System.Windows.Forms.CheckedListBox
$appList.Size = New-Object System.Drawing.Size(566, 214); $appList.CheckOnClick = $true
$appList.BackColor = $C.Panel; $appList.ForeColor = $C.Text; $appList.BorderStyle = 'None'
$appList.Font = New-Font 10 'Regular' 'Consolas'
$appList.Margin = New-Object System.Windows.Forms.Padding(0, 0, 10, 10)
$f.Controls.Add($appList)
function Update-AppList {
    $appList.Items.Clear()
    $boost = (Get-Settings).BoostApps
    foreach ($a in Get-ClosableApps) {
        [void]$appList.Items.Add(('{0,-28} {1,7:N0} MB' -f $a.Name, $a.MB), ($boost -contains $a.Name))
    }
}
function Get-TickedApps { @($appList.CheckedItems | ForEach-Object { ($_ -split '\s+')[0] }) }
$side = New-Object System.Windows.Forms.FlowLayoutPanel
$side.FlowDirection = 'TopDown'; $side.Size = New-Object System.Drawing.Size(290, 222); $side.WrapContents = $false
$f.Controls.Add($side)
Add-Tool $side 'Refresh list' 'Show apps running now' { Update-AppList; Log "Found $($appList.Items.Count) apps you can close." } | Out-Null
Add-Tool $side 'Close selected apps' 'Frees RAM and CPU for your game' {
    $names = Get-TickedApps
    if (-not $names) { Log 'Tick the apps to close first.'; return }
    if (Confirm-Action ("Close these apps?`n`n" + ($names -join "`n") + "`n`nUnsaved work in them will be lost.")) { Close-Apps $names | Out-Null; Update-AppList }
} | Out-Null
Add-Tool $side 'Save as Auto Boost list' 'Tray app closes these when a game starts' {
    $s = Get-Settings; $s.BoostApps = @(Get-TickedApps); Save-Settings $s
    Log ("Auto Game Boost list saved: {0}" -f $(if ($s.BoostApps) { $s.BoostApps -join ', ' } else { '(empty)' }))
} | Out-Null
Add-Section $f 'Auto Game Boost + panic key (tray app)'
Add-Note $f 'The tray app (orange H by the clock) closes your Auto Boost apps when a game starts and reopens them after. Ctrl+Alt+End force-closes a frozen game.' | Out-Null
Add-Tool $f 'Start tray app' 'Auto Game Boost + panic key' { Start-TrayApp } -Primary | Out-Null
Add-Tool $f 'Tray app with Windows' 'Starts by itself when you sign in' { Set-TrayAtStartup (-not (Test-TrayAtStartup)) } -State { Test-TrayAtStartup } | Out-Null
Add-Tool $f 'Game Mode settings' 'Windows gaming options' { Start-Process 'ms-settings:gaming-gamemode' } | Out-Null

# ================================================================ PAGE: GAMES
$f = Add-Page 'Games' ([char]0x265C) 'Every installed game, its size and when you last played it'
$gamesList = New-DarkList $f @(@('Game', 330), @('Store', 70), @('Size', 90), @('Last played', 110), @('Location', 260)) 880 330 $false
$gamesList.Sorting = 'None'
$gamesNote = Add-Note $f ''
function Get-SelectedGame { if ($gamesList.SelectedItems.Count) { $gamesList.SelectedItems[0].Tag } else { Log 'Click a game in the list first.'; $null } }
function Update-GameList {
    $script:GamesLoaded = $true
    $gamesList.Items.Clear()
    $games = @(Get-SteamGames)
    $xboxFolders = @()
    foreach ($root in Get-GameRoots | Where-Object { $_ -notmatch 'steamapps' }) {
        foreach ($d in Get-ChildItem $root -Directory -ErrorAction SilentlyContinue) {
            $games += [pscustomobject]@{ Name = $d.Name; Store = $(if ($root -match 'Xbox') { 'Xbox' } elseif ($root -match 'Epic') { 'Epic' } else { 'Other' })
                Id = $null; Bytes = -1; LastPlayed = $null; Path = $d.FullName }
            $xboxFolders += $d.FullName
        }
    }
    $script:AllGames = $games
    Show-Games
    $gamesNote.Text = "{0} games. Steam sizes shown; Xbox/other folders are being measured..." -f $games.Count
    if ($xboxFolders) {
        Start-Background 'Measuring Xbox/other game folders' $XboxSizeWork (, $xboxFolders) {
            param($out)
            foreach ($r in $out) { foreach ($g in $script:AllGames) { if ($g.Path -eq $r.Path) { $g.Bytes = $r.Bytes } } }
            Show-Games
        }
    }
}
function Show-Games {
    $gamesList.BeginUpdate(); $gamesList.Items.Clear()
    # hide tiny add-on folders (e.g. Call of Duty 'DLC / Game Stub' packs) once measured
    $shown = @($script:AllGames | Where-Object { $_.Bytes -lt 0 -or $_.Bytes -ge 200MB -or $_.Store -eq 'Steam' })
    foreach ($g in $shown | Sort-Object Bytes -Descending) {
        $it = New-Object System.Windows.Forms.ListViewItem($g.Name)
        [void]$it.SubItems.Add($g.Store)
        [void]$it.SubItems.Add($(if ($g.Bytes -ge 0) { Format-Size $g.Bytes } else { '...' }))
        [void]$it.SubItems.Add($(if ($g.LastPlayed) { '{0:yyyy-MM-dd}' -f $g.LastPlayed } else { '-' }))
        [void]$it.SubItems.Add($g.Path)
        $it.Tag = $g
        [void]$gamesList.Items.Add($it)
    }
    $gamesList.EndUpdate()
    $sum = ($script:AllGames | Where-Object Bytes -gt 0 | Measure-Object Bytes -Sum).Sum
    $hidden = $script:AllGames.Count - $shown.Count
    $gamesNote.Text = "{0} games using {1} in total.{2}" -f $shown.Count, (Format-Size $sum), $(if ($hidden) { " ($hidden small add-on folders hidden)" } else { '' })
}
Add-Tool $f 'Play' 'Launch the selected game' {
    $g = Get-SelectedGame; if (-not $g) { return }
    if ($g.Store -eq 'Steam') { Start-Process "steam://rungameid/$($g.Id)"; Log "Launching $($g.Name)..." }
    elseif ($g.Store -eq 'Xbox') { Start-Process 'xbox:'; Log 'Opened the Xbox app - start the game from there.' }
    else { Start-Process explorer.exe $g.Path }
} -Primary -Width 210 | Out-Null
Add-Tool $f 'Uninstall' 'Through Steam / Windows' {
    $g = Get-SelectedGame; if (-not $g) { return }
    if ($g.Store -eq 'Steam') { Start-Process "steam://uninstall/$($g.Id)"; Log "Steam will ask to confirm uninstalling $($g.Name)." }
    else { Start-Process 'ms-settings:appsfeatures'; Log "Find '$($g.Name)' in the list and click Uninstall (or use the Xbox app)." }
} -Width 210 | Out-Null
Add-Tool $f 'Open folder' 'Show game files' { $g = Get-SelectedGame; if ($g) { Start-Process explorer.exe $g.Path } } -Width 210 | Out-Null
Add-Tool $f 'Refresh' 'Rescan installed games' { Update-GameList } -Width 210 | Out-Null
Add-Note $f 'Moving Steam games to another drive? See "Move Steam games" further down this page.' | Out-Null

# ================================================================ PAGE: NETWORK
$f = Add-Page 'Network' ([char]0x2301) 'Speed, ping, DNS and connection fixes'
Add-Section $f 'Test'
Add-Tool $f 'Speed test' 'Download + upload' { Start-Background 'Speed test' $SpeedTestWork @() } -Primary | Out-Null
Add-Tool $f 'Ping test' 'Latency, jitter, packet loss' {
    $gw = $null; $a = Get-MainAdapter
    if ($a) { $gw = ((Get-NetIPConfiguration -InterfaceIndex $a.ifIndex).IPv4DefaultGateway | Select-Object -First 1).NextHop }
    $targets = @()
    if ($gw) { $targets += [pscustomobject]@{ Name = "Router ($gw)"; Host = $gw } }
    $targets += [pscustomobject]@{ Name = 'Cloudflare (1.1.1.1)'; Host = '1.1.1.1' }
    $targets += [pscustomobject]@{ Name = 'Google (8.8.8.8)'; Host = '8.8.8.8' }
    Start-Background 'Ping test' $PingWork (, $targets)
} | Out-Null
Add-Tool $f 'Apps using internet' 'Which apps are connected now' { Invoke-WhoIsOnline } | Out-Null
Add-Tool $f 'My network info' 'Adapter, speed, IP, DNS, VPNs' { Invoke-NetworkInfo } | Out-Null
Add-Section $f 'Fix'
Add-Tool $f 'Flush DNS' 'Fixes sites that will not load' { Clear-DnsClientCache; Log 'DNS cache flushed.' } | Out-Null
Add-Tool $f 'Use Cloudflare DNS' 'Fast, private DNS (1.1.1.1)' { Set-GamingDns $true } | Out-Null
Add-Tool $f 'Reset DNS to automatic' 'Undo Cloudflare DNS' { Set-GamingDns $false } | Out-Null
Add-Tool $f 'Reset network' 'Winsock + TCP/IP reset (restart needed)' { Invoke-NetworkReset } | Out-Null

# ================================================================ PAGE: SERVER
$f = Add-Page 'Server' ([char]0x25A3) 'Media apps, your own servers and drive space - is everything up?'
Add-Section $f 'Status' 'server'
Add-Tool $f 'Check now' 'Apps, servers and drives' { Start-ServerCheck } -Primary -Width 210 | Out-Null
Add-Tool $f 'Open web page' 'Selected app or server' {
    $r = Get-SelectedServer; if (-not $r) { return }
    if ($r.Web) { Start-Process $r.Web; Log "Opened $($r.Web)" } elseif ($r.Kind -eq 'Drive') { Start-Process explorer.exe $r.Path } else { Log "$($r.Name) has no web page." }
} -Width 210 -Icon 'arrow-up-right-from-square' | Out-Null
Add-Tool $f 'Start / restart' 'Selected app on this PC' {
    $r = Get-SelectedServer; if (-not $r) { return }
    if ($r.Kind -eq 'Drive') { Log 'Pick an app, not a drive.'; return }
    if (Confirm-Action "Start or restart $($r.Name)?") { Start-ServerApp $r; Start-ServerCheck }
} -Width 210 -Icon 'rotate' | Out-Null
Add-Tool $f 'Add a server' 'Website or IP to watch' {
    Add-Type -AssemblyName Microsoft.VisualBasic
    $url = [Microsoft.VisualBasic.Interaction]::InputBox("Address to check, for example:`n  https://myserver.example.com`n  http://192.168.1.50:8096/health", 'Add a server', '')
    if (-not $url.Trim()) { return }
    $guess = ($url -replace '^https?://', '' -split '[/:]')[0]
    $name = [Microsoft.VisualBasic.Interaction]::InputBox('Name to show for it:', 'Add a server', $guess)
    if (-not $name.Trim()) { $name = $guess }
    Add-ServerCheck $name.Trim() $url.Trim(); Start-ServerCheck
} -Width 210 -Icon 'plus' | Out-Null
$srvList = New-DarkList $f @(@('Name', 210), @('Status', 120), @('Details', 520)) 860 330 $false
$srvList.ShowItemToolTips = $true; $f.SetFlowBreak($srvList, $true)
function Get-SelectedServer { if ($srvList.SelectedItems.Count) { $srvList.SelectedItems[0].Tag } else { Log 'Click a row in the list first.'; $null } }
function Start-ServerCheck {
    $script:SrvChecking = $true
    Start-Background 'Server check' $ServerCheckWork @($ServerCatalog, (Get-ServerChecks), (Get-ServerHidden)) {
        param($out)
        $script:SrvChecking = $false
        $srvList.Items.Clear(); $bad = @()
        foreach ($r in $out | Where-Object { $_.Name }) {
            $li = New-Object System.Windows.Forms.ListViewItem("$($r.Name)")
            [void]$li.SubItems.Add("$($r.Status)"); [void]$li.SubItems.Add("$($r.Detail)")
            $li.Tag = $r; $li.ToolTipText = "$($r.Detail)"
            $li.ForeColor = switch ($r.Verdict) { 'Good' { $C.Good } 'Warn' { $C.Warn } 'Bad' { $C.Bad } default { $C.Muted } }
            [void]$srvList.Items.Add($li)
            if ($r.Verdict -ne 'Good') { $bad += $r }
        }
        if ($bad) { Log ("Server check: {0} need a look - {1}" -f $bad.Count, (($bad | ForEach-Object { "$($_.Name) ($($_.Status))" }) -join ', ')) }
        else { Log 'Server check: everything is up.' }
    }
}
Add-Section $f 'Manage' 'sliders'
Add-Tool $f 'Remove / hide' 'Selected row' {
    $r = Get-SelectedServer; if ($r) { Remove-ServerRow $r; Start-ServerCheck }
} -Width 210 -Icon 'eye-slash' | Out-Null
Add-Tool $f 'Show hidden apps' 'Bring hidden apps back' { Show-HiddenServerApps; Log 'Hidden apps will show again.'; Start-ServerCheck } -Width 210 -Icon 'list' | Out-Null
Add-Tool $f 'Tray alerts' 'Pop-up when something goes down' {
    $s = Get-Settings; $s.ServerAlerts = -not $s.ServerAlerts; Save-Settings $s
    Log ("Server alerts from the tray app are now {0}. The tray checks every 5 minutes." -f $(if ($s.ServerAlerts) { 'on' } else { 'off' }))
} -Width 210 -Icon 'triangle-exclamation' -State { [bool](Get-Settings).ServerAlerts } | Out-Null
Add-Note $f 'Apps are found automatically (Radarr, Sonarr, Prowlarr, Jellyfin, Emby, Plex, qBittorrent, Tailscale...). Servers you add stay on this PC only.' | Out-Null
if (-not $script:PageShowHooks) { $script:PageShowHooks = @{} }
$script:PageShowHooks['Server'] = { Start-ServerCheck }

# ================================================================ PAGE: STORAGE
$f = Add-Page 'Storage' ([char]0x25A4) 'Find and remove what is eating your disk space'
Add-Section $f 'Where to look'
$where = New-Object System.Windows.Forms.ComboBox
$where.DropDownStyle = 'DropDownList'; $where.Width = 566; $where.Font = New-Font 10.5
$where.BackColor = $C.Panel; $where.ForeColor = $C.Text; $where.FlatStyle = 'Flat'
$where.Margin = New-Object System.Windows.Forms.Padding(0, 0, 10, 10)
foreach ($d in $script:Drives) { [void]$where.Items.Add("$($d.Drive)\") }
[void]$where.Items.Add($env:USERPROFILE)
$dl = Join-Path $env:USERPROFILE 'Downloads'; [void]$where.Items.Add($dl)
$where.SelectedIndex = $where.Items.Count - 2
$f.Controls.Add($where); $f.SetFlowBreak($where, $true)

$script:ResultRecycle = $true
function Show-Results([string]$Title, $Items, [bool]$Recycle, [bool]$TickAll) {
    $resultList.Items.Clear()
    $script:ResultRecycle = $Recycle
    $total = 0
    foreach ($r in @($Items) | Where-Object { $_ } | Sort-Object Bytes -Descending) {
        $it = New-Object System.Windows.Forms.ListViewItem((Format-Size $r.Bytes))
        [void]$it.SubItems.Add($r.Path); [void]$it.SubItems.Add([string]$r.Info)
        $it.Tag = $r.Path; $it.Checked = $TickAll
        [void]$resultList.Items.Add($it); $total += $r.Bytes
    }
    $resultNote.Text = "{0}: {1} item(s), {2} total. {3}" -f $Title, $resultList.Items.Count, (Format-Size $total),
        $(if ($Recycle) { 'Removing sends them to the Recycle Bin.' } else { 'Removing deletes them permanently (they can be rebuilt).' })
    Log $resultNote.Text
}

Add-Tool $f 'Biggest folders' 'Top folders by size' {
    Start-Background "Folder scan of $($where.SelectedItem)" $SizeScanWork @($where.SelectedItem, 'folders') { param($o) Show-Results 'Biggest folders' ($o | Sort-Object Bytes -Descending | Select-Object -First 25) $true $false }
} -Primary | Out-Null
Add-Tool $f 'Huge files (1 GB+)' 'Old installers, videos, ISOs' {
    Start-Background "Big-file scan of $($where.SelectedItem)" $SizeScanWork @($where.SelectedItem, 'files') { param($o) Show-Results 'Huge files' $o $true $false }
} | Out-Null
Add-Tool $f 'Downloads cleaner' 'Installers, archives, old files' {
    Start-Background 'Downloads scan' $DownloadsScanWork @($dl) { param($o) Show-Results 'Downloads clutter' $o $true $false }
} | Out-Null
Add-Tool $f 'Project cleaner' 'node_modules, Unity Library, builds' {
    Start-Background "Project scan of $($where.SelectedItem)" $ProjectScanWork @($where.SelectedItem) { param($o) Show-Results 'Rebuildable project junk' $o $false $false }
} | Out-Null
Add-Tool $f 'Duplicate files' 'Same file saved twice' {
    Start-Background "Duplicate scan of $($where.SelectedItem)" $DuplicateScanWork @($where.SelectedItem) { param($o) Show-Results 'Duplicate copies (oldest copy is kept)' $o $true $false }
} | Out-Null
Add-Tool $f 'Open in Explorer' 'Browse the selected place' { Start-Process explorer.exe $where.SelectedItem } | Out-Null

Add-Section $f 'Results (tick what to remove)'
$resultList = New-DarkList $f @(@('Size', 90), @('Path', 520), @('Details', 260)) 880 260 $true
$resultList.Add_DoubleClick({ if ($resultList.SelectedItems.Count) { $p = $resultList.SelectedItems[0].Tag; Start-Process explorer.exe "/select,`"$p`"" } })
$resultNote = Add-Note $f 'Run a scan above. Double-click a result to show it in Explorer.'
Add-Tool $f 'Remove ticked' 'Recycle / delete the ticked items' {
    $paths = @($resultList.CheckedItems | ForEach-Object { $_.Tag })
    if (-not $paths) { Log 'Tick some results first.'; return }
    $how = if ($script:ResultRecycle) { 'move to the Recycle Bin' } else { 'PERMANENTLY delete' }
    if (Confirm-Action ("{0} {1} item(s)?`n`n{2}" -f $how, $paths.Count, (($paths | Select-Object -First 12) -join "`n"))) {
        Remove-Paths $paths $script:ResultRecycle
        foreach ($i in @($resultList.CheckedItems)) { if (-not (Test-Path -LiteralPath $i.Tag)) { $resultList.Items.Remove($i) } }
    }
} -Primary -Width 210 | Out-Null
Add-Tool $f 'Tick all' 'Select every result' { foreach ($i in $resultList.Items) { $i.Checked = $true } } -Width 210 | Out-Null
Add-Tool $f 'Untick all' 'Clear selection' { foreach ($i in $resultList.Items) { $i.Checked = $false } } -Width 210 | Out-Null
Add-Section $f 'More'
Add-Tool $f 'Empty Recycle Bin' 'Permanently delete what is in it' {
    if (Confirm-Action 'Permanently delete everything in the Recycle Bin?') { Clear-RecycleBin -Force -ErrorAction SilentlyContinue; Log 'Recycle Bin emptied.' }
} | Out-Null
Add-Tool $f 'Windows Disk Cleanup' 'Old updates, thumbnails, etc.' { Start-Process cleanmgr.exe; Log 'Opened Disk Cleanup - tick "Clean up system files" for more.' } | Out-Null
Add-Tool $f 'Uninstall apps' 'Installed apps list' { Start-Process 'ms-settings:appsfeatures' } | Out-Null

# ================================================================ PAGE: UNINSTALL
$f = Add-Page 'Uninstall' ([char]0x2716) 'Remove programs and games completely - uninstall, then sweep up the leftovers'
Add-Section $f '1. Pick a program or game'
$searchBox = New-Object System.Windows.Forms.TextBox
$searchBox.Width = 566; $searchBox.Font = New-Font 11; $searchBox.BackColor = $C.Panel; $searchBox.ForeColor = $C.Text; $searchBox.BorderStyle = 'FixedSingle'
$searchBox.Margin = New-Object System.Windows.Forms.Padding(0, 0, 10, 8)
$f.Controls.Add($searchBox)
$searchHint = New-Object System.Windows.Forms.Label
$searchHint.Text = 'type to search'; $searchHint.ForeColor = $C.Muted; $searchHint.AutoSize = $true
$searchHint.Margin = New-Object System.Windows.Forms.Padding(0, 6, 0, 0)
$f.Controls.Add($searchHint); $f.SetFlowBreak($searchHint, $true)
$progList = New-DarkList $f @(@('Program', 380), @('Publisher', 220), @('Size', 85), @('Installed', 95), @('Type', 75)) 880 220 $false
$progNote = Add-Note $f 'Loading installed programs...'
$script:Programs = @()

function Show-Programs {
    $q = $searchBox.Text.Trim()
    $progList.BeginUpdate(); $progList.Items.Clear()
    foreach ($p in $script:Programs) {
        if ($q -and $p.Name -notlike "*$q*" -and $p.Publisher -notlike "*$q*") { continue }
        $it = New-Object System.Windows.Forms.ListViewItem($p.Name)
        [void]$it.SubItems.Add($p.Publisher)
        [void]$it.SubItems.Add($(if ($p.Bytes -gt 0) { Format-Size $p.Bytes } else { '-' }))
        [void]$it.SubItems.Add($(if ($p.Installed) { '{0:yyyy-MM-dd}' -f $p.Installed } else { '-' }))
        [void]$it.SubItems.Add($p.Type)
        $it.Tag = $p
        [void]$progList.Items.Add($it)
    }
    $progList.EndUpdate()
    $progNote.Text = "{0} of {1} programs shown. Click one, then Uninstall (or just Scan leftovers for something already removed)." -f $progList.Items.Count, $script:Programs.Count
}
function Update-ProgramList {
    $script:ProgramsLoading = $true
    Start-Background 'Reading installed programs' $ProgramListWork @() {
        param($o)
        $script:Programs = @($o | Where-Object { $_ } | Sort-Object Name)
        Show-Programs
    }
}
$searchBox.Add_TextChanged({ Show-Programs })
function Get-PickedProgram {
    if ($progList.SelectedItems.Count) { return $progList.SelectedItems[0].Tag }
    if ($script:UninstallTarget) { return $script:UninstallTarget }
    Log 'Click a program in the list first.'; $null
}

Add-Section $f '2. Uninstall, then scan for leftovers'
$levelPanel = New-Object System.Windows.Forms.FlowLayoutPanel
$levelPanel.Size = New-Object System.Drawing.Size(880, 34); $levelPanel.Margin = New-Object System.Windows.Forms.Padding(0, 0, 0, 6)
$levels = @(
    @('Safe', 'Safe'),
    @('Moderate', 'Moderate (recommended)'),
    @('Advanced', 'Advanced (review carefully)'))
$script:LevelRadios = @{}
foreach ($lv in $levels) {
    $rb = New-Object System.Windows.Forms.RadioButton
    $rb.Text = $lv[1]; $rb.Tag = $lv[0]; $rb.AutoSize = $true; $rb.ForeColor = $C.Text; $rb.UseMnemonic = $false
    $rb.Margin = New-Object System.Windows.Forms.Padding(0, 6, 18, 0)
    if ($lv[0] -eq 'Moderate') { $rb.Checked = $true }
    $levelPanel.Controls.Add($rb); $script:LevelRadios[$lv[0]] = $rb
}
$f.Controls.Add($levelPanel); $f.SetFlowBreak($levelPanel, $true)
Add-Note $f 'Safe: install + same-name folders.   Moderate: + registry, shortcuts, temp.   Advanced: + similar names, services, tasks.' | Out-Null
$script:UninstallFlow = $f
function Get-ScanLevel { foreach ($k in 'Safe', 'Moderate', 'Advanced') { if ($script:LevelRadios[$k].Checked) { return $k } }; 'Moderate' }

function Show-Leftovers([string]$Title, $Items) {
    $leftList.BeginUpdate(); $leftList.Items.Clear()
    $total = 0; $ticked = 0
    foreach ($r in @($Items) | Where-Object { $_ -and $_.Path } | Sort-Object Level, @{ e = { $_.Bytes }; Descending = $true }) {
        $it = New-Object System.Windows.Forms.ListViewItem($r.Type)
        [void]$it.SubItems.Add($r.Path)
        [void]$it.SubItems.Add($(if ($r.Type -in 'Folder', 'File') { Format-Size $r.Bytes } else { '' }))
        [void]$it.SubItems.Add(("{0}: {1}" -f @('', 'Safe', 'Moderate', 'Advanced')[$r.Level], $r.Why))
        $it.Tag = $r; $it.Checked = [bool]$r.Tick
        if ($r.Level -ge 3) { $it.ForeColor = $C.Warn }
        [void]$leftList.Items.Add($it); $total += $r.Bytes; if ($r.Tick) { $ticked++ }
    }
    $leftList.EndUpdate()
    $leftNote.Text = "{0}: {1} leftover(s), {2}. {3} pre-ticked. Yellow = Advanced finds - check before removing." -f $Title, $leftList.Items.Count, (Format-Size $total), $ticked
    Log $leftNote.Text
    if ($leftList.Items.Count -eq 0) { Log 'Nothing left behind - clean uninstall.' }
    $script:UninstallFlow.ScrollControlIntoView($leftNote)
}

Add-Tool $f 'Uninstall' 'Runs the official uninstaller' {
    $p = Get-PickedProgram; if (-not $p) { return }
    if (-not (Confirm-Action "Uninstall $($p.Name)?`n`nIts own uninstaller will open. Afterwards, click 'Scan leftovers'.")) { return }
    $script:UninstallTarget = $p
    Invoke-ProgramUninstall $p
} -Primary -Width 210 | Out-Null
Add-Tool $f 'Scan leftovers' 'Find what the uninstaller left' {
    $p = Get-PickedProgram; if (-not $p) { return }
    $script:UninstallTarget = $p
    $others = @($script:Programs | Where-Object { -not [object]::ReferenceEquals($_, $p) -and -not ($_.Name -eq $p.Name -and $_.Version -eq $p.Version) })
    $still = ($p.Key -and (Test-Path $p.Key) -and $p.InstallLocation -and (Test-Path -LiteralPath $p.InstallLocation)) -or ($p.Type -eq 'Store' -and (Get-AppxPackage | Where-Object PackageFullName -eq $p.Package))
    if ($still) { Log "Note: $($p.Name) still looks installed - uninstall it first, or the results include its live files." }
    $lv = Get-ScanLevel
    Start-Background "$lv leftover scan for $($p.Name)" $LeftoverScanWork @($p, $lv, $others) { param($o) Show-Leftovers "Leftovers of $($script:UninstallTarget.Name) ($(Get-ScanLevel))" $o }
} -Width 210 | Out-Null
Add-Tool $f 'Leftover finder' 'Old folders from removed apps' {
    if (-not $script:Programs) { Log 'Wait for the program list to load first.'; return }
    $running = @(Get-Process | ForEach-Object { try { $_.Path } catch { } } | Where-Object { $_ } | Select-Object -Unique)
    Start-Background 'Leftover finder' $OrphanScanWork (@(, $script:Programs) + @(, $running)) { param($o) Show-Leftovers 'Folders from apps that are no longer installed' $o }
} -Width 210 | Out-Null
Add-Tool $f 'Refresh list' 'Re-read installed programs' { $searchBox.Text = ''; Update-ProgramList } -Width 210 | Out-Null

Add-Section $f '3. Tick what to remove'
$leftList = New-DarkList $f @(@('Type', 70), @('Item', 470), @('Size', 80), @('Why', 235)) 880 230 $true
$leftList.Add_DoubleClick({
    if (-not $leftList.SelectedItems.Count) { return }
    $r = $leftList.SelectedItems[0].Tag
    if ($r.Type -in 'Folder', 'File') { Start-Process explorer.exe "/select,`"$($r.Path)`"" } else { Log "$($r.Type): $($r.Path)" }
})
$leftNote = Add-Note $f 'Files and folders go to the Recycle Bin. Registry keys, services and tasks are backed up first.'
Add-Tool $f 'Remove ticked' 'Recycle files, back up + remove the rest' {
    $items = @($leftList.CheckedItems | ForEach-Object { $_.Tag })
    if (-not $items) { Log 'Tick some leftovers first.'; return }
    $summary = ($items | Group-Object Type | ForEach-Object { "$($_.Count) $($_.Name)(s)" }) -join ', '
    $adv = @($items | Where-Object Level -ge 3).Count
    $msg = "Remove $summary?`n`nFiles/folders go to the Recycle Bin. Registry, services and tasks are backed up to the toolkit's backups folder."
    if ($adv) { $msg += "`n`n$adv of them are Advanced (similar-name) finds - make sure they belong to the removed program." }
    if (-not (Confirm-Action $msg)) { return }
    Remove-LeftoverItems $items
    foreach ($it in @($leftList.CheckedItems)) { if (-not (Test-LeftoverExists $it.Tag)) { $leftList.Items.Remove($it) } }
} -Primary -Width 210 | Out-Null
Add-Tool $f 'Tick all' 'Select every leftover' { foreach ($i in $leftList.Items) { $i.Checked = $true } } -Width 210 | Out-Null
Add-Tool $f 'Untick all' 'Clear selection' { foreach ($i in $leftList.Items) { $i.Checked = $false } } -Width 210 | Out-Null
Add-Tool $f 'Open backups' 'Restore a registry backup' {
    $b = Join-Path $HallowRoot 'backups'; New-Item -ItemType Directory -Force $b | Out-Null; Start-Process explorer.exe $b
} -Width 210 | Out-Null

. (Join-Path $PSScriptRoot 'HallowExtraPages.ps1')
. (Join-Path $PSScriptRoot 'HallowDriverPage.ps1')
. (Join-Path $PSScriptRoot 'HallowMicPage.ps1')
. (Join-Path $PSScriptRoot 'HallowAppsPage.ps1')
. (Join-Path $PSScriptRoot 'HallowFamilyPage.ps1')
. (Join-Path $PSScriptRoot 'HallowSysInfoPage.ps1')   # v5.12: System page, Tweaks presets, browser clean-up
. (Join-Path $PSScriptRoot 'HallowGameExtrasPage.ps1')

# ================================================================ PAGE: TOOLS
$f = Add-Page 'Tools' ([char]0x2692) 'Handy Windows tools in one place'
Add-Section $f 'Info'
Add-Tool $f 'Copy my PC specs' 'For Discord, forums, support' { Copy-Specs } -Primary | Out-Null
Add-Tool $f 'Open log folder' 'Every action is logged' { Start-Process explorer.exe $LogDir } | Out-Null
Add-Tool $f 'Install CPU temp sensor' 'LibreHardwareMonitor (free)' { Install-Lhm } | Out-Null

Add-Section $f 'Theme (saved - the window reopens to apply it; Look applies straight away)' 'star'
function Set-Theme([string]$Key, [string]$Value) {
    if ($script:Jobs.Count) { Log "Wait for '$($script:Jobs[0].Name)' to finish, then pick the theme again."; return }
    $s = Get-Settings; $s | Add-Member -NotePropertyName $Key -NotePropertyValue $Value -Force; Save-Settings $s
    Log "Theme: $Value - reopening the window..."
    Start-Process powershell.exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$(Join-Path $HallowRoot 'HallowToolkit.ps1')`"", '-StartPage', 'Tools')
    $form.Close()
}
function Add-Swatch($Flow, [string]$Text, $Back, $Fore, $Border, [bool]$On, [scriptblock]$Click, [bool]$Break) {
    $b = New-Object System.Windows.Forms.Button
    $b.UseMnemonic = $false; $b.Text = $(if ($On) { "$Text  (on)" } else { $Text })
    $b.FlatStyle = 'Flat'; $b.BackColor = $Back; $b.ForeColor = $Fore
    $b.FlatAppearance.BorderColor = $Border; $b.FlatAppearance.BorderSize = $(if ($On) { 3 } else { 1 })
    $b.FlatAppearance.MouseOverBackColor = $Back
    $b.Size = New-Object System.Drawing.Size(132, 40); $b.Margin = New-Object System.Windows.Forms.Padding(0, 0, 10, 10)
    $b.Font = New-Font 9.5 $(if ($On) { 'Bold' } else { 'Regular' }); $b.Cursor = [System.Windows.Forms.Cursors]::Hand
    $b.Tag = $Click; $b.Add_Click({ & $this.Tag })
    $b.AccessibleDescription = 'hallow-fixed'   # a colour sample: keeps its colours when light / dark changes
    $Flow.Controls.Add($b); if ($Break) { $Flow.SetFlowBreak($b, $true) }
    $b
}
$curAccent = $(if ($ThemeAccents.Contains("$($ts.Theme)") -or "$($ts.Theme)" -eq 'Shared') { "$($ts.Theme)" } else { 'Orange' })
$curBase = $(if ($ThemeBases.Contains("$($ts.ThemeBase)")) { "$($ts.ThemeBase)" } else { 'Hallow' })
$keys = @($ThemeAccents.Keys)
foreach ($k in $keys) {
    Add-Swatch $f $k $ThemeAccents[$k].Accent (RGB 20 12 4) (RGB 22 24 28) ($k -eq $curAccent) ([scriptblock]::Create("Set-Theme 'Theme' '$k'")) $false | Out-Null
}
$shHex = Get-HallowAccentHex
$shCol = $(if ($shHex) { ConvertFrom-HexColor $shHex } else { $ThemeAccents['Orange'].Accent })
Add-Swatch $f 'Hallow accent' $shCol $(if ((0.299 * $shCol.R + 0.587 * $shCol.G + 0.114 * $shCol.B) -lt 140) { RGB 255 255 255 } else { RGB 20 12 4 }) (RGB 22 24 28) ('Shared' -eq $curAccent) { if (-not (Get-HallowAccentHex)) { Log 'Pick a Hallow accent on the Hallow tab first.'; return }; Set-Theme 'Theme' 'Shared' } $true | Out-Null
$keys = @($ThemeBases.Keys)
foreach ($k in $keys) {
    $label = @{ 'Hallow' = 'Hallow dark'; 'Graphite' = 'Graphite'; 'Navy' = 'Navy'; 'OLED' = 'OLED black' }[$k]
    Add-Swatch $f $label $ThemeBases[$k].Bg (RGB 236 238 241) $(if ($k -eq $curBase) { $ta.Accent } else { $ThemeBases[$k].PanelHi }) ($k -eq $curBase) ([scriptblock]::Create("Set-Theme 'ThemeBase' '$k'")) ($k -eq $keys[-1]) | Out-Null
}
(Add-Note $f 'Top row: accent colour for buttons, icons and highlights (Hallow accent = the colour shared by all Hallow apps, picked on the Hallow tab). Second row: background in dark mode. Your pick is kept across updates and goes along with Share your setup.').Height = 36
# v5.16: Look - follow the Hallow light / dark switch (Hallow tab), or always light / always dark for the toolkit
$script:LookButtons = @()
$lookLbl = Add-Note $f ''
function Update-LookPicker {
    $cur = "$((Get-Settings).Look)"; if ($cur -notin 'Light', 'Dark') { $cur = 'Hallow' }
    foreach ($b in $script:LookButtons) { $on = ("$($b.AccessibleName)" -eq $cur); $b.Text = $(if ($on) { "$($b.AccessibleDefaultActionDescription)  (on)" } else { $b.AccessibleDefaultActionDescription }); Set-PillState $b $on }
    $lookLbl.Text = "Look: " + $(if ($cur -eq 'Hallow') { "follows Hallow ($($HallowModes[(Get-HallowMode)]) - set on the Hallow tab), now $(if ($script:LookLight) { 'light' } else { 'dark' })." } else { "always $($cur.ToLower()) for the toolkit." })
}
function Set-ToolkitLook([string]$Value) {
    $s = Get-Settings; $s | Add-Member -NotePropertyName 'Look' -NotePropertyValue $Value -Force; Save-Settings $s
    [void](Update-ToolkitLook); Update-LookPicker
    Log "Look: $(@{ Hallow = 'Follow Hallow'; Light = 'Light'; Dark = 'Dark' }[$Value])."
}
foreach ($lk in @(@('Hallow', 'Follow Hallow'), @('Light', 'Light'), @('Dark', 'Dark'))) {
    $b = New-Object System.Windows.Forms.Button
    $b.UseMnemonic = $false; $b.FlatStyle = 'Flat'; $b.BackColor = $C.Panel; $b.ForeColor = $C.Text; $b.FlatAppearance.MouseOverBackColor = $C.PanelHi
    $b.Size = New-Object System.Drawing.Size(150, 40); $b.Margin = New-Object System.Windows.Forms.Padding(0, 0, 10, 10); $b.Font = New-Font 9.5
    $b.Cursor = [System.Windows.Forms.Cursors]::Hand; $b.AccessibleName = $lk[0]; $b.AccessibleDefaultActionDescription = $lk[1]
    $b.Add_Click({ Set-ToolkitLook "$($this.AccessibleName)" })
    $f.Controls.Add($b); $script:LookButtons += $b
}
$f.SetFlowBreak($f.Controls[$f.Controls.Count - 1], $true)
Update-LookPicker

Add-Section $f 'Toolkit updates'
Add-Tool $f 'Check for toolkit updates' 'Get the newest Hallow Toolkit' { Start-SelfUpdateCheck } -Primary | Out-Null
Add-Tool $f 'Auto update check' 'Checks when the toolkit opens' { Switch-AutoUpdate } -State { [bool](Get-Settings).AutoUpdate } | Out-Null
Add-Section $f 'About'
$aboutNote = Add-Note $f ("Hallow Toolkit v$AppVersion - what powers it:`n" +
    "- App installs and updates (Apps tab, Update all apps, missing game runtimes): winget, the App Installer built into Windows`n" +
    "- Speed test and lag under load: Cloudflare's speed test servers (speed.cloudflare.com)`n" +
    "- Phone dashboard: your Tailscale network  -  virus scan, definitions and the security check: Microsoft Defender (Windows Security)`n" +
    "- CPU temperature: LibreHardwareMonitor (optional, free)  -  icons: Font Awesome Free (CC BY 4.0)")
$aboutNote.Height = 92   # v5.20.1: the one place that names the parts under the toolkit (everyday text uses Hallow's own names)
Add-Section $f 'Share your setup (tweaks + Boost list + toolkit and Hallow Mixer settings)'
Add-Tool $f 'Export my setup' 'Save a file to send to a friend' {
    $d = New-Object System.Windows.Forms.SaveFileDialog
    $d.Filter = 'Hallow setup (*.hallow.json)|*.hallow.json'; $d.FileName = "$env:USERNAME-setup.hallow.json"
    $d.InitialDirectory = [Environment]::GetFolderPath('Desktop')
    if ($d.ShowDialog() -eq 'OK') { Export-HallowSetup $d.FileName }
} | Out-Null
Add-Tool $f 'Import a setup' 'Copy a friend''s tweaks and settings' {
    $d = New-Object System.Windows.Forms.OpenFileDialog
    $d.Filter = 'Hallow setup (*.hallow.json)|*.hallow.json|All files|*.*'; $d.InitialDirectory = [Environment]::GetFolderPath('Desktop')
    if ($d.ShowDialog() -ne 'OK') { return }
    $plan = Read-HallowSetup $d.FileName
    $on = ($plan.TurnOn | ForEach-Object { "  + $($_.Name)" }) -join "`n"
    $off = ($plan.TurnOff | ForEach-Object { "  - $($_.Name)" }) -join "`n"
    $msg = "Setup from $($plan.Source.From) ($($plan.Source.Created)).`n`nBoost list: $(@($plan.Source.Settings.BoostApps) -join ', ')`n`n"
    $msg += $(if ($on) { "Turns ON:`n$on`n`n" } else { "No new tweaks to turn on.`n`n" })
    if ($off) { $msg += "They have these OFF (you have them on):`n$off`n`n" }
    $mx = $plan.Source.Mixer
    if ($mx) {
        $eqs = @(); if ($mx.HeadsetEq) { $eqs += 'headset EQ' }; if ($mx.MicEq) { $eqs += 'mic EQ' }
        $msg += "Hallow Mixer: presets ($(@($mx.Presets | ForEach-Object { $_.Name }) -join ', ')), $(@($mx.AppChannel.PSObject.Properties).Count) app choices, ducking and mic mode$(if ($eqs) { ', ' + ($eqs -join ' and ') + ' (put on your own headset and mic)' }).`n`n"
    }
    $msg += 'Apply it?'
    if (-not (Confirm-Action $msg)) { return }
    $alsoOff = $false
    if ($off) { $alsoOff = [System.Windows.Forms.MessageBox]::Show("Also turn OFF the $(@($plan.TurnOff).Count) tweak(s) they don't use?`n(No keeps yours as they are.)", $AppName, 'YesNo', 'Question') -eq 'Yes' }
    Import-HallowSetup $plan $alsoOff
    Update-TweakBoxes
    Log 'Setup imported. Restart Explorer (button below) if taskbar changes do not show yet.'
} | Out-Null
Add-Section $f 'Quick fixes'
Add-Tool $f 'Fix audio' 'No sound / crackling - restart audio' { Repair-Audio } | Out-Null
Add-Tool $f 'Fix Bluetooth' 'Device will not connect' { Repair-Bluetooth } | Out-Null
Add-Tool $f 'Fix Start search' 'Search box blank or stuck' { Repair-Search } | Out-Null
Add-Tool $f 'Reset Microsoft Store' 'Store downloads stuck or failing' { Repair-Store } | Out-Null
Add-Tool $f 'Rebuild icons & thumbnails' 'Blank or wrong icons' {
    if (Confirm-Action 'Rebuild the icon and thumbnail cache? Explorer (taskbar + folders) restarts for a moment.') { Repair-IconCache }
} | Out-Null
Add-Tool $f 'Sync clock' 'Game login / certificate errors' { Sync-Clock } | Out-Null
Add-Tool $f 'Reset Windows Update' 'Updates stuck or failing' {
    if (Confirm-Action "Reset Windows Update?`n`nStops the update services, moves the download cache aside and starts them again. Any half-downloaded updates download again.") { Reset-WindowsUpdate }
} | Out-Null
Add-Section $f 'Fixes'
Add-Tool $f 'Restart Explorer' 'Stuck taskbar or Start menu' { Restart-Explorer } | Out-Null
Add-Tool $f 'Create restore point' 'Safety net before big changes' { New-RestorePoint } | Out-Null
Add-Tool $f 'Restart into BIOS' 'For BIOS updates (EZ Flash)' { Restart-ToBios } | Out-Null
Add-Section $f 'Windows tools'
$launchers = @(
    @('Task Manager', 'What is running right now', 'taskmgr.exe', ''),
    @('Resource Monitor', 'Live per-app network & disk', 'resmon.exe', ''),
    @('Device Manager', 'Drivers and hardware', 'devmgmt.msc', ''),
    @('Event Viewer', 'Crash and error logs', 'eventvwr.msc', ''),
    @('Services', 'Background services', 'services.msc', ''),
    @('Disk Management', 'Partitions and drives', 'diskmgmt.msc', ''),
    @('System Properties', 'Restore, performance, PC name', 'sysdm.cpl', ''),
    @('Windows Update', 'Check for updates', 'ms-settings:windowsupdate', ''),
    @('Startup apps', 'What launches with Windows', 'ms-settings:startupapps', '')
)
foreach ($l in $launchers) {
    $code = "Start-Process -FilePath '$($l[2])'"
    if ($l[3]) { $code += " -ArgumentList '$($l[3])'" }
    $code += "; Log 'Opened $($l[0]).'"
    Add-Tool $f $l[0] $l[1] ([scriptblock]::Create($code)) | Out-Null
}

. (Join-Path $PSScriptRoot 'HallowMorePage.ps1')   # adds sections to pages built above (incl. Tools)
. (Join-Path $PSScriptRoot 'HallowPreGamePage.ps1')   # v5.9: pre-game check (Gaming), scheduled clean-up (Tune-up)
. (Join-Path $PSScriptRoot 'HallowGameRulesPage.ps1')   # v5.10: per-game rules (Gaming)
. (Join-Path $PSScriptRoot 'HallowBalancePage.ps1')   # v5.13: background restraint, IdleSaver (Gaming)
. (Join-Path $PSScriptRoot 'HallowChecksPage.ps1')   # v5.15: driver check + drive health rows (Health)
. (Join-Path $PSScriptRoot 'HallowTerminalPage.ps1')   # v5.18: Hallow Terminal - the Hallow look for Windows Terminal (Hallow)
. (Join-Path $PSScriptRoot 'HallowGamerToolsPage.ps1')   # v5.14: input + screen tests (Tools), ping graph + route, DNS undo (Network), refresh rate, shader caches, gaming settings (Gaming), verify files (Games)
. (Join-Path $PSScriptRoot 'HallowSearchPage.ps1')   # v5.22: Find a tool (Ctrl+F) and tab shortcuts - after every page is built
Set-RoundLook $form   # v5.23: round corners on every list, field and small button of the finished pages

# ---- v5.16: light / dark applied live. Every control's colours are swapped palette value for palette value
# (fills map to fills, text to text), icons are redrawn in the new colour, owner-drawn parts read $C when they paint.
function Update-ToolkitLook([switch]$Force) {
    $light = ((Resolve-HallowLook "$((Get-Settings).Look)" (Get-HallowMode)) -eq 'light')
    if ($env:HALLOW_LOOK -in 'light', 'dark') { $light = ($env:HALLOW_LOOK -eq 'light') }
    if ($light -eq $script:LookLight -and -not $Force) { return $false }
    $new = Get-ToolkitPalette $light
    $backMap = @{}; $foreMap = @{}
    foreach ($k in 'Bg', 'Nav', 'Panel', 'PanelHi', 'AccentFill', 'AccentFillHover', 'Grid', 'LineHot', 'Good', 'Warn', 'Bad', 'Purple', 'Text', 'Muted', 'Accent', 'AccentText') { $a = $C[$k].ToArgb(); if (-not $backMap.ContainsKey($a)) { $backMap[$a] = $new[$k] } }
    foreach ($k in 'Text', 'Muted', 'Accent', 'Purple', 'AccentText', 'Good', 'Warn', 'Bad', 'Grid', 'Bg', 'Nav', 'Panel', 'PanelHi', 'AccentFill') { $a = $C[$k].ToArgb(); if (-not $foreMap.ContainsKey($a)) { $foreMap[$a] = $new[$k] } }
    $mapB = { param($c) $a = $c.ToArgb(); if ($backMap.ContainsKey($a)) { $backMap[$a] } elseif ($foreMap.ContainsKey($a)) { $foreMap[$a] } else { $c } }
    $mapF = { param($c) $a = $c.ToArgb(); if ($foreMap.ContainsKey($a)) { $foreMap[$a] } elseif ($backMap.ContainsKey($a)) { $backMap[$a] } else { $c } }
    $mapI = { param($img) if ($img -and $script:IconMeta.ContainsKey($img)) { $m = $script:IconMeta[$img]; $nc = & $mapF ([System.Drawing.Color]::FromArgb($m[1])); Get-Icon $m[0] $nc $m[2] $m[3] } else { $img } }
    $walk = {
        param($ctl)
        if ("$($ctl.AccessibleDescription)" -ne 'hallow-fixed') {
            if (-not $ctl.BackColor.IsSystemColor -and $ctl.BackColor.A -eq 255) { $ctl.BackColor = & $mapB $ctl.BackColor }
            if (-not $ctl.ForeColor.IsSystemColor) { $ctl.ForeColor = & $mapF $ctl.ForeColor }
            if ($ctl -is [System.Windows.Forms.ButtonBase]) {
                $flat = $ctl.FlatAppearance
                if (-not $flat.BorderColor.IsEmpty) { $flat.BorderColor = & $mapF $flat.BorderColor }
                if (-not $flat.MouseOverBackColor.IsEmpty) { $flat.MouseOverBackColor = & $mapB $flat.MouseOverBackColor }
                if (-not $flat.MouseDownBackColor.IsEmpty) { $flat.MouseDownBackColor = & $mapB $flat.MouseDownBackColor }
            }
            if ($ctl -is [System.Windows.Forms.ButtonBase] -or $ctl -is [System.Windows.Forms.PictureBox] -or $ctl -is [System.Windows.Forms.Label]) { if ($ctl.Image) { $ctl.Image = & $mapI $ctl.Image } }
            if ($script:PrimaryButtons -and $script:PrimaryButtons.Contains($ctl)) {
                # v5.17: text and icon on a filled accent button are always the fill's own text colour (in light it is the
                # same colour as normal text, so the swap above could turn them white on a light accent)
                $ctl.ForeColor = $new.AccentText
                if ($ctl.Image -and $script:IconMeta.ContainsKey($ctl.Image)) { $m = $script:IconMeta[$ctl.Image]; $ctl.Image = Get-Icon $m[0] $new.AccentText $m[2] $m[3] }
            }
            if ($ctl -is [System.Windows.Forms.ListView]) {
                foreach ($it in $ctl.Items) {
                    if (-not $it.ForeColor.IsSystemColor) { $it.ForeColor = & $mapF $it.ForeColor }; if (-not $it.BackColor.IsSystemColor) { $it.BackColor = & $mapB $it.BackColor }
                    if (-not $it.UseItemStyleForSubItems) {   # v5.17: cells with their own colour (amber "65%", red "MUTED" ...); cell 0 is the item itself
                        for ($si = 1; $si -lt $it.SubItems.Count; $si++) { $sub = $it.SubItems[$si]; if (-not $sub.ForeColor.IsSystemColor) { $sub.ForeColor = & $mapF $sub.ForeColor }; if (-not $sub.BackColor.IsSystemColor) { $sub.BackColor = & $mapB $sub.BackColor } }
                    }
                }
            }
            if ($ctl -is [System.Windows.Forms.UpDownBase]) { $ctl.Invalidate($true) }   # v5.17: the box, its text part and its arrows
        }
        foreach ($c in $ctl.Controls) { & $walk $c }
    }
    $form.SuspendLayout()
    try {
        & $walk $form
        foreach ($k in @($new.Keys)) { $C[$k] = $new[$k] }
        $script:LookLight = $light
        Set-DarkChrome $form -Live
    } finally { $form.ResumeLayout() }
    if ($script:CurrentPage) { Show-Page $script:CurrentPage }
    $form.Refresh()
    $true
}
# follow theme.json, the toolkit's own Look and (for "Same as Windows") Windows itself - checked every 3 s
$lookTimer = New-Object System.Windows.Forms.Timer
$lookTimer.Interval = 3000
$lookTimer.Add_Tick({ try { if (Update-ToolkitLook) { if (Get-Command Update-LookPicker -ErrorAction SilentlyContinue) { Update-LookPicker }; if (Get-Command Update-ModePicker -ErrorAction SilentlyContinue) { Update-ModePicker } } } catch { } })

# ---- go
$form.Add_Shown({
    $lookTimer.Start()
    Set-DarkChrome $form
    if (-not $pages.Contains($StartPage)) { $StartPage = 'Tune-up' }
    Show-Page $StartPage
    Log "$AppName v$AppVersion ready. Start with Quick Clean-up, or explore the pages in the bar on the left."
    [void]$script:AfterShown.Insert(0, { Update-AppList })
    [void]$script:AfterShown.Add({ Show-CrashNotice })
    $t = New-Object System.Windows.Forms.Timer; $t.Interval = 30
    $t.Add_Tick({
        $this.Stop()
        foreach ($a in $script:AfterShown) { try { & $a } catch { Log "Startup task failed: $($_.Exception.Message)" }; [System.Windows.Forms.Application]::DoEvents() }
    })
    $t.Start()
})
$form.Add_FormClosing({ $monTimer.Stop(); $jobTimer.Stop(); $lookTimer.Stop(); $progTimer.Stop() })
# v5.19: a shorter activity log in a short window, so the page keeps most of the room
$form.Add_Resize({ $h = $(if ($form.ClientSize.Height -lt 720) { 140 } else { 184 }); if ($logWrap.Height -ne $h) { $logWrap.Height = $h } })
# Developer snapshots: HALLOW_SNAP=<folder> renders pages off-screen to PNGs and exits (no startup tasks run).
if ($env:HALLOW_SNAP) {
    $script:AfterShown.Clear()
    $form.ShowInTaskbar = $false; $form.StartPosition = 'Manual'; $form.Location = New-Object System.Drawing.Point(-32000, -32000)
    if ($env:HALLOW_SNAP_SIZE -match '^(\d+)x(\d+)$') { $form.Size = New-Object System.Drawing.Size([int]$Matches[1], [int]$Matches[2]) }   # v5.19: e.g. 1040x680 (the smallest window)
    $form.Show(); Set-DarkChrome $form; [System.Windows.Forms.Application]::DoEvents()
    New-Item -ItemType Directory -Force $env:HALLOW_SNAP | Out-Null
    $snapRounds = @('')
    if ($env:HALLOW_SNAP_RELOOK) { $snapRounds += '-relook' }   # then switch light <-> dark live and render again
    foreach ($round in $snapRounds) {
    if ($round) { $env:HALLOW_LOOK = $(if ($script:LookLight) { 'dark' } else { 'light' }); [void](Update-ToolkitLook); 1..5 | ForEach-Object { [System.Windows.Forms.Application]::DoEvents() } }
    foreach ($p in @(($env:HALLOW_SNAP_PAGES -split ',') | Where-Object { $_ })) {
        Show-Page $p; 1..5 | ForEach-Object { [System.Windows.Forms.Application]::DoEvents() }
        if ($env:HALLOW_SNAP_FIND) {   # v5.22: Find a tool open with these words (HALLOW_SNAP_FIND_GO: then go to the first result)
            Show-FindPanel $env:HALLOW_SNAP_FIND; 1..5 | ForEach-Object { [System.Windows.Forms.Application]::DoEvents() }
            if ($env:HALLOW_SNAP_FIND_GO -and $script:FindResults.Count) { Invoke-FindResult $script:FindResults[0]; 1..5 | ForEach-Object { [System.Windows.Forms.Application]::DoEvents() } }
        }
        if ($env:HALLOW_SNAP_SCROLL) {   # scroll to the first control whose text has this in it (to check lower sections)
            $hit = @($script:PageFlows[$p].Controls | Where-Object { "$($_.Text)" -like "*$($env:HALLOW_SNAP_SCROLL)*" })[0]
            if ($hit) { $script:PageFlows[$p].ScrollControlIntoView($hit); 1..5 | ForEach-Object { [System.Windows.Forms.Application]::DoEvents() } }
        }
        if (-not ('HallowPw' -as [type])) { Add-Type -Namespace '' -Name HallowPw -MemberDefinition '[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool PrintWindow(System.IntPtr h, System.IntPtr dc, uint f);' }
        $bmp = New-Object System.Drawing.Bitmap($form.Width, $form.Height); $gg = [System.Drawing.Graphics]::FromImage($bmp); $dc = $gg.GetHdc()
        [void][HallowPw]::PrintWindow($form.Handle, $dc, 2); $gg.ReleaseHdc($dc); $gg.Dispose()
        $bmp.Save((Join-Path $env:HALLOW_SNAP "$($p -replace '[^\w-]', '')$round$env:HALLOW_SNAP_TAG.png")); $bmp.Dispose()
        if ($env:HALLOW_SNAP_DUMP) {   # v5.17: page|type|parent type|back|fore|x,y,w,h in the snapshot (tests check live light / dark with it)
            $ox = [int](($form.Width - $form.ClientSize.Width) / 2); $oy = $form.Height - $form.ClientSize.Height - $ox
            $hex = { param($c) '#{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B }
            $dump = New-Object System.Collections.Generic.List[string]
            $dw = {
                param($ctl)
                $pt = $form.PointToClient($ctl.PointToScreen([System.Drawing.Point]::Empty))
                $dump.Add(('{0}{1}|{2}|{3}|{4}|{5}|{6},{7},{8},{9}' -f $p, $round, $ctl.GetType().Name, $ctl.Parent.GetType().Name, (& $hex $ctl.BackColor), (& $hex $ctl.ForeColor), ($pt.X + $ox), ($pt.Y + $oy), $ctl.Width, $ctl.Height))
                if ($ctl -is [System.Windows.Forms.ListView]) {
                    foreach ($it in $ctl.Items) { for ($si = 0; $si -lt $it.SubItems.Count; $si++) { $dump.Add(('{0}{1}|ListCell|{2}|{3}|{4}|{5}' -f $p, $round, $si, (& $hex $it.SubItems[$si].BackColor), (& $hex $it.SubItems[$si].ForeColor), ($it.SubItems[$si].Text -replace '\|', '/'))) } }
                }
                foreach ($c in $ctl.Controls) { & $dw $c }
            }
            & $dw $script:PageFlows[$p]
            [IO.File]::AppendAllLines($env:HALLOW_SNAP_DUMP, $dump)
        }
    }
    }
    $form.Close(); return
}
try { [void]$form.ShowDialog() } catch { Write-HallowCrash $_ | Out-Null; throw }
