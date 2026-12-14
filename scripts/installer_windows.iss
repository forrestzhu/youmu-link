; Unsigned, per-user development preview; compiler supplied by the Windows runner.
; PayloadDir contains only files admitted by package_build.py.
[Setup]
AppId=Youmu.YM_Link.Preview.x64
AppName=YM_Link
AppVersion={#AppVersion}
AppVerName=YM_Link {#AppVersion} Development Preview ({#Revision})
AppPublisher=Youmu
AppPublisherURL=https://youmu.forrestzhu.com/
AppSupportURL=https://github.com/forrestzhu/youmu-link/issues
DefaultDirName={localappdata}\Programs\Youmu\YM_Link
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64os
ArchitecturesInstallIn64BitMode=x64os
MinVersion=10.0.18362
LicenseFile={#PayloadDir}\LICENSE
OutputDir={#OutputDir}
OutputBaseFilename={#OutputName}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
SetupIconFile=..\assets\app-icon\YM_Link.ico
UninstallDisplayIcon={app}\YM_Link.exe
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
Source: "{#PayloadDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Icons]
Name: "{userprograms}\Youmu\YM_Link"; Filename: "{app}\YM_Link.exe"
Name: "{userdesktop}\YM_Link"; Filename: "{app}\YM_Link.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\YM_Link.exe"; Description: "{cm:LaunchProgram,YM_Link}"; Flags: nowait postinstall skipifsilent

[Code]
function OpenUpdatingProcess(Access: LongWord; Inherit: Integer; Pid: LongWord): THandle;
  external 'OpenProcess@kernel32.dll stdcall';
function WaitForUpdatingProcess(Handle: THandle; Timeout: LongWord): LongWord;
  external 'WaitForSingleObject@kernel32.dll stdcall';
function CloseUpdatingProcess(Handle: THandle): Integer;
  external 'CloseHandle@kernel32.dll stdcall';

function InitializeSetup(): Boolean;
var
  Pid: Integer;
  Handle: THandle;
  LastError: Integer;
begin
  Result := True;
  Pid := StrToIntDef(ExpandConstant('{param:YMUPDATEPID|0}'), 0);
  if Pid <= 0 then Exit;
  Handle := OpenUpdatingProcess($00100000, 0, Pid);  { SYNCHRONIZE }
  if Handle = 0 then begin
    LastError := DLLGetLastError;
    Result := LastError = 87;  { ERROR_INVALID_PARAMETER: PID is gone }
    Exit;
  end;
  try
    Result := WaitForUpdatingProcess(Handle, 30000) = 0;
  finally
    CloseUpdatingProcess(Handle);
  end;
end;
