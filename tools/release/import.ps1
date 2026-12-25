# Imports the project (models, sounds, textures) and fails if Godot reports an error.
# A first import complains about things it is just about to make, so after an error it runs once more, and that one counts.
param([switch]$Quiet)
. "$PSScriptRoot\common.ps1"
$fresh = -not (Test-Path (Join-Path $ProjectRoot ".godot\global_script_class_cache.cfg"))
$r = Invoke-Godot @("--import")
if ($fresh -or $r.Code -ne 0 -or $r.Bad.Count -gt 0) { $r = Invoke-Godot @("--import") }
if ($r.Code -eq 0 -and $r.Bad.Count -eq 0) { if (-not $Quiet) { Write-Host "PASS: imported" -ForegroundColor Green }; exit 0 }
Write-Host "FAIL: the import has errors (Godot ended with code $($r.Code)):" -ForegroundColor Red
$r.Bad | Select-Object -Unique -First 40 | ForEach-Object { Write-Host "  $_" }
exit 1
