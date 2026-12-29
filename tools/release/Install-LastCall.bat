@echo off
rem Installs (or repairs) Artificial Inebriators: Last Call. Double-click it. After that the game updates itself.
rem Everything below the marker line is PowerShell; this part only starts it.
setlocal
title Artificial Inebriators: Last Call - install
set "LC_SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$m='#'+'PS#'; iex (([IO.File]::ReadAllText($env:LC_SELF)) -split $m,2)[1]"
if not defined LC_INSTALL_QUIET pause
exit /b %errorlevel%
#PS#
$ErrorActionPreference = "Stop"
$repo = "@REPO@"  # filled in by build.ps1
$api = "https://api.github.com"
$quiet = [bool]$env:LC_INSTALL_QUIET
$testing = $env:LC_INSTALL_API -match '^http://127\.0\.0\.1:\d+$'
if ($testing) { $api = $env:LC_INSTALL_API }
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$keyFile = Join-Path $env:APPDATA "ArtificialInebriatorsLastCall\update\key.txt"
$script:token = ""

# One request that never follows a redirect by itself, so the key only ever goes to GitHub's API.
function Ask([string]$url, [string]$accept) {
	$q = [Net.HttpWebRequest]::Create($url)
	$q.AllowAutoRedirect = $false; $q.UserAgent = "game-updater"; $q.Accept = $accept; $q.Timeout = 20000
	if ($script:token) { $q.Headers["Authorization"] = "Bearer " + $script:token }
	try { $r = $q.GetResponse() } catch [Net.WebException] { $r = $_.Exception.Response; if (-not $r) { throw "Couldn't reach GitHub. Are you online?" } }
	$s = New-Object IO.StreamReader($r.GetResponseStream(), [Text.Encoding]::UTF8)
	$o = [pscustomobject]@{ Code = [int]$r.StatusCode; Location = $r.Headers["Location"]; Left = $r.Headers["X-RateLimit-Remaining"]; Text = $s.ReadToEnd() }
	$r.Close()
	return $o
}
function Clean([string]$k) { $k = "$k".Trim(); if ($k -match '^[A-Za-z0-9_.\-]{20,1000}$') { $k } else { "" } }
function Get-Releases {
	$r = Ask "$api/repos/$repo/releases?per_page=10" "application/vnd.github+json"
	$script:busy = $r.Code -eq 429 -or ($r.Code -eq 403 -and $r.Left -eq "0")
	if ($r.Code -eq 200) { $l = $r.Text | ConvertFrom-Json; return ,@($l) }
	return $null
}
function From-Git {
	if (-not (Get-Command git -ErrorAction SilentlyContinue)) { return "" }
	$env:GIT_TERMINAL_PROMPT = "0"; $env:GCM_INTERACTIVE = "never"
	$o = "protocol=https`nhost=github.com`n`n" | & git -c credential.interactive=false -c core.askPass= credential fill 2>$null
	$l = @($o) | Where-Object { $_ -like "password=*" } | Select-Object -First 1
	if ($l) { return $l.Substring(9) } else { return "" }
}
function From-Gh { if (Get-Command gh -ErrorAction SilentlyContinue) { return (& gh auth token --hostname github.com 2>$null) } else { return "" } }
function Address([long]$id) {
	$r = Ask "$api/repos/$repo/releases/assets/$id" "application/octet-stream"
	$u = [Uri]$r.Location
	$ok = ($u.Scheme -eq "https" -and $u.Host.EndsWith(".githubusercontent.com")) -or ($testing -and $u.Host -eq "127.0.0.1")
	if ($r.Code -ne 302 -or -not $ok) { throw "GitHub didn't hand out the file (answer $($r.Code))" }
	return $r.Location
}
function Hash([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower() }

function Main {
	Write-Host ""
	Write-Host "Artificial Inebriators: Last Call" -ForegroundColor Cyan
	Write-Host ""
	# 1. The list of builds. The game is public: no sign-in needed. The rest is for when it is hidden, or GitHub has had enough for now.
	$rel = Get-Releases
	$wait = $script:busy
	$tries = @({ $env:LAST_CALL_TOKEN }, { From-Gh }, { From-Git }, { if (Test-Path -LiteralPath $keyFile) { [IO.File]::ReadAllText($keyFile) } })
	foreach ($t in $tries) {
		if ($null -ne $rel) { break }
		$k = Clean (& $t 2>$null)
		if (-not $k) { continue }
		$script:token = $k
		$rel = Get-Releases
	}
	if ($null -eq $rel -and $wait) { throw "GitHub is busy. Try again in an hour." }
	while ($null -eq $rel) {
		if ($quiet) { throw "no key works" }
		Write-Host "Paste the update key the owner of the game gave you (right-click pastes; it stays hidden), then press Enter."
		$sec = Read-Host "Key" -AsSecureString
		$k = Clean ([Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)))
		if (-not $k) { Write-Host "That doesn't look like a key (one long word starting with github_pat_)." -ForegroundColor Yellow; continue }
		$script:token = $k
		$rel = Get-Releases
		if ($null -eq $rel) { Write-Host "GitHub doesn't accept that key for this game. Ask the owner for a new one." -ForegroundColor Yellow; continue }
		[void](New-Item -ItemType Directory -Force (Split-Path $keyFile))
		[IO.File]::WriteAllText($keyFile, $k)
	}
	# 2. The newest build.
	$best = $rel | Where-Object { -not $_.draft -and $_.tag_name -match '^build-\d{1,9}$' -and ($_.assets | Where-Object { $_.name -eq "manifest.json" }) } |
		Sort-Object { [int]($_.tag_name -replace 'build-', '') } | Select-Object -Last 1
	if (-not $best) { throw "There is no finished build yet. Ask the owner." }
	$ids = @{}; foreach ($a in $best.assets) { $ids[$a.name] = [long]$a.id }
	$c = New-Object Net.WebClient; $c.Encoding = [Text.Encoding]::UTF8
	$m = $c.DownloadString((Address $ids["manifest.json"])) | ConvertFrom-Json
	if ("build-$($m.build)" -ne $best.tag_name) { throw "The build is damaged. Ask the owner." }
	# 3. Where to.
	$dir = $env:LC_INSTALL_DIR
	if (-not $dir) {
		$dir = Join-Path $env:USERPROFILE "Games\LastCall"
		$in = Read-Host "Folder to install to (Enter for $dir)"
		if ($in.Trim()) { $dir = $in.Trim().Trim('"') }
	}
	[void](New-Item -ItemType Directory -Force $dir)
	$total = ($m.files | Measure-Object size -Sum).Sum
	Write-Host ("Build {0}, {1:n0} MB" -f $m.build, ($total / 1MB))
	foreach ($f in $m.files) {
		if ($f.path -notmatch '^([A-Za-z0-9_][A-Za-z0-9_ \-]*/)?[A-Za-z0-9_][A-Za-z0-9_. \-]*\.(exe|pck|dll)$' -or $f.path.Contains("..")) { throw "The build has a strange file name. Ask the owner." }
		$dst = Join-Path $dir $f.path
		if ((Test-Path -LiteralPath $dst) -and (Get-Item -LiteralPath $dst).Length -eq $f.size -and (Hash $dst) -eq $f.sha256) { Write-Host "  $($f.path) is already there"; continue }
		[void](New-Item -ItemType Directory -Force (Split-Path $dst))
		$part = "$dst.$($m.build).part"
		$ok = $false
		for ($i = 1; $i -le 6 -and -not $ok; $i++) {
			if ((Test-Path -LiteralPath $part) -and (Get-Item -LiteralPath $part).Length -gt $f.size) { Remove-Item -LiteralPath $part }
			if (-not (Test-Path -LiteralPath $part) -or (Get-Item -LiteralPath $part).Length -lt $f.size) {
				Write-Host "  $($f.path)"
				# curl.exe is part of Windows 10 and 11. -C - carries on where the last try stopped.
				& "$env:SystemRoot\System32\curl.exe" --fail --location --progress-bar --connect-timeout 20 --speed-limit 1000 --speed-time 30 -C - -o $part (Address $ids[$f.asset])
			}
			if ((Test-Path -LiteralPath $part) -and (Get-Item -LiteralPath $part).Length -eq $f.size) {
				if ((Hash $part) -eq $f.sha256) { $ok = $true } else { Write-Host "  damaged, once more"; Remove-Item -LiteralPath $part }
			} elseif ($i -lt 6) { Start-Sleep -Seconds 2 }
		}
		if (-not $ok) { throw "Couldn't download $($f.path). Run this again: it carries on where it stopped." }
		if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst }
		Move-Item -LiteralPath $part $dst
	}
	$exe = Join-Path $dir "LastCall.exe"
	if (-not $quiet) {
		$s = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath("Desktop")) "Last Call.lnk"))
		$s.TargetPath = $exe; $s.WorkingDirectory = $dir; $s.Save()
		Write-Host "Done. There is a shortcut on your desktop. Starting the game..." -ForegroundColor Green
		Start-Process $exe -WorkingDirectory $dir
	} else { Write-Host "Done." }
}
try { Main; exit 0 } catch { Write-Host ""; Write-Host $_.Exception.Message -ForegroundColor Red; exit 1 }
