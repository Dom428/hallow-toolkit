<#
  Hallow Toolkit - Find a tool (v5.22): the words you type matched against every tool, page and Hallow app.
  No window code (the search box is in HallowSearchPage.ps1). Dot-sourced by HallowCore.ps1.
  An item: Title, Desc, Page, Section, Kind ('tool' | 'page' | 'app'), App (Hallow app name, for 'app'), Ref (the control).
  Finding never clicks anything: picking a result only shows the page and points at the tool.
#>

# lower case, punctuation as spaces ("Wi-Fi" finds "wifi" too: the joined form is added)
function ConvertTo-SearchText([string]$Text) {
    $t = "$Text".ToLowerInvariant()
    $plain = ($t -replace '[^\p{L}\p{N}]+', ' ').Trim()
    $joined = ($t -replace '[^\p{L}\p{N}\s]+', '')
    if ($joined -ne $plain) { "$plain $joined" } else { $plain }
}
# Items whose words hold every word of the query, best first: the title as typed, then a title starting with it, a title word
# starting with it, the title containing it, then matches in the page / section / description. Pages and apps rank just
# above tools with the same score. Ties: shorter title, then A-Z. At most $Max.
function Find-ToolMatches($Items, [string]$Query, [int]$Max = 8) {
    $q = (ConvertTo-SearchText $Query).Trim()
    if (-not $q) { return @() }
    $words = @($q -split '\s+' | Where-Object { $_ } | Select-Object -Unique)
    $first = ("$Query".ToLowerInvariant() -replace '[^\p{L}\p{N}\s]+', ' ' -replace '\s+', ' ').Trim()
    $scored = foreach ($it in @($Items)) {
        if (-not $it -or -not $it.Title) { continue }
        $title = ConvertTo-SearchText $it.Title
        $hay = " $title $(ConvertTo-SearchText $it.Desc) $(ConvertTo-SearchText $it.Page) $(ConvertTo-SearchText $it.Section) $(ConvertTo-SearchText $it.Keywords) "
        $ok = $true
        foreach ($w in $words) { if ($hay.IndexOf(" $w") -lt 0) { $ok = $false; break } }   # every word starts a word somewhere
        if (-not $ok) { continue }
        $t1 = ("$($it.Title)".ToLowerInvariant() -replace '[^\p{L}\p{N}\s]+', ' ' -replace '\s+', ' ').Trim()
        $score = 10
        if ($t1 -eq $first) { $score = 200 }
        elseif ($t1.StartsWith($first)) { $score = 150 }
        elseif ((" $title").Contains(" $first")) { $score = 100 }
        elseif ($title.Contains($words[0])) { $score = 60 }
        elseif ((" $(ConvertTo-SearchText $it.Page) $(ConvertTo-SearchText $it.Section) ").Contains(" $($words[0])")) { $score = 30 }
        if ($it.Kind -eq 'page' -or $it.Kind -eq 'app') { $score += 5 }
        [pscustomobject]@{ Item = $it; Score = $score; Len = "$($it.Title)".Length; Title = "$($it.Title)" }
    }
    @(@($scored) | Sort-Object @{ Expression = 'Score'; Descending = $true }, Len, Title | Select-Object -First $Max | ForEach-Object { $_.Item })
}
# where a result lives, for its second line: "Gaming > Before you play" ("Hallow tab" for a page itself)
function Get-ToolMatchWhere($Item) {
    if ($Item.Kind -eq 'page') { return "$($Item.Page) tab" }
    $sec = "$($Item.Section)".Trim()   # as the page writes it (shown in capitals there)
    if ($sec) { "$($Item.Page) $([char]0x203A) $sec" } else { "$($Item.Page)" }
}
# v5.22 keyboard: Ctrl+1..9 = that tab, Ctrl+PageDown / PageUp = next / previous (wraps). Returns the page index or -1.
function Get-TabShortcutIndex([string]$Key, [bool]$Ctrl, [bool]$Shift, [int]$Current, [int]$Count) {
    if (-not $Ctrl -or $Count -le 0) { return -1 }
    if ($Key -match '^D([1-9])$' -or $Key -match '^NumPad([1-9])$') { $n = [int]$Matches[1] - 1; if ($n -lt $Count) { return $n } else { return -1 } }
    if ($Key -eq 'Next' -or $Key -eq 'PageDown') { return (($Current + 1) % $Count) }
    if ($Key -eq 'Prior' -or $Key -eq 'PageUp') { return (($Current - 1 + $Count) % $Count) }
    -1
}
