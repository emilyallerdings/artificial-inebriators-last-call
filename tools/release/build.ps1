# Builds a release into a folder: the game with its build number, the Steam libraries, manifest.json, and the install file
# for friends. Then starts it once to check it.
# Usage: powershell -ExecutionPolicy Bypass -File tools/release/build.ps1 -Build 14 [-Commit sha] [-Out bin\release]
#        [-Step export|manifest|smoke]   only that part (all of them, in this order, make a release)
param([Parameter(Mandatory = $true)][int]$Build, [string]$Commit = "", [string]$Out = "", [string]$Step = "")
. "$PSScriptRoot\common.ps1"
if ($Build -lt 1) { Fail "build numbers start at 1" }
if ($Commit -notmatch '^[0-9a-f]{0,40}$') { Fail "not a commit: $Commit" }
if (-not $Out) { $Out = Join-Path $ProjectRoot "bin\release" }
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path
$utf8 = New-Object Text.UTF8Encoding($false)

function Export-Game {
	foreach ($f in "win64\steam_api64.dll", "win64\libgodotsteam.windows.template_release.x86_64.dll") {
		if (-not (Test-Path (Join-Path $ProjectRoot "addons\godotsteam\$f"))) { Fail "addons\godotsteam\$f is missing: without it friends can't play together" }
	}
	# A failed export must not pass because of an older one lying there, nor use old converted files.
	Get-ChildItem $Out -File | Where-Object { $_.Extension -in ".exe", ".pck", ".dll", ".json", ".tmp", ".bat" } | Remove-Item
	$cache = Join-Path $ProjectRoot ".godot\exported"
	if (Test-Path $cache) { Remove-Item -Recurse -Force $cache }
	# Two project files are changed for the export only, and put back after it.
	$settings = Join-Path $ProjectRoot "project.godot"
	$presets = Join-Path $ProjectRoot "export_presets.cfg"
	$settingsWas = [IO.File]::ReadAllBytes($settings)
	$presetsWas = if (Test-Path $presets) { [IO.File]::ReadAllBytes($presets) } else { $null }
	try {
		$text = [IO.File]::ReadAllText($settings)
		$add = "`n[last_call]`n`nbuild_number=$Build`n"
		if ($text -notmatch '(?m)^Updater=') { $add += "`n[autoload]`n`nUpdater=`"*res://src/update/updater.gd`"`n" }
		[IO.File]::AppendAllText($settings, $add, $utf8)
		$from = if ($presetsWas) { $presets } else { "$PSScriptRoot\export_presets.cfg" }
		[IO.File]::WriteAllText($presets, (Set-Presets ([IO.File]::ReadAllText($from))), $utf8)
		$r = Invoke-Godot @("--export-release", "Windows Desktop", (Join-Path $Out "LastCall.exe"))
	} finally {
		[IO.File]::WriteAllBytes($settings, $settingsWas)
		if ($presetsWas) { [IO.File]::WriteAllBytes($presets, $presetsWas) } else { Remove-Item $presets -ErrorAction SilentlyContinue }
	}
	$r.Bad | Select-Object -Unique -First 30 | ForEach-Object { Write-Host "  $_" }
	if ($r.Code -ne 0) { Fail "Godot's export ended with code $($r.Code)" }
	foreach ($f in "LastCall.exe", "LastCall.pck", "steam_api64.dll", "libgodotsteam.windows.template_release.x86_64.dll") {
		if (-not (Test-Path (Join-Path $Out $f))) { Fail "the export has no $f" }
	}
	$install = [IO.File]::ReadAllText("$PSScriptRoot\Install-LastCall.bat").Replace("@REPO@", (Get-Repo))
	[IO.File]::WriteAllText((Join-Path $Out "Install-LastCall.bat"), ($install -replace "`r?`n", "`r`n"), $utf8)
	Write-Host "PASS: exported build $Build to $Out" -ForegroundColor Green
}

# What the updater needs, whatever else the project's own presets say: a separate .pck, the installer script inside it,
# and nothing that isn't part of the game.
function Set-Presets([string]$text) {
	$parts = [regex]::Split($text, '(?m)^(?=\[preset\.\d+\]\s*$)')
	$found = $false
	for ($i = 0; $i -lt $parts.Count; $i++) {
		if ($parts[$i] -notmatch '(?m)^name="Windows Desktop"') { continue }
		$found = $true
		$p = $parts[$i]
		$p = Add-Filter $p "include_filter" @("src/update/*.ps1")
		$p = Add-Filter $p "exclude_filter" @("src_art/*", "docs/*", "tests/*", "tools/*", "bin/*", "addons/godotsteam/editor/*")
		$p = [regex]::Replace($p, '(?m)^binary_format/embed_pck=.*$', 'binary_format/embed_pck=false')
		if ($p -notmatch '(?m)^binary_format/embed_pck=') { $p = [regex]::Replace($p, '(?m)^(\[preset\.\d+\.options\])\s*$', "`$1`n`nbinary_format/embed_pck=false") }
		$parts[$i] = $p
	}
	if (-not $found) { throw "export_presets.cfg has no preset named `"Windows Desktop`"" }
	return $parts -join ""
}
function Add-Filter([string]$p, [string]$key, [string[]]$want) {
	$m = [regex]::Match($p, "(?m)^$key=`"([^`"]*)`"")
	if (-not $m.Success) { return [regex]::Replace($p, '(?m)^(name=.*)$', "`$1`n$key=`"$($want -join ', ')`"") }
	$all = @($m.Groups[1].Value -split '\s*,\s*' | Where-Object { $_ }) + $want | Select-Object -Unique
	return $p.Remove($m.Index, $m.Length).Insert($m.Index, "$key=`"$($all -join ', ')`"")
}

if ($Step -in "", "export") { Export-Game }
if ($Step -in "", "manifest") {
	$r = Invoke-Godot @("-s", "res://tools/release/make_manifest.gd", "--", $Out, "$Build", $(if ($Commit) { $Commit } else { "0" }))
	$r.Output | Where-Object { $_ -match "^  \S|FAIL|PASS|ERROR" } | ForEach-Object { Write-Host $_ }
	if ($r.Code -ne 0) { exit 1 }
}
if ($Step -in "", "smoke") {
	& powershell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\smoke.ps1" -Dir $Out -Build $Build
	exit $LASTEXITCODE
}
exit 0
