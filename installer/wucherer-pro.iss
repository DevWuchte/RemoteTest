; Einfacher Installer für Wucherer.Pro (ohne Administratorrechte).
; Aufruf: ISCC /DSourceDir=<Ordner mit Wucherer.Pro.exe> /DAppVersion=<Version> wucherer-pro.iss
#ifndef SourceDir
  #define SourceDir "Wucherer.Pro"
#endif
#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif

[Setup]
AppId={{B3C1F0D2-6C1E-4B7A-9E55-7A1D2F0A5C11}
AppName=Wucherer.Pro
AppVersion={#AppVersion}
AppPublisher=Wucherer.Pro
DefaultDirName={autopf}\Wucherer.Pro
DefaultGroupName=Wucherer.Pro
PrivilegesRequired=lowest
ArchitecturesAllowed=arm64
ArchitecturesInstallIn64BitMode=arm64
OutputBaseFilename=Wucherer.Pro-Setup-arm64
OutputDir=Output
Compression=lzma2
SolidCompression=yes
UninstallDisplayIcon={app}\Wucherer.Pro.exe
WizardStyle=modern

[Languages]
Name: "german"; MessagesFile: "compiler:Languages\German.isl"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{group}\Wucherer.Pro"; Filename: "{app}\Wucherer.Pro.exe"
Name: "{autodesktop}\Wucherer.Pro"; Filename: "{app}\Wucherer.Pro.exe"

[Run]
Filename: "{app}\Wucherer.Pro.exe"; Description: "Wucherer.Pro starten"; Flags: nowait postinstall skipifsilent
