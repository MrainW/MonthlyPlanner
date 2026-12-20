param([string]$Version)
$ErrorActionPreference = 'Stop'
Set-Location "$PSScriptRoot\.."
$exe = "$PWD\build\win-tests\MonthlyPlanner.exe"
$start = @{FilePath=$exe; PassThru=$true; WorkingDirectory=$PWD.Path}
if ($Version) { $start.ArgumentList = @('build/windows-release', $Version) }
$proc = Start-Process @start
try {
    if (!$proc.WaitForExit(90000) -or $proc.ExitCode -ne 0) { throw 'Windows app test failed' }
} finally {
    if (Test-Path smoke.log) { Get-Content smoke.log }
}
