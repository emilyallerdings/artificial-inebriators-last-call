# Starts a built game the way a friend would have it (its own folder, no project around it), without a window, and
# checks that the main menu comes up, that it is the expected build, that the fighters and maps are in it, and that
# the Steam library loads and is set to Spacewar (app 480): online play through Steam needs all of that.
# Usage: powershell -ExecutionPolicy Bypass -File tools/release/smoke.ps1 -Dir bin\release -Build 14
param([Parameter(Mandatory = $true)][string]$Dir, [Parameter(Mandatory = $true)][int]$Build, [int]$Seconds = 180)
$Dir = (Resolve-Path $Dir).Path
$appdata = Join-Path ([IO.Path]::GetTempPath()) "lc_smoke_$PID"
New-Item -ItemType Directory -Force $appdata | Out-Null
$i = New-Object Diagnostics.ProcessStartInfo
$i.FileName = Join-Path $Dir "LastCall.exe"
$i.Arguments = "--headless -- --smoke"
$i.WorkingDirectory = $Dir
$i.UseShellExecute = $false
$i.RedirectStandardOutput = $true
$i.RedirectStandardError = $true
# Its own settings folder: nothing of this computer's real game is read or changed.
$i.EnvironmentVariables["APPDATA"] = $appdata
foreach ($n in @("SteamAppId", "SteamGameId")) { $i.EnvironmentVariables.Remove($n) }
$p = [Diagnostics.Process]::Start($i)
$out = $p.StandardOutput.ReadToEndAsync(); $err = $p.StandardError.ReadToEndAsync()
$until = (Get-Date).AddSeconds($Seconds)
$file = $null
while ((Get-Date) -lt $until -and -not $p.HasExited -and -not $file) {
	Start-Sleep -Milliseconds 300
	$file = Get-ChildItem $appdata -Recurse -Filter healthy.json -ErrorAction SilentlyContinue | Select-Object -First 1
}
$early = $p.HasExited
if (-not $early) { Start-Sleep -Seconds 2; $early = $p.HasExited }
if (-not $p.HasExited) { $p.Kill(); $p.WaitForExit() }
$log = $out.Result + $err.Result
$bad = @($log -split "`r?`n" | Where-Object { $_ -match "SCRIPT ERROR|Parse Error|Failed to load|Can't open dynamic library|Can't open GDExtension" })
$problems = @()
if ($file) {
	$h = [IO.File]::ReadAllText($file.FullName) | ConvertFrom-Json
	Write-Host "  build $($h.build), Steam library $($h.steam), Steam app $($h.steam_app_id), $($h.fighters) fighters, $($h.maps) maps"
	if ($h.build -ne $Build) { $problems += "it says it is build $($h.build), not $Build" }
	if (-not $h.steam) { $problems += "the Steam library didn't load (libgodotsteam / steam_api64.dll)" }
	if ($h.steam_app_id -ne 480) { $problems += "the Steam app id is $($h.steam_app_id), not 480 (Spacewar)" }
	if ($h.fighters -lt 1 -or $h.maps -lt 1) { $problems += "fighters or maps are missing" }
	if (@($h.broken).Count -gt 0) { $problems += "$(@($h.broken).Count) things are missing or don't load: $(@($h.broken | Select-Object -First 12) -join ', ')" }
	if ($early) { $problems += "it closed by itself with code $($p.ExitCode)" }
} else { $problems += "the first screen never came up" + $(if ($early) { " (the game closed with code $($p.ExitCode))" } else { " within $Seconds seconds" }) }
$problems += $bad | Select-Object -First 10
Remove-Item -Recurse -Force $appdata -ErrorAction SilentlyContinue
if ($problems.Count -gt 0) {
	Write-Host "FAIL: the build doesn't run properly:" -ForegroundColor Red
	$problems | ForEach-Object { Write-Host "  $_" }
	if (-not $file) { ($log -split "`r?`n") | Select-Object -Last 30 | ForEach-Object { Write-Host "  | $_" } }
	exit 1
}
Write-Host "PASS: build $Build starts" -ForegroundColor Green
exit 0
