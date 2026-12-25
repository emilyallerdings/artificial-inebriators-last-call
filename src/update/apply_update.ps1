# Swaps a prepared update in while the game is closed, starts it, and puts the old version back if the new one
# doesn't start. Run by the game (src/update/update_installer.gd) with a plan file; not meant to be run by hand.
param([Parameter(Mandatory = $true)][string]$Plan)
$ErrorActionPreference = "Stop"
$p = [IO.File]::ReadAllText($Plan) | ConvertFrom-Json
$log = Join-Path $p.state_dir "apply.log"
$enc = New-Object Text.UTF8Encoding($false)
[IO.File]::WriteAllText($log, "", $enc)
function Say([string]$t) { [IO.File]::AppendAllText($log, ("{0:HH:mm:ss.fff} {1}`r`n" -f (Get-Date), $t), $enc) }
# $broken: this build doesn't work here, so the game should wait for the next one.
function Write-Result([bool]$ok, [string]$reason, [bool]$broken = $false) {
	$r = @{ build = $p.build; ok = $ok; reason = $reason; broken = $broken } | ConvertTo-Json -Compress
	[IO.File]::WriteAllText($p.result, $r, $enc)
	Say "result ok=$ok $reason"
}
function Start-Game {
	$i = New-Object Diagnostics.ProcessStartInfo
	$i.FileName = Join-Path $p.install_dir $p.exe
	$i.Arguments = $script:arguments
	$i.WorkingDirectory = $p.install_dir
	$i.UseShellExecute = $false
	# As it was before the game connected to Steam: Steam's own values, or none.
	foreach ($e in $p.env.PSObject.Properties) {
		if ($i.EnvironmentVariables.ContainsKey($e.Name)) { $i.EnvironmentVariables.Remove($e.Name) }
		if ($e.Value -ne $null -and $e.Value -ne "") { $i.EnvironmentVariables[$e.Name] = [string]$e.Value }
	}
	Say "starting $($p.exe)"
	return [Diagnostics.Process]::Start($i)
}
# Virus scanners and slow exits can hold a file for a moment.
function Retry([scriptblock]$what) {
	$until = (Get-Date).AddSeconds([double]$p.retry_seconds)
	while ($true) {
		try { & $what; return } catch {
			if ((Get-Date) -gt $until) { throw }
			Start-Sleep -Milliseconds 250
		}
	}
}
function Restore {
	Say "putting the old version back"
	$still = $false
	foreach ($f in @($p.files)) {
		$live = Join-Path $p.install_dir $f.target
		$old = Join-Path $p.backup_dir $f.target
		if (-not [IO.File]::Exists($old)) { continue }
		try {
			Retry {
				if ([IO.File]::Exists($live)) { [IO.File]::Replace($old, $live, [NullString]::Value) } else { [IO.File]::Move($old, $live) }
			}
		} catch { $still = $true; Say "could not restore $($f.target): $($_.Exception.Message)" }
	}
	return -not $still
}
$window = $null
function Close-Window { if ($script:window) { $script:window.Close(); $script:window = $null } }
if (-not $p.quiet) {
	try {
		Add-Type -AssemblyName System.Windows.Forms, System.Drawing
		$window = New-Object Windows.Forms.Form -Property @{ Text = $p.title; Width = 460; Height = 130; StartPosition = "CenterScreen"; FormBorderStyle = "FixedDialog"; ControlBox = $false; TopMost = $true; BackColor = [Drawing.Color]::FromArgb(18, 20, 26) }
		$window.Controls.Add((New-Object Windows.Forms.Label -Property @{ Text = "Installing build $($p.build)..."; Dock = "Fill"; TextAlign = "MiddleCenter"; ForeColor = [Drawing.Color]::White; Font = (New-Object Drawing.Font("Segoe UI", 14)) }))
		$window.Show(); $window.Refresh()
	} catch { $window = $null }
}
# What the game was started with, exactly as typed (the game itself only knows part of it).
$arguments = ""
try {
	$line = [string](Get-CimInstance Win32_Process -Filter "ProcessId = $([int]$p.pid)").CommandLine
	if ($line -match '^\s*("[^"]*"|\S+)\s*(.*)$') { $arguments = $Matches[2] }
} catch { Say "no command line: $($_.Exception.Message)" }
try {
	$game = Get-Process -Id $p.pid -ErrorAction SilentlyContinue
	# The game closes once it sees this: from here on somebody is taking care of the rest.
	[IO.File]::WriteAllText($p.ready, "", $enc)
	if ($game -and -not $game.WaitForExit([int]([double]$p.exit_seconds * 1000))) {
		Write-Result $false "the game didn't close"
		Close-Window
		exit 1
	}
	Say "game closed"
	# 1. The prepared files must still be what the release said.
	$bad = ""
	foreach ($f in @($p.files)) {
		$new = Join-Path $p.stage_dir $f.path
		if (-not [IO.File]::Exists($new) -or (Get-FileHash -LiteralPath $new -Algorithm SHA256).Hash.ToLower() -ne $f.sha256) { $bad = $f.path; break }
	}
	if ($bad) {
		Write-Result $false "$bad was damaged on the disk; it will be downloaded again"
		[IO.File]::Delete((Join-Path $p.stage_dir "ready.json"))
		Close-Window; [void](Start-Game)
		exit 1
	}
	# 2. Swap. Every file is replaced in one step (there is never a moment without one) and the old one is kept.
	try {
		foreach ($f in @($p.files)) {
			$new = Join-Path $p.stage_dir $f.path
			$live = Join-Path $p.install_dir $f.target
			$old = Join-Path $p.backup_dir $f.target
			[void][IO.Directory]::CreateDirectory((Split-Path $old))
			[void][IO.Directory]::CreateDirectory((Split-Path $live))
			Retry {
				if ([IO.File]::Exists($live)) {
					if ([IO.File]::Exists($old)) { [IO.File]::Delete($old) }
					[IO.File]::Replace($new, $live, $old)
				} else { [IO.File]::Move($new, $live) }
			}
			Say "swapped $($f.target)"
		}
	} catch {
		$why = $_.Exception.Message
		Say "swap failed: $why"
		[void](Restore)
		Write-Result $false "a file is in use. Close other copies of the game and try again"
		[IO.File]::Delete((Join-Path $p.stage_dir "ready.json"))
		Close-Window; [void](Start-Game)
		exit 1
	}
	# 3. Start it. It writes the `healthy` file once its menu is up.
	if ([IO.File]::Exists($p.healthy)) { [IO.File]::Delete($p.healthy) }
	$new = $null
	try { $new = Start-Game } catch { Say "start failed: $($_.Exception.Message)" }
	Close-Window
	$fine = $false
	$code = -1
	if ($new) {
		while ($true) {
			if ([IO.File]::Exists($p.healthy)) { $fine = $true; break }
			if ($new.WaitForExit(300)) {
				$code = $new.ExitCode
				# Closed on purpose before the menu came up is not a failure.
				$fine = ($code -eq 0) -or [IO.File]::Exists($p.healthy)
				break
			}
		}
	}
	if ($fine) {
		Write-Result $true ""
		foreach ($d in @($p.backup_dir, $p.stage_dir)) { try { [IO.Directory]::Delete($d, $true) } catch { Say "left $d behind" } }
		exit 0
	}
	Say "the new version ended with code $code before its menu"
	if (-not (Restore)) {
		# The old files stay in .update\previous. Starting the broken build again would help nobody.
		Write-Result $false "build $($p.build) didn't start and the old one couldn't be put back" $true
		if (-not $p.quiet) { [void][Windows.Forms.MessageBox]::Show("The update didn't work and couldn't be undone. Run Install-LastCall.bat again with the same folder: it repairs the game.", $p.title) }
		exit 1
	}
	Write-Result $false "build $($p.build) didn't start on this computer, so the old one was put back" $true
	foreach ($d in @($p.stage_dir, $p.backup_dir)) { try { [IO.Directory]::Delete($d, $true) } catch { } }
	[void](Start-Game)
	exit 1
} catch {
	Say "failed: $($_.Exception.Message)"
	try { Write-Result $false "the update couldn't be installed" } catch { }
	Close-Window
	try { [void](Start-Game) } catch { }
	exit 1
}
