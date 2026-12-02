<#
  Hallow Toolkit 5.18 - the "Hallow Terminal" section on the Hallow page: Install / Update / Open / Remove the Hallow look
  for Windows Terminal (HallowTerminal.ps1 does the work). Dot-sourced by HallowToolkit.ps1 after the pages exist.
  Everything is written when YOU click (the toolkit runs as you, so it lands in your own %LOCALAPPDATA% and toolkit folder).
  5.21: "Remove Hallow profiles", "Use in my PowerShell" (one marked line in your own profile, only after you say Yes) and
  "Acrylic" (off unless you turn it on).
#>
. (Join-Path $PSScriptRoot 'HallowTerminal.ps1')

$f = $script:PageFlows['Hallow']
$termFirst = $f.Controls.Count
Add-Section $f 'Hallow Terminal - PowerShell and Command Prompt in the Hallow look' 'terminal'
$script:TermNote = Add-Note $f ''
$script:TermNote.Height = 56
$script:TermInstall = Add-Tool $f 'Install' 'Add the Hallow look to Windows Terminal' { Invoke-TerminalInstall } -Primary -Width 205 -Icon 'download'
$script:TermUpdate = Add-Tool $f 'Update' 'Your accent, light / dark, newest prompt' { Invoke-TerminalInstall -Update } -Width 205 -Icon 'arrows-rotate'
$script:TermOpen = Add-Tool $f 'Open' 'Hallow PowerShell in a new Terminal window' { Open-HallowTerminal } -Width 205 -Icon 'terminal'
$script:TermRemove = Add-Tool $f 'Remove profiles' 'The Hallow profiles and files only' { Invoke-TerminalRemove } -Width 205 -Icon 'trash-can'
$f.SetFlowBreak($f.Controls[$f.Controls.Count - 1], $true)
$script:TermProfile = Add-Tool $f 'Use in my PowerShell' 'The Hallow prompt in your own PowerShell too' { Invoke-TerminalProfileLine } -Width 278 -Icon 'code' -State { [bool]@(Get-TerminalProfileState | Where-Object HasLine).Count }
$script:TermAcrylic = Add-Tool $f 'Acrylic' 'A see-through Hallow Dark window' { Invoke-TerminalAcrylic } -Width 278 -Icon 'layer-group' -State { Get-TerminalAcrylic }
$f.SetFlowBreak($f.Controls[$f.Controls.Count - 1], $true)
$termHelp = Add-Note $f ("Make it the default: in Windows Terminal open Settings (Ctrl+,) > Startup > Default profile > Hallow PowerShell (a fragment can add profiles but not change your default). " +
    "Type hallow help in it: hallow apps, hallow status, hallow open <app>, hallow logs <app>, hallow update, hallow nas (Tab completes). Your Terminal settings are never changed; your own PowerShell profile only if you turn on Use in my PowerShell.")
$termHelp.Height = 56
# show it right after the accent and light / dark pickers, above the (long) link check results
$linksAt = -1
for ($i = 0; $i -lt $termFirst; $i++) { if ("$($f.Controls[$i].Text)" -eq 'LINKS BETWEEN THE APPS') { $linksAt = $i; break } }
if ($linksAt -gt 0) {
    if ($f.Controls[$linksAt - 1] -is [System.Windows.Forms.PictureBox]) { $linksAt-- }   # the section's icon comes first
    $mine = @(for ($i = $termFirst; $i -lt $f.Controls.Count; $i++) { $f.Controls[$i] })
    $at = $linksAt; foreach ($ctl in $mine) { $f.Controls.SetChildIndex($ctl, $at); $at++ }   # ($c would be the palette)
}$tips.SetToolTip($script:TermRemove, 'Deletes the Hallow fragment (hallow.json, hallow.ico), the toolkit''s terminal folder and the Hallow line in your PowerShell profile if you added it - nothing else')
$tips.SetToolTip($script:TermProfile, 'Adds ONE marked line at the end of your own PowerShell profile that loads the Hallow prompt (asks first; click again to take it out). Green = the line is there.')
$tips.SetToolTip($script:TermAcrylic, 'A slightly see-through Hallow Dark window (Windows Terminal acrylic). Off by default; the light look always stays solid. Green = on.')

# primary (accent) button follows the state: Install until it's set up, then Update while something changed
function Set-TerminalPrimary($B, [bool]$On) {
    if ($script:PrimaryButtons.Contains($B) -eq $On) { return }
    if ($On) { [void]$script:PrimaryButtons.Add($B) } else { [void]$script:PrimaryButtons.Remove($B) }
    $icon = @{ $script:TermInstall = 'download'; $script:TermUpdate = 'arrows-rotate' }[$B]
    if ($icon -and (Test-IconFont)) { $B.Image = Get-Icon $icon $(if ($On) { $C.AccentText } else { $C.Muted }) 20 }
    $B.Invalidate()
}
function Update-TerminalSection([switch]$AutoRefresh) {
    $st = Get-HallowTerminalState
    # set up already, only the accent / light-dark / prompt changed: rewrite our own files quietly (they're ours)
    if ($AutoRefresh -and $st.Installed -and -not $st.Current -and -not $env:HALLOW_SNAP) {
        try { [void](Install-HallowTerminal -FontFace $(if ($st.Info -and @($st.Info.PSObject.Properties.Name) -contains 'font') { "$($st.Info.font)" } else { '?' })); Log "Hallow Terminal updated ($($st.Why -join ', ')) - open a new Terminal window to see it."; $st = Get-HallowTerminalState } catch { Log "Hallow Terminal: could not update - $($_.Exception.Message)" }
    }
    $wt = $(if ($st.Terminal) { '' } else { ' Windows Terminal isn''t installed yet - get it from the Microsoft Store (or winget install Microsoft.WindowsTerminal); the look is ready for it.' })
    $script:TermNote.Text = $(if (-not $st.Installed) {
            "Your own PowerShell (also as admin) and Command Prompt: Hallow Dark / Hallow Light colour schemes and tabs in your accent, the Hallow icon, and a quick prompt with the folder, git branch, how long a command took, errors and an admin marker - plus a hallow command for the apps.$wt"
        } elseif ($st.Current) {
            "Set up: Hallow PowerShell, Hallow PowerShell (Admin) and Hallow Command Prompt are in Windows Terminal's profile list ($(@{ dark = 'dark'; light = 'light'; system = 'light / dark like Windows' }["$($st.Info.mode)"]), accent $($st.Info.accent)$(if ($st.Info.acrylic -eq $true -and "$($st.Info.mode)" -eq 'dark') { ', acrylic' })).$wt"
        } else { "Set up, but $($st.Why -join ', ') - click Update.$wt" })
    $script:TermNote.ForeColor = $(if ($st.Installed -and -not $st.Current) { $C.Warn } else { $C.Muted })
    Set-TerminalPrimary $script:TermInstall (-not $st.Installed)
    Set-TerminalPrimary $script:TermUpdate ($st.Installed -and -not $st.Current)
    $script:TermInstall.Text = "$(if ($st.Installed) { 'Reinstall' } else { 'Install' })`n$(if ($st.Installed) { 'Write every file again' } else { 'Add the Hallow look to Windows Terminal' })"
    # the two switches follow too (Remove takes the profile line out; the toolkit-wide refresh only runs after a switch click)
    foreach ($b in $script:TermProfile, $script:TermAcrylic) { try { $script:ToggleCache[$b] = [bool](& $script:ToggleStates[$b]) } catch { [void]$script:ToggleCache.Remove($b) }; $b.Invalidate() }
}
function Invoke-TerminalInstall([switch]$Update) {
    $st = Get-HallowTerminalState
    if ($Update -and -not $st.Installed) { Log 'Hallow Terminal isn''t set up yet - click Install.'; return }
    try { foreach ($l in (Install-HallowTerminal)) { Log $l } } catch { Log "Hallow Terminal: could not write the files - $($_.Exception.Message)"; return }
    if (-not $st.Terminal) { Log 'Windows Terminal isn''t installed yet: get it from the Microsoft Store or with winget install Microsoft.WindowsTerminal - it picks the Hallow look up by itself.' }
    Update-TerminalSection
}
function Open-HallowTerminal {
    $st = Get-HallowTerminalState
    if (-not $st.Installed) { Log 'Click Install first - then Hallow PowerShell opens here.'; return }
    if (-not $st.Terminal) { Log 'Windows Terminal isn''t installed (Microsoft Store or winget install Microsoft.WindowsTerminal).'; return }
    $lnk = Join-Path $st.Files 'Hallow PowerShell.lnk'
    if (-not (Test-Path $lnk)) { [void](Install-HallowTerminal) }
    Start-Process explorer.exe "`"$lnk`""   # Explorer starts it as you, not as admin
    Log 'Opening Hallow PowerShell in Windows Terminal.'
}
function Invoke-TerminalRemove {
    $st = Get-HallowTerminalState
    if (-not $st.Installed) { Log 'Hallow Terminal isn''t set up - nothing to remove.'; return }
    $lines = @(Get-TerminalProfileState | Where-Object HasLine)
    if (-not (Confirm-Action ("Remove the Hallow profiles?`n`nDeletes only what Hallow Terminal added: the Hallow fragment (hallow.json and hallow.ico in Windows Terminal's Fragments\Hallow folder - that takes Hallow PowerShell, Hallow PowerShell (Admin) and Hallow Command Prompt out of Terminal) and the toolkit's terminal folder." +
                $(if ($lines) { "`n`nThe Hallow line also comes out of: $(($lines | ForEach-Object Path) -join ', ') - the rest of that file stays as it is." } else { '' }) +
                "`n`nYour Terminal settings.json is not touched."))) { return }
    $gone = @(Remove-HallowTerminal)
    Log "Hallow Terminal removed - $($gone.Count) items:"
    foreach ($g in $gone) { Log "  $g" }
    Log 'Nothing else was changed. If Hallow PowerShell was your default profile, pick another one in Terminal > Settings > Startup.'
    Update-TerminalSection
}
# 5.21: the one marked line in your own PowerShell profile - added only after you say Yes, taken out the same way
function Invoke-TerminalProfileLine {
    $st = Get-HallowTerminalState
    $now = @(Get-TerminalProfileState)
    $have = @($now | Where-Object HasLine)
    if ($have) {
        if (-not (Confirm-Action "Take the Hallow prompt out of your own PowerShell?`n`nRemoves the one line marked '$TerminalProfileMarker' from:`n$(($have | ForEach-Object { '  ' + $_.Path }) -join "`n")`n`nEverything else in the file stays as it is.")) { return }
        foreach ($l in @(Remove-TerminalProfileLine)) { Log "Took out: $l" }
        Log 'New PowerShell windows use your own prompt again.'
        Update-TerminalSection
        return
    }
    if (-not $st.Installed -or -not (Test-Path (Join-Path $st.Files 'hallow-prompt.ps1'))) { Log 'Click Install first - the line loads the Hallow prompt from the toolkit''s terminal folder.'; return }
    $line = Get-TerminalProfileLine $HallowRoot
    $where = ($now | ForEach-Object { "  $($_.Path)$(if (-not $_.Exists) { '  (new file)' })" }) -join "`n"
    if (-not (Confirm-Action "Use the Hallow prompt in your own PowerShell too?`n`nThis adds ONE line at the end of:`n$where`n`n$line`n`nIt only loads the Hallow prompt and the hallow command, and does nothing if the file is gone. A copy of each file as it is now goes to the toolkit's backups folder first. If your profile sets its own prompt earlier, the Hallow one is used. Click this button again (or Remove Hallow profiles) to take the line out.")) { return }
    try { foreach ($l in @(Add-TerminalProfileLine)) { Log $l } } catch { Log "Could not change your PowerShell profile - $($_.Exception.Message)"; return }
    Log 'Open a new PowerShell window to see it.'
    Update-TerminalSection
}
function Invoke-TerminalAcrylic {
    $s = Get-Settings; $on = -not [bool]$s.TerminalAcrylic
    $s | Add-Member -NotePropertyName TerminalAcrylic -NotePropertyValue $on -Force; Save-Settings $s
    $st = Get-HallowTerminalState
    if ($st.Installed) {
        try { [void](Install-HallowTerminal -FontFace $(if ($st.Info -and @($st.Info.PSObject.Properties.Name) -contains 'font') { "$($st.Info.font)" } else { '?' })) } catch { Log "Hallow Terminal: could not update - $($_.Exception.Message)"; return }
    }
    Log "Acrylic $(if ($on) { 'on: the Hallow Dark window is slightly see-through (the light look stays solid)' } else { 'off: solid Hallow Terminal windows' })$(if ($st.Installed) { ' - open a new Terminal window to see it.' } else { ' - used when you click Install.' })"
    Update-TerminalSection
}
# the accent or light / dark changed on this page: keep the terminal look in step (called from HallowFamilyPage.ps1)
function Update-HallowTerminalAfterLook { try { if ((Get-HallowTerminalState).Installed) { Update-TerminalSection -AutoRefresh } } catch { } }

Update-TerminalSection
$script:TerminalPrevHook = $script:PageShowHooks['Hallow']
$script:PageShowHooks['Hallow'] = { if ($script:TerminalPrevHook) { & $script:TerminalPrevHook }; Update-TerminalSection -AutoRefresh }
