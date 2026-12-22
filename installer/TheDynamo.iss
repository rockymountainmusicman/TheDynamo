; TheDynamo by uFx Audio: installs TheDynamo.vst3 into the shared VST3 folder (C:\Program Files\Common Files\VST3),
; where every VST3 host looks. Built by the GitHub workflow; by hand:
;   ISCC /DMyVersion=0.1.0 /DDist=<folder holding TheDynamo.vst3> installer\TheDynamo.iss

#ifndef MyVersion
  #define MyVersion "0.1.0"
#endif
#ifndef Dist
  #define Dist "..\dist"
#endif

[Setup]
AppId={{6C2B7E41-9D3A-4F58-B1E7-2A0D5C8F9E13}
AppName=TheDynamo
AppVersion={#MyVersion}
AppPublisher=uFx Audio
DefaultDirName={commoncf64}\VST3
DisableDirPage=yes
DisableProgramGroupPage=yes
UsePreviousAppDir=no
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin
OutputBaseFilename=TheDynamo-{#MyVersion}-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayName=TheDynamo VST3 (uFx Audio)

[Files]
Source: "{#Dist}\TheDynamo.vst3\*"; DestDir: "{commoncf64}\VST3\TheDynamo.vst3"; Flags: ignoreversion recursesubdirs createallsubdirs

[UninstallDelete]
Type: filesandordirs; Name: "{commoncf64}\VST3\TheDynamo.vst3"
