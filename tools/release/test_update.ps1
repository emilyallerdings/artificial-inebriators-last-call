# Tries updating for real on this computer: installs build -Old, lets a pretend GitHub offer build -New, and checks
# that the game updates and restarts itself, refuses a damaged download, and goes back when the new build doesn't
# start, and just plays without a network. No window opens and this computer's real game settings aren't touched.
# Usage: powershell -ExecutionPolicy Bypass -File tools/release/test_update.ps1 -Old bin\r1 -New bin\r2 -Python <python.exe>
#        [-Only "1,2"]   some of the five parts; each takes about a minute
param([Parameter(Mandatory = $true)][string]$Old, [Parameter(Mandatory = $true)][string]$New, [Parameter(Mandatory = $true)][string]$Python, [int]$Port = 28461, [string]$Only = "1,2,3,4,5")
$parts = $Only.Split(",")
. "$PSScriptRoot\common.ps1"
$ErrorActionPreference = "Stop" # A part that breaks off must not count as passed.
$Old = (Resolve-Path $Old).Path; $New = (Resolve-Path $New).Path
$oldM = [IO.File]::ReadAllText("$Old\manifest.json") | ConvertFrom-Json
$newM = [IO.File]::ReadAllText("$New\manifest.json") | ConvertFrom-Json
$work = Join-Path ([IO.Path]::GetTempPath()) "lc_update_$PID"
New-Item -ItemType Directory -Force $work | Out-Null
$token = "test_token_0123456789abcdef"
$script:failed = 0
$script:checked = 0
function Check([bool]$ok, [string]$what) { $script:checked++; Write-Host ("  {0} {1}" -f $(if ($ok) { "ok  " } else { "FAIL" }), $what); if (-not $ok) { $script:failed++ } }
function Hash([string]$p) { if (Test-Path -LiteralPath $p) { (Get-FileHash -LiteralPath $p).Hash.ToLower() } else { "" } }
# A build whose files arrive fine but which ends with an error before its menu.
$dud = Join-Path $work "dud"
New-Item -ItemType Directory -Force $dud | Out-Null
foreach ($f in $newM.files) { if ($f.path -notlike "*.pck") { Copy-Item "$New\$($f.path)" $dud } }
[IO.File]::WriteAllText("$work\dud.gd", "extends SceneTree`nfunc _init() -> void:`n`tvar p := PCKPacker.new()`n`tp.pck_start(OS.get_cmdline_user_args()[0])`n`tp.add_file(`"res://project.godot`", OS.get_cmdline_user_args()[1])`n`tp.add_file(`"res://m.gd`", OS.get_cmdline_user_args()[2])`n`tp.add_file(`"res://m.tscn`", OS.get_cmdline_user_args()[3])`n`tp.flush()`n`tquit()`n")
[IO.File]::WriteAllText("$work\dud.godot", "config_version=5`n[application]`nconfig/name=`"dud`"`nrun/main_scene=`"res://m.tscn`"`n")
[IO.File]::WriteAllText("$work\m.gd", "extends Node`nfunc _ready() -> void:`n`tget_tree().quit(3)`n")
[IO.File]::WriteAllText("$work\m.tscn", "[gd_scene load_steps=2 format=3]`n[ext_resource type=`"Script`" path=`"res://m.gd`" id=`"1`"]`n[node name=`"M`" type=`"Node`"]`nscript = ExtResource(`"1`")`n")
[void](Invoke-Godot @("-s", "$work\dud.gd", "--", "$dud\LastCall.pck", "$work\dud.godot", "$work\m.gd", "$work\m.tscn"))
$r = Invoke-Godot @("-s", "res://tools/release/make_manifest.gd", "--", $dud, "$($newM.build + 1)", $newM.commit)
if ($r.Code -ne 0) { Write-Host $r.Output; exit 1 }

function Start-Server([string[]]$dirs) {
	$script:serverLog = Join-Path $work "server_$(Get-Random).jsonl"
	$i = New-Object Diagnostics.ProcessStartInfo
	$i.FileName = $Python; $i.UseShellExecute = $false; $i.RedirectStandardOutput = $true
	$i.Arguments = (@("-X", "utf8", "$PSScriptRoot\test_server.py", $Port, $token, $script:serverLog) + $dirs | ForEach-Object { "`"$_`"" }) -join ' '
	$s = [Diagnostics.Process]::Start($i)
	if ($s.StandardOutput.ReadLine() -ne "ready") { throw "the test server didn't start" }
	return $s
}
function Get-Log {
	if (-not (Test-Path $script:serverLog)) { return }
	# The server may be writing to it.
	$f = New-Object IO.FileStream($script:serverLog, "Open", "Read", "ReadWrite")
	$text = (New-Object IO.StreamReader($f)).ReadToEnd()
	$f.Close()
	$text -split "`n" | Where-Object { $_.EndsWith("}") -or $_.EndsWith("}`r") } | ForEach-Object { $_ | ConvertFrom-Json }
}
function New-Install([string]$name) {
	$d = Join-Path $work "$name with space"
	New-Item -ItemType Directory -Force $d | Out-Null
	foreach ($f in $oldM.files) { Copy-Item "$Old\$($f.path)" $d }
	return $d
}
# -Now: install as soon as it is ready, as if somebody pressed the button. Without it, that happens at the next start.
function Start-Game([string]$dir, [string]$app, [switch]$Now) {
	$i = New-Object Diagnostics.ProcessStartInfo
	$i.FileName = "$dir\LastCall.exe"; $i.WorkingDirectory = $dir; $i.UseShellExecute = $false
	$i.Arguments = "--headless --quiet -- --update-api=http://127.0.0.1:$Port `"--note=two words`"$(if ($Now) { ' --update-now' })"
	$i.EnvironmentVariables["APPDATA"] = $app
	$i.EnvironmentVariables["UPDATE_TEST_TOKEN"] = $token
	$i.EnvironmentVariables["SteamGameId"] = "12345"
	$i.EnvironmentVariables.Remove("SteamAppId")
	return [Diagnostics.Process]::Start($i)
}
function Get-State([string]$app, [string]$file) {
	$f = Join-Path $app "ArtificialInebriatorsLastCall\update\$file"
	for ($i = 0; $i -lt 5; $i++) { try { if (Test-Path -LiteralPath $f) { return [IO.File]::ReadAllText($f) | ConvertFrom-Json } else { return $null } } catch { Start-Sleep -Milliseconds 100 } }
}
function Wait-For([scriptblock]$cond, [int]$seconds) {
	$until = (Get-Date).AddSeconds($seconds)
	while ((Get-Date) -lt $until) { if (& $cond) { return $true }; Start-Sleep -Milliseconds 300 }
	return $false
}
# Only the copies in our own test folders.
function Get-Copies([string]$dir) { @(Get-CimInstance Win32_Process -Filter "Name = 'LastCall.exe'" | Where-Object { $_.ExecutablePath -and $_.ExecutablePath.StartsWith($dir) }) }
function Stop-Copies([string]$dir) { Get-Copies $dir | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }; Start-Sleep -Milliseconds 500 }
$server = $null
try {
	$server = Start-Server @($Old, $New)
	if ($parts -contains "1") {
		Write-Host "1. An update ($($oldM.build) -> $($newM.build)), with the connection cut twice"
		[void](Invoke-WebRequest "http://127.0.0.1:$Port/control?cut=2" -UseBasicParsing)
		$d = New-Install "one"; $app = Join-Path $work "app1"
		$sw = [Diagnostics.Stopwatch]::StartNew()
		$g = Start-Game $d $app -Now
		Check (Wait-For { $x = Get-State $app "result.json"; $x -and $x.ok } 180) "installed itself ($([int]$sw.Elapsed.TotalSeconds) s from start to running)"
		Check ($g.HasExited -and $g.ExitCode -eq 0) "the old game closed normally"
		$h = Get-State $app "healthy.json"
		Check ($h -and $h.build -eq $newM.build) "build $($h.build) is running"
		foreach ($f in $newM.files) { Check ((Hash "$d\$($f.path)") -eq $f.sha256) "$($f.path) is the release's" }
		$c = @(Get-Copies $d)
		Check ($c.Count -eq 1 -and $c[0].CommandLine -like '*--headless*--update-api=*"--note=two words"*') "started again with the same command line"
		Check (Wait-For { -not (Test-Path "$d\.update\previous") -and -not (Test-Path "$d\.update\build-$($newM.build)") } 10) "nothing left behind"
		$plan = Get-State $app "plan.json"
		Check ($plan.env.SteamGameId -eq "12345" -and $null -eq $plan.env.SteamAppId) "Steam's own variables are kept"
		$log = @(Get-Log)
		$mb = ($log | Where-Object { $_.host -eq "download" } | Measure-Object sent -Sum).Sum / 1MB
		$pck = $newM.files | Where-Object { $_.path -like "*.pck" }
		Write-Host ("  downloaded {0:n1} MB of {1:n1} MB in {2} requests" -f $mb, (($newM.files | Measure-Object size -Sum).Sum / 1MB), @($log | Where-Object { $_.host -eq "download" }).Count)
		Check ($mb -lt $pck.size / 1MB / 3) "only what changed was downloaded"
		Check (@($log | Where-Object { $_.cut }).Count -eq 2) "the connection really was cut twice (needs a change of a few MB between the builds)"
		Check (@($log | Where-Object { $_.host -eq "download" -and $_.auth }).Count -eq 0) "the sign-in never reached the download host"
		Stop-Copies $d
	}
	if ($parts -contains "2") {
		Write-Host "2. A damaged download"
		[void](Invoke-WebRequest "http://127.0.0.1:$Port/control?corrupt=LastCall.pck" -UseBasicParsing)
		$d = New-Install "two"; $app = Join-Path $work "app2"
		$g = Start-Game $d $app
		Check (Wait-For { @(Get-Log | Where-Object { $_.name -like "*.pck" -and $_.range -eq "" }).Count -gt 0 } 180) "tried the whole file after the pieces failed"
		Start-Sleep -Seconds 6
		Check (-not $g.HasExited -and $null -eq (Get-State $app "result.json")) "the old build keeps running, nothing was installed"
		Check (-not (Test-Path "$d\.update\build-$($newM.build)\ready.json")) "the damaged files aren't offered"
		foreach ($f in $oldM.files) { Check ((Hash "$d\$($f.path)") -eq $f.sha256) "$($f.path) is unchanged" }
		Stop-Copies $d
	}
	if ($parts -contains "3") {
		Write-Host "3. Installing at the next start: once with files damaged on the disk, once properly"
		[void](Invoke-WebRequest "http://127.0.0.1:$Port/control" -UseBasicParsing)
		$d = New-Install "three"; $app = Join-Path $work "app3"
		$g = Start-Game $d $app
		Check (Wait-For { Test-Path "$d\.update\build-$($newM.build)\ready.json" } 180) "prepared"
		Stop-Copies $d
		if ($null -eq (Get-State $app "result.json")) {
			$s = [IO.File]::OpenWrite("$d\.update\build-$($newM.build)\LastCall.pck"); $s.Position = 5000000; $s.WriteByte(1); $s.WriteByte(2); $s.WriteByte(3); $s.Close()
			$g = Start-Game $d $app
			Check (Wait-For { $x = Get-State $app "result.json"; $x -and -not $x.ok } 60) "refused, and the old game started again"
			Check (Wait-For { @(Get-Copies $d).Count -eq 1 } 20) "one copy is running"
			Check (Wait-For { Test-Path "$d\.update\build-$($newM.build)\ready.json" } 60) "and prepared it again"
			Stop-Copies $d
			$g = Start-Game $d $app
			Start-Sleep -Seconds 3
			Check (-not $g.HasExited) "after a failure it waits for somebody to press the button"
			Stop-Copies $d
			Remove-Item -LiteralPath "$app\ArtificialInebriatorsLastCall\update\result.json"
			$g = Start-Game $d $app
			Check (Wait-For { $x = Get-State $app "result.json"; $x -and $x.ok } 60) "otherwise the next start installs it"
			$h = Get-State $app "healthy.json"
			Check ($h -and $h.build -eq $newM.build) "build $($h.build) is running"
			Stop-Copies $d
		} else { Check $false "it was installed before the test could damage it" }
	}
	if ($parts -contains "4") {
		Stop-Process -Id $server.Id; $server = $null
		Write-Host "4. A build that doesn't start"
		$server = Start-Server @($Old, $dud)
		$d = New-Install "four"; $app = Join-Path $work "app4"
		$g = Start-Game $d $app -Now
		Check (Wait-For { $x = Get-State $app "result.json"; $x -and -not $x.ok } 180) "noticed"
		$x = Get-State $app "result.json"
		Write-Host "  told the player: $($x.reason)"
		Check ($x.broken) "won't be tried again by itself"
		Check (Wait-For { $h = Get-State $app "healthy.json"; $h -and $h.build -eq $oldM.build -and @(Get-Copies $d).Count -eq 1 } 40) "the old build is running again"
		foreach ($f in $oldM.files) { Check ((Hash "$d\$($f.path)") -eq $f.sha256) "$($f.path) is the old one again" }
		$n = @(Get-Log).Count
		Start-Sleep -Seconds 10
		Check (@(Get-Copies $d).Count -eq 1 -and -not (Test-Path "$d\.update\build-$($newM.build + 1)")) "it doesn't go round in circles"
		Stop-Copies $d
	}
	if ($parts -contains "5") {
		Write-Host "5. No network, then a network again"
		if ($server) { Stop-Process -Id $server.Id; $server = $null; Start-Sleep -Milliseconds 500 }
		$d = New-Install "five"; $app = Join-Path $work "app5"
		$g = Start-Game $d $app -Now
		Check (Wait-For { $h = Get-State $app "healthy.json"; $h -and $h.build -eq $oldM.build } 60) "the game starts"
		Start-Sleep -Seconds 12
		Check (-not $g.HasExited -and $null -eq (Get-State $app "result.json")) "it keeps running and installs nothing"
		Check (-not (Test-Path "$d\.update")) "nothing was prepared"
		foreach ($f in $oldM.files) { Check ((Hash "$d\$($f.path)") -eq $f.sha256) "$($f.path) is unchanged" }
		Stop-Copies $d
		$server = Start-Server @($Old, $New)
		$g = Start-Game $d $app -Now
		Check (Wait-For { $x = Get-State $app "result.json"; $x -and $x.ok } 180) "with a network the next start updates it"
		Check ((Get-State $app "healthy.json").build -eq $newM.build) "build $($newM.build) is running"
		Stop-Copies $d
	}
} finally {
	Get-Copies $work | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
	if ($server) { Stop-Process -Id $server.Id -ErrorAction SilentlyContinue }
	if ($script:failed -eq 0) { Start-Sleep -Seconds 1; Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue } else { Write-Host "kept for a look: $work" }
}
if ($script:failed -gt 0) { Write-Host "FAIL: $script:failed checks" -ForegroundColor Red; exit 1 }
if ($script:checked -eq 0) { Fail "nothing was tested" }
Write-Host "PASS: $script:checked checks" -ForegroundColor Green
exit 0
