<#
Runs one Lua script against the DaVinci Resolve that is already open, using fuscript.exe.
Needs Resolve Studio with Preferences > System > General > External scripting using = Local.

Usage:  powershell -NoProfile -File run-with-fuscript.ps1 -Script <path-to-script.lua> [-TimeoutSeconds 120]

The script path must NOT contain spaces (fuscript splits it on spaces and loads the wrong file).
#>
param(
  [Parameter(Mandatory = $true)][string]$Script,
  [int]$TimeoutSeconds = 120
)
$fuscript = Join-Path $env:ProgramFiles 'Blackmagic Design\DaVinci Resolve\fuscript.exe'
if (-not (Test-Path -LiteralPath $fuscript)) { Write-Output 'NO_FUSCRIPT: adjust $fuscript to your install folder'; exit 1 }
if (-not (Get-Process -Name Resolve -ErrorAction SilentlyContinue)) { Write-Output 'RESOLVE_NOT_RUNNING: open Resolve and your project first'; exit 2 }
if ($Script -match '\s') { Write-Output 'SPACE_IN_SCRIPT_PATH: copy the script to a folder without spaces'; exit 3 }
if (-not (Test-Path -LiteralPath $Script)) { Write-Output "NO_SCRIPT: $Script"; exit 4 }
$psi = New-Object Diagnostics.ProcessStartInfo
$psi.FileName = $fuscript
$psi.Arguments = '-l lua "' + $Script + '"'
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.UseShellExecute = $false
$psi.CreateNoWindow = $true
$p = [Diagnostics.Process]::Start($psi)
if (-not $p.WaitForExit($TimeoutSeconds * 1000)) { $p.Kill(); Write-Output 'TIMEOUT_KILLED_FUSCRIPT' }
Write-Output $p.StandardOutput.ReadToEnd()
Write-Output $p.StandardError.ReadToEnd()
