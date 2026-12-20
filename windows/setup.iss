[Setup]
AppId=org.monthlyplanner.desktop.windows
AppName=Monthly Planner
AppVersion={#PlannerVersion}
VersionInfoVersion={#PlannerVersion}.0
AppPublisher=Monthly Planner contributors
AppPublisherURL=https://github.com/MrainW/MonthlyPlanner
DefaultDirName={localappdata}\Programs\Monthly Planner
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
DisableProgramGroupPage=yes
DisableDirPage=auto
WizardStyle=modern
UninstallDisplayIcon={app}\MonthlyPlanner.exe
SetupIconFile=Planner.ico
OutputDir=..\build\windows-release
OutputBaseFilename=MonthlyPlanner-Windows-x64
Compression=lzma2/fast
SolidCompression=yes
AppMutex=MonthlyPlanner.Desktop.Windows
CloseApplications=no
RestartApplications=no

[Files]
Source: "..\build\win-x64\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs

[Icons]
Name: "{autoprograms}\Monthly Planner"; Filename: "{app}\MonthlyPlanner.exe"

[Run]
Filename: "{app}\MonthlyPlanner.exe"; Description: "Launch Monthly Planner"; Flags: nowait postinstall skipifsilent
