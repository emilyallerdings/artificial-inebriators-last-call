# Downloads Godot and its Windows export templates for the build machine, checks them against the hashes below (from
# SHA512-SUMS.txt of the official 4.7.2-stable release) and unpacks only what a Windows build needs.
# Usage: powershell -ExecutionPolicy Bypass -File tools/release/get_godot.ps1 -Dir C:\godot
# Leaves <Dir>\Godot_v4.7.2-stable_win64_console.exe and <Dir>\templates\. When Godot is upgraded, change the
# version and both hashes here (and the cache key in .github/workflows/build.yml).
param([Parameter(Mandatory = $true)][string]$Dir)
$ErrorActionPreference = "Stop"
$version = "4.7.2-stable"
$want = @(
	@{ Name = "Godot_v$version`_win64.exe.zip"; Hash = "83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993" }
	@{ Name = "Godot_v$version`_export_templates.tpz"; Hash = "ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079" }
)
$keep = @("version.txt", "icudt_godot.dat", "windows_debug_x86_64.exe", "windows_debug_x86_64_console.exe", "windows_release_x86_64.exe", "windows_release_x86_64_console.exe")
New-Item -ItemType Directory -Force $Dir, "$Dir\templates" | Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem
foreach ($w in $want) {
	$file = Join-Path $Dir $w.Name
	& "$env:SystemRoot\System32\curl.exe" --fail --location --silent --show-error --retry 4 --retry-all-errors --proto "=https" -o $file "https://github.com/godotengine/godot-builds/releases/download/$version/$($w.Name)"
	if ($LASTEXITCODE -ne 0) { throw "couldn't download $($w.Name)" }
	if ((Get-FileHash $file -Algorithm SHA512).Hash.ToLower() -ne $w.Hash) { Remove-Item $file; throw "$($w.Name) isn't the file it should be (wrong hash)" }
	$zip = [IO.Compression.ZipFile]::OpenRead($file)
	try {
		foreach ($e in $zip.Entries) {
			if ($file.EndsWith(".zip")) { if ($e.Name -like "Godot_v*.exe") { [IO.Compression.ZipFileExtensions]::ExtractToFile($e, (Join-Path $Dir $e.Name), $true) } }
			elseif ($keep -contains $e.Name) { [IO.Compression.ZipFileExtensions]::ExtractToFile($e, (Join-Path "$Dir\templates" $e.Name), $true) }
		}
	} finally { $zip.Dispose() }
	Remove-Item $file
}
foreach ($k in $keep) { if (-not (Test-Path "$Dir\templates\$k")) { throw "the templates have no $k" } }
Write-Host "Godot $version is ready in $Dir"
