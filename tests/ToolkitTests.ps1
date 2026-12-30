<#
  Hallow Toolkit - tests (5.23). Plain PowerShell, no modules. Run it on a COPY of the toolkit folder, never your own
  install (loading the toolkit writes its logs\ and bin\ folders next to the scripts):
      powershell -NoProfile -ExecutionPolicy Bypass -File <copy>\tests\ToolkitTests.ps1
  Everything runs against made-up data in a temp folder: APPDATA / LOCALAPPDATA point there, theme.json is a temp file
  (HALLOW_THEME_FILE), Run-key reads go to a folder (no registry), pipe names get a random suffix, nothing is started,
  downloaded or applied, and no tweak, service, power plan or registry value is ever changed. Exit code = failures.
#>
param([string]$Root = (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)), [string]$Only = '')
$ErrorActionPreference = 'Continue'
$script:Pass = 0; $script:Fail = 0; $script:Failed = @()
function T([string]$Name, [scriptblock]$Test) {
    if ($Only -and $Name -notlike "*$Only*") { return }
    $ok = $false; $err = ''
    try { $ok = [bool](& $Test) } catch { $err = " ($($_.Exception.Message))" }
    if ($ok) { $script:Pass++ } else { $script:Fail++; $script:Failed += $Name; Write-Host "FAIL $Name$err" -ForegroundColor Red }
}

# ---- a scratch world: fake AppData folders, a temp theme.json
$Temp = Join-Path ([IO.Path]::GetTempPath()) ("hallow-toolkit-tests-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
$FakeLocal = Join-Path $Temp 'Local'; $FakeRoam = Join-Path $Temp 'Roaming'; $FakeRun = Join-Path $Temp 'RunKey'
New-Item -ItemType Directory -Force $FakeLocal, $FakeRoam, $FakeRun | Out-Null
$env:LOCALAPPDATA = $FakeLocal; $env:APPDATA = $FakeRoam
$env:HALLOW_THEME_FILE = Join-Path $Temp 'Hallow\theme.json'
$env:HALLOW_NO_ELEVATE = '1'
. (Join-Path $Root 'HallowCore.ps1')
$script:LogBox = $null
function Log([string]$Message) { }   # quiet
$Suffix = '.test' + [guid]::NewGuid().ToString('N').Substring(0, 6)
function New-FakeApp([string]$App, [string]$Local = $FakeLocal) {
    $d = Join-Path $Local "Programs\Hallow $App"; New-Item -ItemType Directory -Force $d | Out-Null
    $exe = Join-Path $d "Hallow$App.exe"; [IO.File]::WriteAllText($exe, 'not a real program'); $exe
}
function Write-Json([string]$Path, $Obj) { New-Item -ItemType Directory -Force (Split-Path $Path) | Out-Null; [IO.File]::WriteAllText($Path, ($Obj | ConvertTo-Json -Depth 6)) }
function LinkOpt([hashtable]$More) { $o = @{ Local = $FakeLocal; Roaming = $FakeRoam; RunKey = $FakeRun; PipeSuffix = $Suffix; Running = @() }; if ($More) { foreach ($k in $More.Keys) { $o[$k] = $More[$k] } }; $o }

# ================================================================ theme.json light / dark (other apps read it)
T 'mode: no theme.json = dark' { (Get-HallowMode) -eq 'dark' }
T 'mode: set light writes mode' { Set-HallowMode 'light'; (Get-HallowMode) -eq 'light' -and ((Get-Content $HallowThemeFile -Raw | ConvertFrom-Json).mode -eq 'light') }
T 'mode: accent kept when mode changes' { Set-HallowAccent '#22c55e'; Set-HallowMode 'system'; $j = Get-Content $HallowThemeFile -Raw | ConvertFrom-Json; $j.accent -eq '#22C55E' -and $j.mode -eq 'system' }
T 'mode: fields of other apps kept' {
    $j = Get-Content $HallowThemeFile -Raw | ConvertFrom-Json; $j | Add-Member otherApp 'keep me' -Force; [IO.File]::WriteAllText($HallowThemeFile, ($j | ConvertTo-Json -Compress))
    Set-HallowMode 'dark'; (Get-Content $HallowThemeFile -Raw | ConvertFrom-Json).otherApp -eq 'keep me'
}
T 'mode: bad mode refused' { $bad = $false; try { Set-HallowMode 'purple' } catch { $bad = $true }; $bad -and (Get-HallowMode) -eq 'dark' }
T 'mode: unknown value in file = dark' { Save-HallowThemeData @{ mode = 'sepia' }; (Get-HallowMode) -eq 'dark' }
T 'mode: file is UTF-8 without BOM' { Set-HallowMode 'light'; $b = [IO.File]::ReadAllBytes($HallowThemeFile); -not ($b[0] -eq 0xEF -and $b[1] -eq 0xBB) }
T 'look: override wins' { (Resolve-HallowLook 'Light' 'dark') -eq 'light' -and (Resolve-HallowLook 'dark' 'light') -eq 'dark' }
T 'look: family mode used without override' { (Resolve-HallowLook '' 'light') -eq 'light' -and (Resolve-HallowLook 'Same' 'dark') -eq 'dark' }
T 'look: system asks Windows (fake)' { (Resolve-HallowLook '' 'system' { $true }) -eq 'light' -and (Resolve-HallowLook '' 'system' { $false }) -eq 'dark' }
T 'look: light text accent reads on white' { $c = Get-LightTextAccent ([System.Drawing.Color]::FromArgb(255, 122, 26)); (Get-ContrastRatio $c ([System.Drawing.Color]::White)) -ge 4.5 }
T 'look: accent fill text readable' { foreach ($h in $HallowAccents.Values) { $c = ConvertFrom-HexColor $h; $f = Get-LightAccentFill $c; if ((Get-ContrastRatio $f (Get-AccentFillText $f)) -lt 4.5) { return $false } }; $true }

# ================================================================ versions
T 'version: tag and file version compare' { (ConvertTo-FamilyVersion 'v3.12') -eq (ConvertTo-FamilyVersion '3.12.0.0') -and (ConvertTo-FamilyVersion '1.10') -gt (ConvertTo-FamilyVersion '1.9') }
T 'version: no number = null' { $null -eq (ConvertTo-FamilyVersion 'beta') }
T 'version: format' { (Format-FamilyVersion ([version]'2.3.0.0')) -eq '2.3' -and (Format-FamilyVersion ([version]'2.3.1.0')) -eq '2.3.1' }

# ================================================================ Hallow Shield in Chromium browsers (read-only)
$ext = Join-Path $Temp 'shield-ext'; Write-Json (Join-Path $ext 'manifest.json') @{ name = 'Hallow Shield'; version = '1.9' }
$other = Join-Path $Temp 'other-ext'; Write-Json (Join-Path $other 'manifest.json') @{ name = 'Something Else'; version = '3.0' }
Write-Json (Join-Path $FakeLocal 'Google\Chrome\User Data\Default\Secure Preferences') @{ extensions = @{ settings = @{ abc = @{ location = 4; path = $ext }; def = @{ location = 4; path = $other }; ghi = @{ location = 1; path = $ext } } } }
Write-Json (Join-Path $FakeLocal 'Microsoft\Edge\User Data\Profile 1\Preferences') @{ extensions = @{ settings = @{ abc = @{ location = 4; path = $ext; disable_reasons = @(1) } } } }
T 'shield: found unpacked in Chrome' { $r = @(Find-ShieldInstall $FakeLocal $FakeRoam | Where-Object Browser -eq 'Chrome'); $r.Count -eq 1 -and $r[0].Version -eq '1.9' -and $r[0].Enabled }
T 'shield: turned off in Edge seen as off' { $r = @(Find-ShieldInstall $FakeLocal $FakeRoam | Where-Object Browser -eq 'Edge'); $r.Count -eq 1 -and -not $r[0].Enabled -and $r[0].Profile -eq 'Profile 1' }
T 'shield: other extensions ignored' { @(Find-ShieldInstall $FakeLocal $FakeRoam).Count -eq 2 }
T 'shield: nothing when no browsers' { $e = Join-Path $Temp 'empty'; New-Item -ItemType Directory -Force $e | Out-Null; @(Find-ShieldInstall $e $e).Count -eq 0 }

# ================================================================ Check links (fakes only: no registry, no real pipes)
New-FakeApp 'Mixer' | Out-Null; New-FakeApp 'Vault' | Out-Null
Write-Json (Join-Path $FakeRoam 'HallowVault\status.json') @{ updated = (Get-Date).ToString('s'); lastCrash = (Get-Date).AddDays(-1).ToString('s') }
$lines = @(& $FamilyLinkCheckWork ([string[]]@('Mixer', 'Vault', 'Hub')) (LinkOpt @{ Running = @('Mixer') }))
T 'links: running app is green' { @($lines | Where-Object { $_.App -eq 'Mixer' -and $_.Check -eq 'Running' -and $_.Level -eq 'good' }).Count -eq 1 }
T 'links: closed app amber with Start' { @($lines | Where-Object { $_.App -eq 'Vault' -and $_.Check -eq 'Running' -and $_.Fix -eq 'start' }).Count -eq 1 }
T 'links: no Run value = autostart fix' { @($lines | Where-Object { $_.App -eq 'Vault' -and $_.Check -eq 'Start with Windows' -and $_.Fix -eq 'autostart' }).Count -eq 1 }
T 'links: recent crash amber' { @($lines | Where-Object { $_.App -eq 'Vault' -and $_.Check -eq 'Crash' }).Count -eq 1 }
T 'links: Mixer without api.json amber' { @($lines | Where-Object { $_.App -eq 'Mixer' -and $_.Check -eq 'Mixer API' -and $_.Level -eq 'warn' }).Count -eq 1 }
T 'links: app not installed has no lines' { @($lines | Where-Object { $_.App -eq 'Hub' }).Count -eq 0 }
T 'links: Shield from the test list' { $l = @(& $FamilyLinkCheckWork ([string[]]@('Shield')) (LinkOpt @{ Shield = @([pscustomobject]@{ Browser = 'Chrome'; Profile = 'Default'; Version = '1.8'; Enabled = $true }); ShieldLatest = '1.9' })); @($l | Where-Object { $_.Check -eq 'Update' }).Count -eq 1 -and @($l | Where-Object { $_.Check -eq 'Browser' -and $_.Level -eq 'good' }).Count -eq 1 }

# ================================================================ Hallow Terminal: the hallow command (child process, fake folders)
$shell = Join-Path $Root 'HallowTerminalShell.ps1'
function Invoke-Hallow([string[]]$Words) {
    $env:HALLOW_TERMINAL_APPDATA = $FakeRoam; $env:HALLOW_TERMINAL_LOCALAPPDATA = $FakeLocal; $env:HALLOW_TERMINAL_PIPE = "HallowFamily$Suffix"; $env:HALLOW_TERMINAL_NOOPEN = '1'; $env:NO_COLOR = '1'
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $shell -Cli @Words 2>&1
    @{ Out = (@($out) -join "`n"); Code = $LASTEXITCODE }
}
$r = Invoke-Hallow @('apps')
T 'hallow apps: lists installed apps' { $r.Code -eq 0 -and $r.Out -match 'Mixer' -and $r.Out -match 'Vault' -and $r.Out -match '2 installed' }
T 'hallow apps: counts only for Vault' { $r.Out -match 'Vault.*crashed' }
$r = Invoke-Hallow @('open', 'nosuchapp')
T 'hallow open: unknown app = code 1' { $r.Code -eq 1 }
$r = Invoke-Hallow @('open', 'vault')
T 'hallow open: installed app starts (no-open mode)' { $r.Code -eq 0 -and $r.Out -match 'would open' }
$r = Invoke-Hallow @('help')
T 'hallow help' { $r.Code -eq 0 -and $r.Out -match 'hallow apps' }

# ================================================================ 5.22: every script parses
foreach ($f in @(Get-ChildItem $Root -Filter '*.ps1') + @(Get-ChildItem (Join-Path $Root 'tests') -Filter '*.ps1')) {
    T "parse: $($f.Name)" { $tk = $null; $er = $null; [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tk, [ref]$er); @($er).Count -eq 0 }
}

# ================================================================ 5.22: the whole Hallow family on the Hallow tab
# a tiny library with a version resource, named like the app's exe (never run - only its file version is read)
function New-VersionedFakeApp([string]$App, [string]$Version) {
    $d = Join-Path $FakeLocal "Programs\Hallow $App"; New-Item -ItemType Directory -Force $d | Out-Null
    $exe = Join-Path $d "Hallow$App.exe"; $cls = 'HallowFake' + [guid]::NewGuid().ToString('N').Substring(0, 8)
    $dll = Join-Path $Temp "$cls.dll"
    Add-Type -TypeDefinition "[assembly: System.Reflection.AssemblyFileVersion(""$Version"")] public class $cls { }" -OutputAssembly $dll -OutputType Library
    Copy-Item $dll $exe -Force; $exe
}
T 'family: 36 apps, no doubles' { $n = @(Get-FamilyAllNames); $n.Count -eq 36 -and @($n | Select-Object -Unique).Count -eq 36 -and $n -contains 'Files' -and $n -contains 'Shield' -and $n -contains 'Mixer' }
T 'family: every app has a drawn icon' { @(@($FamilyApps) + @($FamilyMoreApps) | Where-Object { -not $Fa.ContainsKey($_.Icon) }).Count -eq 0 }
T 'family: short descriptions fit a row' { @($FamilyMoreApps | Where-Object { $_.Desc.Length -gt 56 }).Count -eq 0 }
T 'family: windowed apps known' { (Test-FamilyWindowed 'Files') -and (Test-FamilyWindowed 'Notes') -and -not (Test-FamilyWindowed 'VPN') -and -not (Test-FamilyWindowed 'Mixer') }
New-VersionedFakeApp 'Notes' '1.4.0.0' | Out-Null; New-FakeApp 'Files' | Out-Null
$cache = [pscustomobject]@{ checked = (Get-Date).ToString('s'); latest = [pscustomobject]@{ Notes = '1.5'; Files = '1.11'; Paint = '1.5' } }
$more = @(Get-FamilyMoreStatus $FakeLocal $cache @('HallowFiles'))
T 'more: one row per app' { $more.Count -eq $FamilyMoreApps.Count }
T 'more: installed first, then A-Z' { $more[0].Name -eq 'Files' -and $more[1].Name -eq 'Notes' -and -not $more[2].Installed -and $more[2].Name -eq 'Browser' }
T 'more: version from the exe, update when newer is out' { $n = $more | Where-Object Name -eq 'Notes'; $n.Version -eq [version]'1.4.0.0' -and $n.Update -and -not $n.Running }
T 'more: running from the process list' { ($more | Where-Object Name -eq 'Files').Running -and -not ($more | Where-Object Name -eq 'Paint').Running }
T 'more: not installed never needs an update' { $p = $more | Where-Object Name -eq 'Paint'; -not $p.Installed -and -not $p.Update -and $p.Latest -eq [version]'1.5.0.0' }
T 'row text: update out' { $t = Get-FamilyRowText ($more | Where-Object Name -eq 'Notes'); $t.Line -eq '1.4 - 1.5 is out' -and $t.Level -eq 'warn' -and $t.State -eq 'Installed' }
T 'row text: running' { $t = Get-FamilyRowText ($more | Where-Object Name -eq 'Files'); $t.State -eq 'Running' -and $t.Level -eq 'good' }
T 'row text: not installed shows newest' { $t = Get-FamilyRowText ($more | Where-Object Name -eq 'Paint'); $t.State -eq 'Not installed' -and $t.Line -eq 'Newest: 1.5' }
T 'row text: tray app closed = Not running' { $t = Get-FamilyRowText ([pscustomobject]@{ Installed = $true; Running = $false; Windowed = $false; Update = $false; Version = [version]'2.0.0.0'; Latest = $null }); $t.State -eq 'Not running' -and $t.Line -eq 'Version 2.0' }
T 'update check: asks only installed extras' { $c = @(Get-FamilyCheckNames $FakeLocal); $c -contains 'Mixer' -and $c -contains 'Notes' -and $c -contains 'Files' -and $c -notcontains 'Paint' -and $c.Count -eq ($FamilyApps.Count + 2) }
T 'update check: keeps versions it did not ask about (no network with no apps)' {
    $cf = Join-Path $Temp 'family-updates.json'; [IO.File]::WriteAllText($cf, '{"checked":"2026-01-01T00:00:00","latest":{"Paint":"1.5","Mixer":"3.30"}}')
    [void](& $FamilyCheckWork ([string[]]@()) $cf); $j = Get-Content $cf -Raw | ConvertFrom-Json
    "$($j.latest.Paint)" -eq '1.5' -and "$($j.latest.Mixer)" -eq '3.30' -and ([datetime]::Parse("$($j.checked)")).Year -ge 2026
}
T 'link options: More apps checked gently' { $o = Get-LinkCheckOptions; @($o.Quiet).Count -eq $FamilyMoreApps.Count -and @($o.Quiet) -contains 'Files' -and @($o.Quiet) -notcontains 'Mixer' }
Write-Json (Join-Path $FakeRoam 'HallowNotes\status.json') @{ lastCrash = (Get-Date).AddHours(-3).ToString('s') }
$q = @(& $FamilyLinkCheckWork ([string[]]@('Files', 'Notes', 'Vault')) (LinkOpt @{ Running = @('Files'); Quiet = @('Files', 'Notes') }))
T 'links: closed More app has no amber Not running' { @($q | Where-Object { $_.App -eq 'Notes' -and ($_.Check -eq 'Running' -or $_.Check -eq 'Start with Windows') }).Count -eq 0 }
T 'links: closed More app still shows a crash' { @($q | Where-Object { $_.App -eq 'Notes' -and $_.Check -eq 'Crash' }).Count -eq 1 }
T 'links: running More app green, no missing-status line' { @($q | Where-Object { $_.App -eq 'Files' -and $_.Check -eq 'Running' -and $_.Level -eq 'good' }).Count -eq 1 -and @($q | Where-Object { $_.App -eq 'Files' -and $_.Check -eq 'Status' }).Count -eq 0 -and @($q | Where-Object { $_.App -eq 'Files' -and $_.Check -eq 'Start with Windows' }).Count -eq 0 }
T 'links: core apps unchanged next to them' { @($q | Where-Object { $_.App -eq 'Vault' -and $_.Check -eq 'Start with Windows' -and $_.Fix -eq 'autostart' }).Count -eq 1 }

# ================================================================ 5.22: Hallow Shield in Firefox, Opera GX and Vivaldi
$ffp = Join-Path $FakeRoam 'Mozilla\Firefox\Profiles'
Write-Json (Join-Path $ffp 'ab12cd34.default-release\extensions.json') @{ schemaVersion = 36; addons = @(
    @{ id = 'other@example'; type = 'extension'; version = '9.0'; active = $true; location = 'app-profile'; defaultLocale = @{ name = 'Other' } },
    @{ id = 'shield@hallow'; type = 'extension'; version = '1.9'; active = $true; userDisabled = $false; location = 'app-profile'; defaultLocale = @{ name = 'Hallow Shield' } }) }
Write-Json (Join-Path $ffp 'zz99yy88.Gaming\extensions.json') @{ addons = @(@{ id = 'x'; type = 'extension'; version = '1.8'; active = $false; userDisabled = $true; location = 'app-profile'; defaultLocale = @{ name = 'Hallow Shield' } }) }
Write-Json (Join-Path $ffp 'tt11.Temp\extensions.json') @{ addons = @(@{ id = 'y'; type = 'extension'; version = '1.9'; active = $true; location = 'app-temporary'; defaultLocale = @{ name = 'Hallow Shield' } }) }
Write-Json (Join-Path $ffp 'bad.Broken\extensions.json') @{ x = 1 }; [IO.File]::WriteAllText((Join-Path $ffp 'bad.Broken\extensions.json'), '{ not json')
Write-Json (Join-Path $FakeRoam 'Opera Software\Opera GX Stable\Secure Preferences') @{ extensions = @{ settings = @{ abc = @{ location = 4; path = $ext } } } }
Write-Json (Join-Path $FakeLocal 'Vivaldi\User Data\Default\Preferences') @{ extensions = @{ settings = @{ abc = @{ location = 4; path = $ext } } } }
$sh = @(Find-ShieldInstall $FakeLocal $FakeRoam)
T 'shield: Firefox signed add-on found' { $r = @($sh | Where-Object { $_.Browser -eq 'Firefox' -and $_.Profile -eq 'Default' }); $r.Count -eq 1 -and $r[0].Version -eq '1.9' -and $r[0].Enabled -and -not $r[0].Temporary }
T 'shield: Firefox turned off seen as off' { $r = @($sh | Where-Object { $_.Browser -eq 'Firefox' -and $_.Profile -eq 'Gaming' }); $r.Count -eq 1 -and -not $r[0].Enabled }
T 'shield: Firefox temporary add-on marked' { $r = @($sh | Where-Object { $_.Browser -eq 'Firefox' -and $_.Profile -eq 'Temp' }); $r.Count -eq 1 -and $r[0].Temporary }
T 'shield: broken extensions.json skipped' { @($sh | Where-Object { $_.Profile -eq 'Broken' }).Count -eq 0 }
T 'shield: Opera GX and Vivaldi found' { @($sh | Where-Object Browser -eq 'Opera GX').Count -eq 1 -and @($sh | Where-Object Browser -eq 'Vivaldi').Count -eq 1 }
T 'shield: the Chromium ones still there' { @($sh | Where-Object Browser -eq 'Chrome').Count -eq 1 -and @($sh | Where-Object Browser -eq 'Edge').Count -eq 1 }
$sl = @(& $FamilyLinkCheckWork ([string[]]@('Shield')) (LinkOpt @{ ShieldFind = $ShieldFindWork.ToString() }))
T 'links: Shield in Firefox and Opera GX named' { $g = @($sl | Where-Object { $_.Check -eq 'Browser' -and $_.Level -eq 'good' })[0]; $g -and $g.Text -match 'Firefox' -and $g.Text -match 'Opera GX' -and $g.Text -notmatch 'Opera GX \(' }
T 'links: temporary Firefox add-on amber' { @($sl | Where-Object { $_.Check -eq 'Firefox' -and $_.Level -eq 'warn' -and $_.Fix -eq 'shieldsteps' }).Count -eq 1 }

# ================================================================ 5.22: Find a tool
$idx = @(
    [pscustomobject]@{ Title = 'Quick Clean-up'; Desc = 'Temp files, caches, DNS, SSD TRIM'; Page = 'Tune-up'; Section = 'One click'; Kind = 'tool' }
    [pscustomobject]@{ Title = 'Health report'; Desc = 'Updates, disks, RAM, crashes'; Page = 'Tune-up'; Section = 'One click'; Kind = 'tool' }
    [pscustomobject]@{ Title = 'Undo DNS'; Desc = 'Back to the DNS you had'; Page = 'Network'; Section = 'DNS'; Kind = 'tool' }
    [pscustomobject]@{ Title = 'Saved Wi-Fi passwords'; Desc = 'Every network this PC knows'; Page = 'Network'; Section = 'Wi-Fi'; Kind = 'tool' }
    [pscustomobject]@{ Title = 'Network'; Desc = 'Ping, DNS and Wi-Fi'; Page = 'Network'; Section = ''; Kind = 'page' }
    [pscustomobject]@{ Title = 'Hallow Notes'; Desc = 'Text and code editor'; Page = 'Hallow'; Section = 'More Hallow apps'; Kind = 'app'; App = 'Notes' }
    [pscustomobject]@{ Title = 'Game-ready check'; Desc = 'Before you play'; Page = 'Gaming'; Section = 'Before you play'; Kind = 'tool' }
)
T 'find: empty query finds nothing' { @(Find-ToolMatches $idx '  ').Count -eq 0 }
T 'find: title prefix first' { $r = @(Find-ToolMatches $idx 'quick'); $r.Count -eq 1 -and $r[0].Title -eq 'Quick Clean-up' }
T 'find: any case, any order of words' { $r = @(Find-ToolMatches $idx 'DNS undo'); $r[0].Title -eq 'Undo DNS' }
T 'find: description words count' { $r = @(Find-ToolMatches $idx 'ram'); $r.Count -eq 1 -and $r[0].Title -eq 'Health report' }
T 'find: title match beats description match' { $r = @(Find-ToolMatches $idx 'dns'); $r[0].Title -eq 'Undo DNS' -and @($r | ForEach-Object Title) -contains 'Quick Clean-up' }
T 'find: wifi finds Wi-Fi' { $r = @(Find-ToolMatches $idx 'wifi'); @($r | ForEach-Object Title) -contains 'Saved Wi-Fi passwords' }
T 'find: words must start a word (no middle-of-word hits)' { @(Find-ToolMatches $idx 'ean').Count -eq 0 }
T 'find: page named exactly comes first' { $r = @(Find-ToolMatches $idx 'network'); $r[0].Kind -eq 'page' }
T 'find: Hallow apps by name' { $r = @(Find-ToolMatches $idx 'notes'); $r[0].App -eq 'Notes' }
T 'find: nothing for nonsense' { @(Find-ToolMatches $idx 'zzqx').Count -eq 0 }
T 'find: at most Max' { $big = 1..500 | ForEach-Object { [pscustomobject]@{ Title = "Tool $_"; Desc = 'made up'; Page = 'Tools'; Section = ''; Kind = 'tool' } }; @(Find-ToolMatches $big 'tool' 8).Count -eq 8 }
T 'find: fast on 2000 made-up tools' { $big = 1..2000 | ForEach-Object { [pscustomobject]@{ Title = "Tool number $_"; Desc = "does thing $_"; Page = 'Tools'; Section = 'Lots'; Kind = 'tool' } }; $sw = [Diagnostics.Stopwatch]::StartNew(); [void](Find-ToolMatches $big 'number 19'); $sw.ElapsedMilliseconds -lt 3000 }
T 'find: where line' { (Get-ToolMatchWhere $idx[6]) -eq "Gaming $([char]0x203A) Before you play" -and (Get-ToolMatchWhere $idx[4]) -eq 'Network tab' }
T 'keys: Ctrl+1 first tab, Ctrl+9 past the end none' { (Get-TabShortcutIndex 'D1' $true $false 3 5) -eq 0 -and (Get-TabShortcutIndex 'D9' $true $false 0 5) -eq -1 -and (Get-TabShortcutIndex 'NumPad2' $true $false 0 5) -eq 1 }
T 'keys: Ctrl+PageDown / PageUp wrap' { (Get-TabShortcutIndex 'Next' $true $false 4 5) -eq 0 -and (Get-TabShortcutIndex 'Prior' $true $false 0 5) -eq 4 -and (Get-TabShortcutIndex 'PageDown' $true $false 1 5) -eq 2 }
T 'keys: nothing without Ctrl' { (Get-TabShortcutIndex 'D1' $false $false 0 5) -eq -1 -and (Get-TabShortcutIndex 'A' $true $false 0 5) -eq -1 }

# ================================================================ 5.22: hallow knows the whole family
$r = Invoke-Hallow @('apps')
T 'hallow apps: lists the newer apps too' { $r.Code -eq 0 -and $r.Out -match 'Notes' -and $r.Out -match 'Files' -and $r.Out -match '4 installed' }
$r = Invoke-Hallow @('open', 'files')
T 'hallow open files (no-open mode)' { $r.Code -eq 0 -and $r.Out -match 'HallowFiles.exe' }
$r = Invoke-Hallow @('logs', 'calculator')
T 'hallow logs calculator: known app, no folder yet' { $r.Code -eq 2 -and $r.Out -match "isn't installed" }

# ================================================================ 5.23: the Graphite look - icon bar and colours
. (Join-Path $Root 'HallowIcons.ps1')
$mainFile = Join-Path $Root 'HallowToolkit.ps1'
$mainAst = [System.Management.Automation.Language.Parser]::ParseFile($mainFile, [ref]$null, [ref]$null)
function Get-MainFunction([string]$Name) { $mainAst.Find({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $Name }, $true).Extent.Text }
function Get-MainValue([string]$Name) { $mainAst.Find({ param($n) $n -is [System.Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -eq $Name }, $true).Extent.Text }
$pageNames = @(Get-ChildItem $Root -Filter 'Hallow*.ps1' | ForEach-Object { [regex]::Matches([IO.File]::ReadAllText($_.FullName), '(?m)^\$f = Add-Page ''([^'']+)''') } | ForEach-Object { $_.Groups[1].Value })
. ([scriptblock]::Create((Get-MainValue '$PageIcons')))
T 'rail: 17 pages found' { $pageNames.Count -eq 17 }
T 'rail: every page has its own icon' { $icons = @($pageNames | ForEach-Object { $PageIcons[$_] }); @($icons | Where-Object { $_ -and $Fa.ContainsKey($_) }).Count -eq 17 -and @($icons | Select-Object -Unique).Count -eq 17 -and $Fa.ContainsKey('ellipsis') }
. ([scriptblock]::Create((Get-MainFunction 'Update-RailLayout')))
function Test-RailFit([int]$Height) {
    $script:RailWidth = 64; $script:rail = New-Object System.Windows.Forms.Panel; $script:rail.ClientSize = New-Object System.Drawing.Size(64, $Height)
    $script:navButtons = New-Object System.Collections.ArrayList
    foreach ($p in $pageNames) { $b = New-Object System.Windows.Forms.Button; $b.Tag = $p; [void]$navButtons.Add($b) }
    $script:moreBtn = New-Object System.Windows.Forms.Button; $script:MorePages = @()
    Update-RailLayout
    $last = 53; foreach ($b in $navButtons) { if ($script:MorePages -contains $b.Tag) { continue }; if ($b.Top -le $last -or $b.Bottom -gt $Height -or $b.Height -lt 30) { return $false }; $last = $b.Bottom }
    $true
}
T 'rail: all pages fit at the smallest window (1040x680)' { (Test-RailFit 641) -and -not $script:MorePages.Count }
T 'rail: all pages fit at the normal window, full size when there is room' { (Test-RailFit 761) -and -not $script:MorePages.Count -and (Test-RailFit 1100) -and $navButtons[0].Height -eq 46 }
T 'rail: a very low window keeps the rest under More' { (Test-RailFit 400) -and $script:MorePages.Count -gt 0 -and $moreBtn.Bottom -le 400 }
foreach ($fn in 'RGB', 'Get-ToolkitPalette') { $x = Get-MainFunction $fn; if ($x) { . ([scriptblock]::Create($x)) } }
foreach ($v in '$ThemeAccents', '$ThemeBases') { . ([scriptblock]::Create((Get-MainValue $v))) }
$ta = $ThemeAccents['Orange']; $tb = $ThemeBases['Hallow']; $accentText = RGB 22 24 28
T 'look: neutral greys, readable text (dark + light)' {
    foreach ($light in $false, $true) {
        $p = Get-ToolkitPalette $light
        foreach ($k in 'Bg', 'Nav', 'Panel', 'PanelHi', 'Grid', 'Text', 'Muted') { $q = $p[$k]; if ([math]::Abs([int]$q.R - $q.G) -gt 6 -or $q.R -gt $q.G) { return $false } }   # no purple tint
        foreach ($b in 'Bg', 'Panel', 'PanelHi') { foreach ($k in 'Text', 'Muted') { if ((Get-ContrastRatio $p[$k] $p[$b]) -lt 4.5) { return $false } } }
    }
    $true
}
T 'look: the saved theme names are the same' { (@($ThemeBases.Keys) -join ',') -eq 'Hallow,Graphite,Navy,OLED' }

# ---- done
Remove-Item $Temp -Recurse -Force -ErrorAction SilentlyContinue
Write-Host ("{0} passed, {1} failed" -f $script:Pass, $script:Fail) -ForegroundColor $(if ($script:Fail) { 'Red' } else { 'Green' })
exit $script:Fail
