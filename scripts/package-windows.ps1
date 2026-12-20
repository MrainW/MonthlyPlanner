param([Parameter(Mandatory)][string]$Tag, [switch]$TestInstall)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
Set-Location "$PSScriptRoot\.."
if ($Tag -cnotmatch '^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$') { throw 'Expected vMAJOR.MINOR.PATCH' }
$version = $Tag.Substring(1)
$project = 'windows/MonthlyPlanner.csproj'
dotnet restore $project --locked-mode -r win-x64 -p:SelfContained=true
dotnet publish $project --no-restore -c Release -r win-x64 --self-contained -p:Version=$version -o build/win-x64
foreach ($file in 'MonthlyPlanner.exe','WebView2Loader.dll','e_sqlite3.dll','coreclr.dll') {
    if (!(Test-Path "build/win-x64/$file")) { throw "Missing $file" }
}
$compiler = Join-Path ([Environment]::GetFolderPath('ProgramFilesX86')) 'Inno Setup 6\ISCC.exe'
& $compiler /Qp "/DPlannerVersion=$version" windows/setup.iss
$out = 'build/windows-release'
$name = 'MonthlyPlanner-Windows-x64.exe'
$hash = (Get-FileHash "$out/$name" -Algorithm SHA256).Hash.ToLowerInvariant()
Set-Content "$out/SHA256SUMS-Windows.txt" "$hash  $name" -Encoding ascii

if (!$TestInstall) { return }
if ($env:GITHUB_ACTIONS -ne 'true') { throw 'Use a disposable GitHub Actions Windows runner for installation tests.' }
dotnet build $project --no-restore -c Debug -p:PlannerSmoke=true -r win-x64 --self-contained -o build/win-tests
function Invoke-InstallerTest($path, $arguments) {
    $child = Start-Process $path -ArgumentList $arguments -PassThru
    if (!$child.WaitForExit(90000) -or $child.ExitCode -ne 0) { throw "Installer test failed for $path" }
}
$dest = Join-Path $env:RUNNER_TEMP 'Planner installation'
Invoke-InstallerTest "$out/$name" "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /DIR=""$dest"""
$exe = Join-Path $dest 'MonthlyPlanner.exe'
if ((Get-Item $exe).VersionInfo.FileVersion -ne "$version.0") { throw 'Installed version mismatch' }
$client = Start-Process $exe -PassThru
$backup = Join-Path $env:LOCALAPPDATA 'Monthly Planner\Backups'
for ($i = 0; $i -lt 60; ++$i) {
    if ($client.HasExited) { throw 'App exited prematurely' }
    if (Test-Path "$backup\*.json") { break }
    Start-Sleep 1
}
if (!(Test-Path "$backup\*.json")) { throw 'Installed app did not initialize' }
$client.Refresh()
if (!$client.CloseMainWindow() -or !$client.WaitForExit(30000) -or $client.ExitCode -ne 0) { throw 'Installed app failed to close cleanly' }
Invoke-InstallerTest "$dest\unins000.exe" '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART'
if ((Test-Path $exe) -or !(Test-Path "$backup\*.json")) { throw 'Uninstall or preservation of backups failed' }
Write-Host 'PASS install, launch, close, uninstall and retained backups'
