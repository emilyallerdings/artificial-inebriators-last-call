# Shared by the release scripts and Play.bat. Dot-source it: . "$PSScriptRoot\common.ps1"
$ProjectRoot = (Resolve-Path "$PSScriptRoot\..\..").Path
$GodotExe = $env:GODOT
if (-not $GodotExe) {
	$name = "Godot_v4.7.2-stable_win64_console.exe"
	$GodotExe = @("C:\Programs\Godot_v4.7.2-stable_win64.exe\$name", "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\$name") | Where-Object { Test-Path $_ } | Select-Object -First 1
	if (-not $GodotExe) { $c = Get-Command $name, godot -ErrorAction SilentlyContinue | Select-Object -First 1; if ($c) { $GodotExe = $c.Source } }
}
function Fail([string]$why) { Write-Host "FAIL: $why" -ForegroundColor Red; exit 1 }

# Runs Godot in this project without a window. Returns @{ Code; Output; Bad }: Bad holds the lines that mean trouble.
function Invoke-Godot([string[]]$GodotArgs) {
	if (-not $GodotExe -or -not (Test-Path $GodotExe)) { Fail "Godot 4.7.2 wasn't found. Set the environment variable GODOT to its path." }
	$i = New-Object Diagnostics.ProcessStartInfo
	$i.FileName = $GodotExe
	$i.Arguments = (@("--headless", "--path", $ProjectRoot) + $GodotArgs | ForEach-Object { if ($_ -match '\s') { "`"$_`"" } else { $_ } }) -join ' '
	$i.WorkingDirectory = $ProjectRoot
	$i.RedirectStandardOutput = $true; $i.RedirectStandardError = $true; $i.UseShellExecute = $false
	$i.StandardOutputEncoding = [Text.Encoding]::UTF8; $i.StandardErrorEncoding = [Text.Encoding]::UTF8
	$p = [Diagnostics.Process]::Start($i)
	$out = $p.StandardOutput.ReadToEndAsync(); $err = $p.StandardError.ReadToEndAsync()
	$p.WaitForExit()
	$text = $out.Result + $err.Result
	$lines = $text -split "`r?`n"
	return @{ Code = $p.ExitCode; Output = $lines; Bad = @($lines | Where-Object { $_ -cmatch 'SCRIPT ERROR|^\s*ERROR:|Parse Error|Failed to load' }) }
}

# The repository's name: the parameter of the script that uses this, or the one the game itself looks at.
function Get-Repo([string]$Given = "") {
	if ($Given) { return $Given }
	$source = [IO.File]::ReadAllText((Join-Path $ProjectRoot "src\update\update_config.gd"))
	return [regex]::Match($source, '(?m)^const REPO := "([^"]+)"').Groups[1].Value
}
# Every build on GitHub, unfinished ones included.
function Get-Builds([string]$Repo) {
	$json = & gh api "repos/$Repo/releases?per_page=100"
	if ($LASTEXITCODE -ne 0) { throw "gh couldn't list the releases of $Repo" }
	foreach ($r in (($json -join "`n") | ConvertFrom-Json)) {
		if ($r.tag_name -match '^build-(\d{1,9})$') {
			[pscustomobject]@{ Number = [int]$Matches[1]; Tag = $r.tag_name; Draft = $r.draft; Commit = $r.target_commitish; Id = $r.id }
		}
	}
}
