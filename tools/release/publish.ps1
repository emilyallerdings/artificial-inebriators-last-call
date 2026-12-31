# Puts a finished build (tools/release/build.ps1) on GitHub as release build-N and deletes all but the newest few.
# Friends' games see it only once every file is there: it stays a draft until then.
# Usage: powershell -ExecutionPolicy Bypass -File tools/release/publish.ps1 -Dir bin\release [-Keep 3]
param([Parameter(Mandatory = $true)][string]$Dir, [string]$Repo = "", [int]$Keep = 3, [switch]$DryRun)
. "$PSScriptRoot\common.ps1"
$Repo = Get-Repo $Repo
$Dir = (Resolve-Path $Dir).Path
$m = [IO.File]::ReadAllText((Join-Path $Dir "manifest.json")) | ConvertFrom-Json
$tag = "build-$($m.build)"
$builds = @(Get-Builds $Repo)
$live = @($builds | Where-Object { -not $_.Draft } | Sort-Object Number)
if ($live.Count -gt 0) {
	$last = $live[-1]
	if ($m.build -le $last.Number) { Write-Host "FAIL: build $($last.Number) is already out" -ForegroundColor Red; exit 1 }
	# An old run started again by hand must not put old content in front of newer.
	$rel = & gh api "repos/$Repo/compare/$($last.Commit)...$($m.commit)" --jq .status
	if ($LASTEXITCODE -eq 0 -and $rel -eq "behind") { Write-Host "SKIPPED: $tag is older than what friends already have ($($last.Tag))"; exit 0 }
}
# GitHub turns spaces and folders in names into something else; the manifest expects these exact names.
$upload = @()
foreach ($f in $m.files) {
	$src = Join-Path $Dir $f.path
	if ((Get-Item $src).Length -ne $f.size) { Write-Host "FAIL: $($f.path) changed since the manifest was made" -ForegroundColor Red; exit 1 }
	if ([IO.Path]::GetFileName($src) -ne $f.asset) { $dst = Join-Path $Dir $f.asset; Copy-Item $src $dst; $src = $dst }
	$upload += $src
}
$upload += Join-Path $Dir "Install-LastCall.bat"
$upload += Join-Path $Dir "manifest.json"
$notes = Join-Path ([IO.Path]::GetTempPath()) "lc_notes_$PID.txt"
$subject = & gh api "repos/$Repo/commits/$($m.commit)" --jq .commit.message
# What somebody new sees first. The link always leads to the newest installer.
$how = @"
## [Download the installer](https://github.com/$Repo/releases/latest/download/Install-LastCall.bat)

**First time?** You only need that one file (Windows 10 or 11):
1. Double-click it. If Windows warns you, press *More info*, then *Run anyway*.
2. Press Enter for the suggested folder, or type another one.
3. It downloads the newest build (about $([Math]::Round((($m.files | Measure-Object size -Sum).Sum) / 1GB, 1)) GB) into that folder, puts a shortcut on your desktop and starts the game.

If the download stops, run it again: it carries on where it was. You don't need the other files below.

**Already have the game?** It updates itself when you start it.
"@ -replace "`r", ""
[IO.File]::WriteAllText($notes, ($how + "`n`n---`n" + ($subject -join "`n")), (New-Object Text.UTF8Encoding($false)))
if ($DryRun) { Write-Host "would publish $tag for $($m.commit) with:"; $upload | ForEach-Object { Write-Host "  $_" }; exit 0 }
function Remove-Build($b) {
	# Only ever our own build-N releases. By id for drafts, which have no tag yet.
	& gh api -X DELETE "repos/$Repo/releases/$($b.Id)" --silent
	if (-not $b.Draft) { & gh api -X DELETE "repos/$Repo/git/refs/tags/$($b.Tag)" --silent }
	Write-Host "deleted $($b.Tag)$(if ($b.Draft) { ' (unfinished)' })"
}
# Unfinished uploads of cancelled runs.
$builds | Where-Object { $_.Draft } | ForEach-Object { Remove-Build $_ }
& gh release create $tag --repo $Repo --draft --target $m.commit --title "Build $($m.build)" --notes-file $notes
if ($LASTEXITCODE -ne 0) { Write-Host "FAIL: couldn't create the release" -ForegroundColor Red; exit 1 }
foreach ($f in $upload) {
	$ok = $false
	for ($i = 1; $i -le 3 -and -not $ok; $i++) {
		& gh release upload $tag $f --repo $Repo --clobber
		$ok = $LASTEXITCODE -eq 0
		if (-not $ok) { Start-Sleep -Seconds (10 * $i) }
	}
	if (-not $ok) { Write-Host "FAIL: couldn't upload $f. The release stays an invisible draft." -ForegroundColor Red; exit 1 }
}
& gh release edit $tag --repo $Repo --draft=false --latest
if ($LASTEXITCODE -ne 0) { Write-Host "FAIL: couldn't publish the draft" -ForegroundColor Red; exit 1 }
Write-Host "PASS: $tag is out" -ForegroundColor Green
$old = @($live | Sort-Object Number -Descending | Select-Object -Skip ([Math]::Max($Keep, 1) - 1))
$old | ForEach-Object { Remove-Build $_ }
exit 0
