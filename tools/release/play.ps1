# What Play.bat runs: updates a git clone (only when that needs no merging; local changes are never touched), imports what
# changed, starts the game.  -NoStart: everything but the last part.
param([switch]$NoStart)
. "$PSScriptRoot\common.ps1"
$now = ""
if ((Get-Command git -ErrorAction SilentlyContinue) -and (Test-Path (Join-Path $ProjectRoot ".git"))) {
	Write-Host "Looking for updates..."
	& git -C $ProjectRoot -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=15 pull --ff-only --no-rebase --no-autostash
	if ($LASTEXITCODE -ne 0) { Write-Host "Not updated (see above): offline, or this copy has changes of its own. Starting it as it is." -ForegroundColor Yellow }
	$now = & git -C $ProjectRoot rev-parse HEAD
} else { Write-Host "Git isn't installed or this isn't a git clone, so it can't update itself." -ForegroundColor Yellow }
# What was imported last: also right after an import that was interrupted, or a pull done by hand.
$stamp = Join-Path $ProjectRoot ".godot\play_imported.txt"
$done = if (Test-Path $stamp) { [IO.File]::ReadAllText($stamp) } else { "" }
if (-not $done -or $done -ne $now) {
	Write-Host "Preparing the new files. The first time takes several minutes..."
	& powershell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\import.ps1" -Quiet
	if ($LASTEXITCODE -ne 0) { Write-Host "Godot reported problems while importing; starting anyway." -ForegroundColor Yellow }
	elseif ($now) { [IO.File]::WriteAllText($stamp, $now) }
}
if ($NoStart) { exit 0 }
if (-not $GodotExe) { Fail "Godot 4.7.2 wasn't found. Set the environment variable GODOT to its path." }
Start-Process ($GodotExe -replace '_console\.exe$', '.exe') -ArgumentList @("--path", "`"$ProjectRoot`"")
exit 0
