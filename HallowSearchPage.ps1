<#
  Hallow Toolkit - Find a tool (v5.22): a search box over the page (Ctrl+F or Ctrl+K, or the magnifier at the top right).
  Type a few letters of a tool, setting, page or Hallow app; Up / Down pick, Enter goes there, Esc closes.
  Going there shows the page, scrolls to the tool and rings it in the accent for a moment - it never clicks it.
  Tabs from the keyboard: Ctrl+1..9 = that tab, Ctrl+PageDown / Ctrl+PageUp = next / previous.
  Dot-sourced by HallowToolkit.ps1 after every page is built (needs its window helpers).
#>

# ---- the index: every tool button on every page (with its section), the pages, and the Hallow apps
function Get-ToolIndex {
    $items = New-Object System.Collections.ArrayList
    $seen = @{}
    foreach ($pg in @($pages.Keys)) {
        $flow = $script:PageFlows[$pg]
        $sub = ''; try { $sub = "$(@($pages[$pg].Controls | Where-Object { $_.Dock -eq 'Top' })[0].Controls[1].Text)" } catch { }
        [void]$items.Add([pscustomobject]@{ Title = $pg; Desc = $sub; Page = $pg; Section = ''; Kind = 'page'; App = ''; Ref = $null; Keywords = 'tab page' })
        if (-not $flow) { continue }
        $sec = ''
        foreach ($c in @($flow.Controls)) {
            if ($c -is [System.Windows.Forms.Label] -and "$($c.AccessibleName)" -eq 'hallow-section') { $sec = "$($c.Tag)"; continue }
            if (-not ($c -is [System.Windows.Forms.Button]) -or -not $allButtons.Contains($c)) { continue }
            $parts = "$($c.Text)" -split "`n", 2
            $t = $parts[0].Trim(); if (-not $t) { continue }
            $d = $(if ($parts.Count -gt 1) { $parts[1].Trim() } else { '' })
            if (-not $d) { $d = "$($tips.GetToolTip($c))" }
            $key = "$pg|$t"; if ($seen.ContainsKey($key)) { continue }; $seen[$key] = 1
            [void]$items.Add([pscustomobject]@{ Title = $t; Desc = $d; Page = $pg; Section = $sec; Kind = 'tool'; App = ''; Ref = $c; Keywords = '' })
        }
    }
    if ($pages.Contains('Hallow')) {
        foreach ($a in @($FamilyApps)) { [void]$items.Add([pscustomobject]@{ Title = "Hallow $($a.Name)"; Desc = $a.Desc; Page = 'Hallow'; Section = 'Hallow apps'; Kind = 'app'; App = $a.Name; Ref = $null; Keywords = 'app install open update' }) }
        foreach ($a in @($FamilyMoreApps)) { [void]$items.Add([pscustomobject]@{ Title = "Hallow $($a.Name)"; Desc = $a.Desc; Page = 'Hallow'; Section = 'More Hallow apps'; Kind = 'app'; App = $a.Name; Ref = $null; Keywords = 'app install open update' }) }
    }
    @($items)
}

# ---- the box: a panel over the page, under the magnifier at the top right (v5.23: beside the page's title)
$findBtn = New-Object System.Windows.Forms.Button
$findBtn.FlatStyle = 'Flat'; $findBtn.FlatAppearance.BorderSize = 0; $findBtn.BackColor = $C.Panel
$findBtn.FlatAppearance.MouseOverBackColor = $C.PanelHi; $findBtn.FlatAppearance.MouseDownBackColor = $C.PanelHi
$findBtn.Size = New-Object System.Drawing.Size(40, 36); $findBtn.TabStop = $false; $findBtn.Cursor = [System.Windows.Forms.Cursors]::Hand
$findBtn.AccessibleName = 'Find a tool'; $findBtn.UseMnemonic = $false
if (Test-IconFont) { $findBtn.Image = Get-Icon 'magnifying-glass' $C.Muted 16 } else { $findBtn.Text = 'Find'; $findBtn.ForeColor = $C.Muted }
$right.Controls.Add($findBtn); $findBtn.BringToFront()
$tips.SetToolTip($findBtn, 'Find a tool (Ctrl+F)')
function Set-FindButtonPlace { $findBtn.Location = New-Object System.Drawing.Point(($right.ClientSize.Width - $findBtn.Width - 24), 16) }
$right.Add_Resize({ Set-FindButtonPlace }); Set-FindButtonPlace
$findBtn.Add_Click({ if ($findPanel.Visible) { Hide-FindPanel } else { Show-FindPanel } })

$script:FindResults = @()
$script:FindIndex = $null
$findPanel = New-Object System.Windows.Forms.Panel
$findPanel.Visible = $false; $findPanel.BackColor = $C.Panel; $findPanel.Size = New-Object System.Drawing.Size(480, 60)
$findPanel.Padding = New-Object System.Windows.Forms.Padding(12, 10, 12, 10)
$findPanel.Add_Paint({ param($s, $e) $e.Graphics.SmoothingMode = 'AntiAlias'; Draw-Ring $e.Graphics 0 $s.Width $s.Height 14 $C.Grid 1 })
Set-RoundClip $findPanel 14
$form.Controls.Add($findPanel)
$findBox = New-Object System.Windows.Forms.TextBox
$findBox.BorderStyle = 'None'; $findBox.BackColor = $C.PanelHi; $findBox.ForeColor = $C.Text; $findBox.Font = New-Font 11
$findBoxWrap = New-Object System.Windows.Forms.Panel
$findBoxWrap.Dock = 'Top'; $findBoxWrap.Height = 34; $findBoxWrap.BackColor = $C.PanelHi; $findBoxWrap.Padding = New-Object System.Windows.Forms.Padding(10, 7, 10, 4)
$findBox.Dock = 'Fill'; $findBoxWrap.Controls.Add($findBox); Set-RoundClip $findBoxWrap 12
$findHint = New-Object System.Windows.Forms.Label
$findHint.UseMnemonic = $false; $findHint.AutoSize = $false; $findHint.Dock = 'Bottom'; $findHint.Height = 22; $findHint.TextAlign = 'BottomLeft'
$findHint.ForeColor = $C.Muted; $findHint.Font = New-Font 8.25; $findHint.BackColor = $C.Panel
$findHint.Text = "Enter goes there (it doesn't run anything)  $([char]0x00B7)  Esc closes  $([char]0x00B7)  Ctrl+1-9 tabs"
$findList = New-Object System.Windows.Forms.ListBox
$findList.Dock = 'Fill'; $findList.BorderStyle = 'None'; $findList.DrawMode = 'OwnerDrawFixed'; $findList.ItemHeight = 42
$findList.BackColor = $C.Panel; $findList.ForeColor = $C.Text; $findList.IntegralHeight = $false; $findList.TabStop = $false
$findGap = New-Object System.Windows.Forms.Panel; $findGap.Dock = 'Top'; $findGap.Height = 6; $findGap.BackColor = $C.Panel
$findPanel.Controls.Add($findList); $findPanel.Controls.Add($findGap); $findPanel.Controls.Add($findHint); $findPanel.Controls.Add($findBoxWrap)
$script:FindTitleFont = New-Object System.Drawing.Font('Segoe UI Semibold', [float]10, [System.Drawing.FontStyle]::Regular)
$script:FindWhereFont = New-Object System.Drawing.Font('Segoe UI', [float]8.75, [System.Drawing.FontStyle]::Regular)
$findList.Add_DrawItem({
    param($s, $e)
    if ($e.Index -lt 0 -or $e.Index -ge $script:FindResults.Count) { return }
    $it = $script:FindResults[$e.Index]
    $sel = (($e.State -band [System.Windows.Forms.DrawItemState]::Selected) -ne 0)
    $bg = $(if ($sel) { $C.PanelHi } else { $C.Panel })
    $br = New-Object System.Drawing.SolidBrush($bg); $e.Graphics.FillRectangle($br, $e.Bounds); $br.Dispose()
    $x = $e.Bounds.X + 8
    if (Test-IconFont) {
        $icon = switch ($it.Kind) { 'page' { 'layer-group' } 'app' { $(if ($it.App) { $a = @(@($FamilyApps) + @($FamilyMoreApps) | Where-Object { $_.Name -eq $it.App })[0]; if ($a) { $a.Icon } else { 'layer-group' } }) } default { $(if ($it.Ref -and $it.Ref.Image -and $script:IconMeta.ContainsKey($it.Ref.Image)) { $script:IconMeta[$it.Ref.Image][0] } else { 'circle-chevron-right' }) } }
        $img = Get-Icon $icon $(if ($sel) { $C.Accent } else { $C.Muted }) 16
        if ($img) { $e.Graphics.DrawImage($img, $x, ($e.Bounds.Y + 13), 16, 16) }
        $x += 28
    }
    $w = $e.Bounds.Right - $x - 8
    $flags = [System.Windows.Forms.TextFormatFlags]'Left, Top, SingleLine, EndEllipsis, NoPrefix'
    [System.Windows.Forms.TextRenderer]::DrawText($e.Graphics, "$($it.Title)", $script:FindTitleFont, (New-Object System.Drawing.Rectangle($x, ($e.Bounds.Y + 4), $w, 20)), $C.Text, $flags)
    $where = Get-ToolMatchWhere $it
    if ($it.Desc -and $it.Kind -ne 'page') { $where = "$where  $([char]0x00B7)  $($it.Desc)" }
    [System.Windows.Forms.TextRenderer]::DrawText($e.Graphics, $where, $script:FindWhereFont, (New-Object System.Drawing.Rectangle($x, ($e.Bounds.Y + 22), $w, 18)), $C.Muted, $flags)
})
function Update-FindResults {
    if (-not $script:FindIndex) { $script:FindIndex = @(Get-ToolIndex) }
    $q = $findBox.Text
    $script:FindResults = @(Find-ToolMatches $script:FindIndex $q 8)
    $findList.BeginUpdate(); $findList.Items.Clear()
    foreach ($r in $script:FindResults) { [void]$findList.Items.Add("$($r.Title)") }
    $findList.EndUpdate()
    if ($script:FindResults.Count) { $findList.SelectedIndex = 0 }
    if (-not "$q".Trim()) { $findHint.Text = "Type a tool, setting, page or Hallow app  $([char]0x00B7)  Esc closes  $([char]0x00B7)  Ctrl+1-9 tabs" }
    elseif (-not $script:FindResults.Count) { $findHint.Text = "Nothing called ""$($q.Trim())"" - try fewer or other words" }
    else { $findHint.Text = "Enter goes there (it doesn't run anything)  $([char]0x00B7)  Esc closes  $([char]0x00B7)  Ctrl+1-9 tabs" }
    $rows = [math]::Max(0, $script:FindResults.Count)
    $findPanel.Height = 10 + 34 + 6 + ($rows * $findList.ItemHeight) + 22 + 10 + $(if ($rows) { 2 } else { 0 })
}
function Set-FindPanelPlace {
    $w = [math]::Min(480, $form.ClientSize.Width - $RailWidth - 48)
    $findPanel.Width = $w
    $findPanel.Location = New-Object System.Drawing.Point(($form.ClientSize.Width - $w - 24), 58)
}
function Show-FindPanel([string]$Text = '') {
    $script:FindIndex = $null   # tools can change while the toolkit runs (renamed buttons, new rows)
    Set-FindPanelPlace
    $findBox.Text = $Text; $findBox.SelectionStart = $findBox.Text.Length
    Update-FindResults
    $findPanel.Visible = $true; $findPanel.BringToFront(); $findBox.Focus() | Out-Null
}
function Hide-FindPanel { $findPanel.Visible = $false }
$form.Add_Resize({ if ($findPanel.Visible) { Set-FindPanelPlace } })
$findBox.Add_TextChanged({ Update-FindResults })
$findBox.Add_KeyDown({
    param($s, $e)
    $n = $script:FindResults.Count
    if ($e.KeyCode -eq 'Escape') { $e.SuppressKeyPress = $true; Hide-FindPanel }
    elseif ($e.KeyCode -eq 'Down' -and $n) { $e.SuppressKeyPress = $true; $findList.SelectedIndex = [math]::Min($n - 1, $findList.SelectedIndex + 1) }
    elseif ($e.KeyCode -eq 'Up' -and $n) { $e.SuppressKeyPress = $true; $findList.SelectedIndex = [math]::Max(0, $findList.SelectedIndex - 1) }
    elseif ($e.KeyCode -eq 'Return') { $e.SuppressKeyPress = $true; if ($n -and $findList.SelectedIndex -ge 0) { Invoke-FindResult $script:FindResults[$findList.SelectedIndex] } }
})
$findList.Add_MouseClick({ param($s, $e) $i = $findList.IndexFromPoint($e.Location); if ($i -ge 0 -and $i -lt $script:FindResults.Count) { Invoke-FindResult $script:FindResults[$i] } })
# closes when you click somewhere else
$findBox.Add_LostFocus({ [void]$form.BeginInvoke([Action]{ if (-not $findPanel.ContainsFocus -and -not $env:HALLOW_SNAP) { Hide-FindPanel } }) })

# ---- going there: the page, the tool scrolled into view and ringed in the accent for 1.6 s (never clicked)
$script:FlashControl = $null
$flashTimer = New-Object System.Windows.Forms.Timer
$flashTimer.Interval = 1600
$flashTimer.Add_Tick({ $this.Stop(); $c = $script:FlashControl; $script:FlashControl = $null; if ($c) { $c.Invalidate() } })
$form.Add_FormClosing({ $flashTimer.Stop() })
function Invoke-FindResult($Item) {
    Hide-FindPanel
    if (-not $Item) { return }
    Show-Page $Item.Page
    $target = $Item.Ref
    if ($Item.Kind -eq 'app' -and $Item.App) {
        if ($script:FamilyCards -and $script:FamilyCards.Contains($Item.App)) { $target = $script:FamilyCards[$Item.App].Main }
        elseif ($script:FamilyRows) {
            if ($script:FamilyMoreFilter -ne 'all' -and -not @($script:FamilyRows | Where-Object { $_.App -eq $Item.App }).Count) { $script:FamilyMoreFilter = 'all'; Update-FamilyMoreRows }
            $r = @($script:FamilyRows | Where-Object { $_.App -eq $Item.App })[0]
            if ($r) { $target = $r.Main }
        }
    }
    $flow = $script:PageFlows[$Item.Page]
    if ($target -and $flow) {
        $top1 = $target; while ($top1.Parent -and $top1.Parent -ne $flow) { $top1 = $top1.Parent }
        if ($top1.Parent -eq $flow) { $flow.ScrollControlIntoView($top1) }
        $old = $script:FlashControl; $script:FlashControl = $target; if ($old) { $old.Invalidate() }
        $target.Invalidate(); $target.Focus() | Out-Null
        $flashTimer.Stop(); if (-not $env:HALLOW_SNAP) { $flashTimer.Start() }
        Log ("Find: {0} ({1}) - ringed for a moment; click it to use it." -f $Item.Title, ((Get-ToolMatchWhere $Item) -replace [string][char]0x203A, '>'))
    } elseif ($Item.Kind -eq 'page') { Log "Showing the $($Item.Page) tab." }
}

# ---- keyboard: Ctrl+F / Ctrl+K find, Ctrl+1..9 and Ctrl+PageDown / PageUp switch tabs
$form.KeyPreview = $true
$form.Add_KeyDown({
    param($s, $e)
    if (-not $e.Control -or $e.Alt) { return }
    if ($e.KeyCode -eq 'F' -or $e.KeyCode -eq 'K') { $e.SuppressKeyPress = $true; $e.Handled = $true; Show-FindPanel; return }
    $names = @($navButtons | ForEach-Object { "$($_.Tag)" })
    $i = Get-TabShortcutIndex "$($e.KeyCode)" $true $e.Shift ([array]::IndexOf($names, $script:CurrentPage)) $names.Count
    if ($i -ge 0) { $e.SuppressKeyPress = $true; $e.Handled = $true; Hide-FindPanel; Show-Page $names[$i] }
})
