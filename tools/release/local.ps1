# Builds the newest version on this PC and puts it on the Releases page, instead of waiting for GitHub to do it. Upload-Build.bat starts this.
# Only what is on GitHub's main goes out: with anything unsaved in the folder or not pushed it stops, and also if something changes while it builds.
# Usage: powershell -ExecutionPolicy Bypass -File tools/release/local.ps1 [-Try]     -Try: everything but the uploading, whatever state the folder is in
param([switch]$Try)
. "$PSScriptRoot\common.ps1"
$Repo = Get-Repo
$clock = [Diagnostics.Stopwatch]::StartNew()
function Step([string]$what) { Write-Host ("`n[{0:mm\:ss}] {1}" -f $clock.Elapsed, $what) -ForegroundColor Cyan }
function Part([string]$script, [string[]]$with = @()) {
	& powershell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\$script" @with | Out-Host
	if ($LASTEXITCODE -ne 0) { Fail "$script didn't work, see above. Nothing was uploaded." }
}
# Why this folder isn't exactly what is on GitHub; empty if it is.
function Get-Difference {
	$changed = @(& git status --porcelain)
	if ($LASTEXITCODE -ne 0) { return "git doesn't work in this folder" }
	if ($changed.Count -gt 0) { return "these files aren't committed:`n  " + (($changed | Select-Object -First 15) -join "`n  ") }
	if ((& git rev-parse HEAD) -ne (& git rev-parse origin/main)) { return "this folder and main on GitHub aren't the same. Push or pull first." }
	return ""
}

Set-Location $ProjectRoot
Step "Looking at what is there"
& gh auth status --hostname github.com *> $null
if ($LASTEXITCODE -ne 0) { Fail "the GitHub login doesn't work. Run: gh auth login -h github.com" }
& git fetch --quiet origin main
if ($LASTEXITCODE -ne 0) { Fail "couldn't reach GitHub" }
$commit = & git rev-parse HEAD
$why = Get-Difference
if ($why -and -not $Try) { Fail $why }
$last = @(Get-Builds $Repo | Where-Object { -not $_.Draft } | Sort-Object Number)[-1]
if (-not $Try) {
	if ($last -and $last.Commit -eq $commit) { Write-Host "Build $($last.Number) is already this version. Nothing to do." -ForegroundColor Green; exit 0 }
	# Or the same version comes out twice. If this fails later: Actions, that run, "Re-run all jobs".
	$runs = @((& gh api "repos/$Repo/actions/runs?head_sha=$commit&per_page=20" --jq '.workflow_runs[] | select(.status != \"completed\") | .id'))
	if ($LASTEXITCODE -ne 0) { Fail "couldn't ask GitHub what it is building" }
	foreach ($id in $runs) {
		Write-Host "GitHub is building this version as well: stopping it there."
		& gh run cancel $id --repo $Repo
		if ($LASTEXITCODE -ne 0) { Fail "couldn't stop it. Wait for that build instead, or try again." }
		& gh run watch $id --repo $Repo *> $null
	}
	$last = @(Get-Builds $Repo | Where-Object { -not $_.Draft } | Sort-Object Number)[-1]
	if ($last -and $last.Commit -eq $commit) { Write-Host "GitHub was faster: build $($last.Number) is this version." -ForegroundColor Green; exit 0 }
}
$n = [int](& "$PSScriptRoot\number.ps1" -Repo $Repo)
if ($n -lt 1) { Fail "couldn't find out the next build number" }

Step "Build $n`: preparing what is new"
Part "import.ps1"
Step "Keeping unchanged models"
Part "reuse_models.ps1"
Step "Building it and starting it once"
$out = Join-Path $ProjectRoot "bin\release"
Part "build.ps1" @("-Build", "$n", "-Commit", $commit, "-Out", $out)
if ($Try) { Step "Done. It is in $out, and nothing was uploaded."; exit 0 }

& git fetch --quiet origin main
if ((& git rev-parse HEAD) -ne $commit) { Fail "a commit was made meanwhile. Nothing was uploaded; start it again." }
$why = Get-Difference
if ($why) { Fail "something changed while it was building, so it may be half in it. Nothing was uploaded.`n$why" }
Step "Uploading"
Part "publish.ps1" @("-Dir", $out, "-Repo", $Repo)
Step "Build $n is out."
