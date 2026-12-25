# Prints the number for the next build: one more than the newest release and never below the run number, so numbers
# only go up even if every release was deleted. Needs `gh`, signed in (in Actions: GH_TOKEN).
param([string]$Repo = "", [int]$RunNumber = 0)
. "$PSScriptRoot\common.ps1"
$n = 0
foreach ($b in Get-Builds (Get-Repo $Repo)) { if ($b.Number -gt $n) { $n = $b.Number } }
[Math]::Max($n + 1, $RunNumber)
