$ErrorActionPreference = 'Continue'; $script:bad = 0
function Ok($what, $test) { if ($test) { "  ok   $what" } else { "  FAIL $what"; $script:bad++ } }
New-Item -ItemType Directory -Force out | Out-Null
$iscc = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
$cf = "$env:CommonProgramFiles\VST3"; $pf = "$env:ProgramFiles\uFx Audio"; $menu = "$env:ProgramData\Microsoft\Windows\Start Menu\Programs"
$docs = [Environment]::GetFolderPath('MyDocuments'); $desk = [Environment]::GetFolderPath('Desktop'); $pub = "$env:PUBLIC\Desktop"; $app = $env:APPDATA
$exe = "$pf\uFx Uninstaller.exe"; $shared = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\SharedDLLs'
function Count { (Get-ItemProperty $shared -ErrorAction SilentlyContinue).$exe }
function Run($file, $arg) { $p = Start-Process $file -ArgumentList $arg -PassThru -Wait; $p.ExitCode }
function Mk($path, $text = 'x') { New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null; [IO.File]::WriteAllText($path, $text) }
'- build the installers'
foreach ($p in 'TheDynamo', 'OctaveFuzz', 'ModularDaw') {
    & $iscc /Q "$p\installer\uninstaller\windows\uFxUninstaller.iss"; if ($LASTEXITCODE) { 'uninstaller does not compile'; exit 1 }
}
New-Item -ItemType Directory -Force TheDynamo\dist, OctaveFuzz\dist\Standalone, "OctaveFuzz\dist\VST3\Octave Fuzz.vst3\Contents\Resources", ModularDaw\dist | Out-Null
Copy-Item -Recurse real\VST3 TheDynamo\dist\VST3
Copy-Item $env:SystemRoot\System32\where.exe 'OctaveFuzz\dist\Standalone\Octave Fuzz.exe'
Mk "$PWD\OctaveFuzz\dist\VST3\Octave Fuzz.vst3\Contents\Resources\moduleinfo.json" '"Vendor": "OctaveFuzz Audio",'
Copy-Item $env:SystemRoot\System32\where.exe 'ModularDaw\dist\Modular DAW.exe'; Copy-Item $env:SystemRoot\System32\where.exe 'ModularDaw\dist\Modular DAW System Check.exe'
& $iscc /Q /Oout TheDynamo\installer\TheDynamo.iss; & $iscc /Q /Oout OctaveFuzz\installer\OctaveFuzz.iss; & $iscc /Q "/DDist=$PWD\ModularDaw\dist" /Oout ModularDaw\installer\ModularDAW.iss
& $iscc /Q "/DDist=$PWD\TheDynamo\dist\VST3" /Oout /FOldDynamo old.iss
Get-ChildItem out -Filter *.exe | ForEach-Object Name
$daw = (Get-ChildItem out -Filter 'ModularDAW-Setup*.exe').FullName
$q = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART'
function InstallAll { [void](Run "$PWD\out\TheDynamo-Setup.exe" $q); [void](Run "$PWD\out\OctaveFuzz-Setup.exe" $q); [void](Run $daw $q) }
function MyFiles {
    Mk "$docs\uFx Presets\Octave Fuzz\Lead ü 100%.ufxpreset"; Mk "$docs\uFx Presets\The King\keep.ufxpreset"; Mk "$app\Octave Fuzz\Octave Fuzz.settings"
    Mk "$docs\The Workshop\Pack\r.wrig"; Mk "$app\The Workshop\IRs\cab.wav"; Mk "$app\The Workshop\NAMs\amp.nam"; Mk "$app\The Workshop\VST3 Scan\plugin-list.xml"
    Mk "$docs\Modular DAW\Sessions\Song\session.mdaw"; Mk "$docs\Modular DAW\Sessions\Song\Reel 1\take.wav" ('a' * 3000000); Mk "$app\uFx Audio\Modular DAW\recent.txt"
}
# not ours: must survive everything
Mk "$docs\letter.txt"; Mk "$cf\Other.vst3\Contents\x86_64-win\Other.vst3"; Mk "$cf\Oxyde.vst3\Contents\Resources\moduleinfo.json" '"Vendor": "Someone Else",'
Mk "$app\Other\Other.settings"; Mk "$app\uFx Audio\Ridgeline 16\layout.xml"; Mk "$env:ProgramFiles\The King\readme.txt"; Mk "$PWD\outside\keep.txt"
function Others { (Test-Path "$docs\letter.txt") -and (Test-Path "$cf\Other.vst3\Contents\x86_64-win\Other.vst3") -and (Test-Path "$cf\Oxyde.vst3\Contents\Resources\moduleinfo.json") -and (Test-Path "$app\Other\Other.settings") -and (Test-Path "$app\uFx Audio\Ridgeline 16\layout.xml") -and (Test-Path "$env:ProgramFiles\The King\readme.txt") -and (Test-Path outside\keep.txt) }

'- installers put it in place, once'
InstallAll; MyFiles
Ok 'program and Start menu entry' ((Test-Path $exe) -and (Test-Path "$menu\uFx Audio\uFx Uninstaller.lnk"))
Ok "counted for 3 products ($(Count))" ((Count) -eq 3)
[void](Run "$PWD\out\TheDynamo-Setup.exe" $q); "  count after installing one again: $(Count)"
'- the normal Windows uninstall of one product leaves it'
[void](Run "$pf\Octave Fuzz\unins000.exe" $q); Start-Sleep 3
Ok 'Octave Fuzz gone, uninstaller stays' (-not (Test-Path "$cf\uFx Audio\Octave Fuzz.vst3") -and (Test-Path $exe) -and (Test-Path "$menu\uFx Audio\uFx Uninstaller.lnk"))
[void](Run "$PWD\out\OctaveFuzz-Setup.exe" $q)
'- nothing asked, nothing done'
[void](Run $exe $q); Ok 'all still there' ((Test-Path "$cf\uFx Audio\TheDynamo.vst3") -and (Test-Path "$pf\Modular DAW\Modular DAW.exe"))
'- one product, files kept'
$code = Run $exe "$q /PRODUCTS=OctaveFuzz /LOG=$PWD\out\one.log"
Ok "Octave Fuzz gone with its settings ($code)" (-not (Test-Path "$cf\uFx Audio\Octave Fuzz.vst3") -and -not (Test-Path "$pf\Octave Fuzz") -and -not (Test-Path "$app\Octave Fuzz") -and -not (Test-Path "$pub\Octave Fuzz.lnk") -and -not (Test-Path "$menu\uFx Audio\Octave Fuzz.lnk"))
Ok 'presets, other products and uninstaller stay' ((Test-Path "$docs\uFx Presets\Octave Fuzz\*") -and (Test-Path "$cf\uFx Audio\TheDynamo.vst3") -and (Test-Path $exe) -and (Others))
'- a file that cannot be read stops the zip, and nothing is removed'
$lock = [IO.File]::Open("$docs\Modular DAW\Sessions\Song\Reel 1\take.wav", 'Open', 'ReadWrite', 'None')
$code = Run $exe "$q /PRODUCTS=all /LIBRARY=zip /SESSIONS=zip /LOG=$PWD\out\fail.log"; $lock.Close()
Ok "stopped ($code)" ($code -ne 0 -and (Test-Path "$cf\uFx Audio\TheDynamo.vst3") -and (Test-Path "$pf\Modular DAW\Modular DAW.exe") -and (Test-Path "$app\The Workshop\IRs\cab.wav") -and -not (Test-Path "$desk\*.zip"))
'- everything, saved in a zip, Windows settings put back'
$prio = 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl'; Set-ItemProperty $prio Win32PrioritySeparation 24
$plan = [regex]::Match((powercfg /getactivescheme), '[0-9a-f-]{36}').Value; $before = (powercfg /query SCHEME_CURRENT 54533251-82be-4824-96c1-47b60b740d00 893dee8e-2bef-41e0-89c6-b55d0929964c) -join ''
Mk "$app\uFx Audio\Modular DAW\system-check-undo.xml" "<?xml version=`"1.0`" encoding=`"UTF-8`"?>`r`n<Undo>`r`n  <cpumin plan=`"$plan`" ac=`"37`" dc=`"5`"/>`r`n  <powerplan plan=`"$plan`"/>`r`n  <priority value=`"2`"/>`r`n</Undo>"
cmd /c mklink /J "$docs\Modular DAW\Sessions\link" "$PWD\outside" | Out-Null
Copy-Item -Recurse "$cf\uFx Audio\TheDynamo.vst3" "$cf\TheDynamo.vst3"      # a hand-made copy in the main VST3 folder
$code = Run $exe "$q /PRODUCTS=all /LIBRARY=zip /SESSIONS=zip /LOG=$PWD\out\all.log"
$zip = @(Get-ChildItem $desk -Filter *.zip); Ok "one zip ($code) $($zip.Name)" ($zip.Count -eq 1)
Expand-Archive $zip[0].FullName out\zip; Get-ChildItem -Recurse -File out\zip | ForEach-Object { '      ' + $_.FullName.Substring("$PWD\out\zip".Length) + "  $($_.Length)" }
Ok 'zip holds presets, rigs, NAMs, IRs and sessions' ((Test-Path "out\zip\Documents\uFx Presets\Octave Fuzz\Lead ü 100%.ufxpreset") -and (Test-Path 'out\zip\Documents\The Workshop\Pack\r.wrig') -and (Test-Path 'out\zip\App data\The Workshop\NAMs\amp.nam') -and (Test-Path 'out\zip\App data\The Workshop\IRs\cab.wav') -and (Get-Item 'out\zip\Documents\Modular DAW\Sessions\Song\Reel 1\take.wav').Length -eq 3000000)
Ok 'plugins and apps gone' (-not (Test-Path "$cf\uFx Audio") -and -not (Test-Path "$cf\TheDynamo.vst3") -and -not (Test-Path "$menu\uFx Audio") -and -not (Test-Path "$menu\Modular DAW") -and -not (Test-Path "$pub\Modular DAW.lnk"))
Ok 'own files moved out' (-not (Test-Path "$docs\uFx Presets") -and -not (Test-Path "$docs\Modular DAW") -and -not (Test-Path "$app\The Workshop") -and -not (Test-Path "$app\uFx Audio\Modular DAW"))
$bin = (New-Object -ComObject Shell.Application).Namespace(10).Items() | ForEach-Object Name; Ok "in the Recycle Bin ($($bin -join ', '))" ($bin -contains 'Modular DAW')
Ok '.mdaw no longer registered' (-not (Test-Path 'HKLM:\SOFTWARE\Classes\uFxAudio.ModularDAW.Session') -and -not (Get-ItemProperty 'HKLM:\SOFTWARE\Classes\.mdaw' -ErrorAction SilentlyContinue).'(default)')
Ok 'scheduling back to 2' ((Get-ItemProperty $prio).Win32PrioritySeparation -eq 2)
$after = (powercfg /query SCHEME_CURRENT 54533251-82be-4824-96c1-47b60b740d00 893dee8e-2bef-41e0-89c6-b55d0929964c) -join "`n"; Ok 'processor minimum back to 37' ($after -match '0x00000025')
Ok 'no uFx entries under Apps' (-not (Get-ChildItem HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall | Get-ItemProperty | Where-Object Publisher -eq 'uFx Audio'))
Start-Sleep 4; Ok 'the uninstaller removed itself' (-not (Test-Path $pf) -and $null -eq (Count))
Ok 'nothing else touched' (Others)
'- an old TheDynamo, whose own folder was the shared VST3 folder'
[void](Run "$PWD\out\OldDynamo.exe" $q); $u = "$PWD\TheDynamo\installer\uninstaller\windows\Output\uFx Uninstaller.exe"
Ok 'installed' ((Test-Path "$cf\TheDynamo.vst3") -and (Test-Path "$cf\unins000.exe"))
$code = Run $u "$q /PRODUCTS=TheDynamo /LOG=$PWD\out\old.log"
Ok "gone, other plugins stay ($code)" (-not (Test-Path "$cf\TheDynamo.vst3") -and -not (Test-Path "$cf\unins000.exe") -and (Others))
'- the last product leaves the normal way, after installing everything twice'
InstallAll; InstallAll; foreach ($p in 'TheDynamo', 'Octave Fuzz', 'Modular DAW') { [void](Run "$pf\$p\unins000.exe" $q) }; Start-Sleep 3
Ok "uninstaller and its folders gone ($(Count))" (-not (Test-Path $pf) -and -not (Test-Path "$menu\uFx Audio"))
'- pictures of the windows'
InstallAll; MyFiles; Mk "$app\uFx Audio\Modular DAW\system-check-undo.xml" '<Undo><priority value="2"/></Undo>'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
function Shot($n) { Start-Sleep 2; $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds; $i = New-Object Drawing.Bitmap $b.Width, $b.Height; [Drawing.Graphics]::FromImage($i).CopyFromScreen(0, 0, 0, 0, $i.Size); $i.Save("$PWD\out\$n.png") }
Start-Process $exe; Start-Sleep 4; $sh = New-Object -ComObject WScript.Shell; [void]$sh.AppActivate('uFx Uninstaller'); Start-Sleep 1
$sh.SendKeys('{HOME}'); $sh.SendKeys(' '); Shot 1; $sh.SendKeys('%n'); Start-Sleep 4; $sh.SendKeys('{DOWN}'); Shot 2; $sh.SendKeys('%n'); Shot 3; $sh.SendKeys('%r'); Start-Sleep 12; Shot 4
Ok 'the wizard, clicked through, removed the products and saved the library' ((-not (Test-Path "$cf\uFx Audio")) -and (Test-Path "$desk\*(2).zip") -and (Test-Path "$docs\Modular DAW\Sessions\Song\session.mdaw") -and -not (Test-Path "$docs\uFx Presets"))
Get-Process | Where-Object MainWindowTitle | ForEach-Object { "$($_.Name): $($_.MainWindowTitle)" }
if ($script:bad) { "$script:bad FAILED"; exit 1 } else { 'ALL PASSED' }
