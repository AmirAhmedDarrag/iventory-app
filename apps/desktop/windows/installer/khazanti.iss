; The Windows installer, built by .github/workflows/windows.yml:
;   iscc /DVersion=1.2.0 /DSource=<release folder> /DOutput=<folder> khazanti.iss
; Uninstalling keeps the business data, which is in %APPDATA%\Khazanti\Khazanti.

[Setup]
AppId={{6E0B5C1D-3E57-4C0A-9B5B-2F6E3C1F7A41}
AppName=Khazanti
AppVersion={#Version}
AppPublisher=Khazanti
DefaultDirName={autopf}\Khazanti
DefaultGroupName=Khazanti
DisableProgramGroupPage=yes
PrivilegesRequired=admin
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
AppMutex=KhazantiDesktop
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\Khazanti.exe
VersionInfoVersion={#Version}
OutputDir={#Output}
OutputBaseFilename=khazanti-desktop-{#Version}-windows-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Languages]
#if FileExists(AddBackslash(CompilerPath) + "Languages\Arabic.isl")
Name: "ar"; MessagesFile: "compiler:Languages\Arabic.isl"
#endif
Name: "en"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"

[InstallDelete]
Type: filesandordirs; Name: "{app}\data"
Type: files; Name: "{app}\*.dll"

[Files]
Source: "{#Source}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs

[Icons]
Name: "{group}\Khazanti"; Filename: "{app}\Khazanti.exe"
Name: "{autodesktop}\Khazanti"; Filename: "{app}\Khazanti.exe"; Tasks: desktopicon

[Run]
; The representatives' phones connect to this computer over the office network.
Filename: "{sys}\netsh.exe"; Parameters: "advfirewall firewall delete rule name=""Khazanti"""; Flags: runhidden
Filename: "{sys}\netsh.exe"; Parameters: "advfirewall firewall add rule name=""Khazanti"" dir=in action=allow program=""{app}\Khazanti.exe"" enable=yes profile=private,domain"; Flags: runhidden
Filename: "{app}\Khazanti.exe"; Description: "{cm:LaunchProgram,Khazanti}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "{sys}\netsh.exe"; Parameters: "advfirewall firewall delete rule name=""Khazanti"""; Flags: runhidden; RunOnceId: "Firewall"
