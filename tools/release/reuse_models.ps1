# After the import: takes the prepared models from the last release wherever their sources are still the same, so that
# players only download what really changed (why: reuse_models.gd). Needs `gh`, signed in. If anything goes wrong here, the
# build goes on with its own models: right as well, only a bigger update.
# Usage: powershell -ExecutionPolicy Bypass -File tools/release/reuse_models.ps1 [-From folder with a release]
param([string]$Repo = "", [string]$From = "")
. "$PSScriptRoot\common.ps1"
$Repo = Get-Repo $Repo
$work = Join-Path ([IO.Path]::GetTempPath()) "lc_reuse_$PID"
try {
	New-Item -ItemType Directory -Force $work | Out-Null
	if (-not $From) {
		$last = @(Get-Builds $Repo | Where-Object { -not $_.Draft } | Sort-Object Number)[-1]
		if (-not $last) { throw "there is no release yet" }
		& gh release download $last.Tag -R $Repo -D $work -p manifest.json -p LastCall.pck
		if ($LASTEXITCODE -ne 0) { throw "couldn't download $($last.Tag)" }
		$From = $work
	}
	$m = [IO.File]::ReadAllText((Join-Path $From "manifest.json")) | ConvertFrom-Json
	if ($m.commit -notmatch '^[0-9a-f]{40}$') { throw "the last release doesn't say which commit it is" }
	Push-Location $ProjectRoot
	try {
		# Only names are compared, so the files themselves are never fetched. (Your own PC has it already.)
		$global:LASTEXITCODE = 0
		if (@(& git rev-list --all) -notcontains $m.commit) { & git fetch --quiet --depth 1 --filter=blob:none "https://github.com/$Repo.git" $m.commit }
		if ($LASTEXITCODE -ne 0) { throw "couldn't fetch commit $($m.commit)" }
		& git diff --name-only --no-renames -z "--output=$work\changed" $m.commit HEAD
		if ($LASTEXITCODE -ne 0) { throw "couldn't compare with commit $($m.commit)" }
	} finally { Pop-Location }
	$r = Invoke-Godot @("-s", "res://tools/release/reuse_models.gd", "--", (Join-Path $From "LastCall.pck"), "$work\changed")
	$r.Output | Where-Object { $_ -cmatch '^(PASS|FAIL|Another)|ERROR' } | ForEach-Object { Write-Host $_ }
	if ($r.Code -ne 0) { throw "reuse_models.gd ended with code $($r.Code)" }
} catch {
	Write-Host "WARNING: the models are the newly imported ones, so this update is a big one: $($_.Exception.Message)" -ForegroundColor Yellow
} finally {
	Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
}
exit 0
