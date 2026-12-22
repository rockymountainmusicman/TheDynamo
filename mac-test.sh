#!/bin/bash
set -u; bad=0; mkdir -p out; ok(){ if eval "$2"; then echo "  ok   $1"; else echo "  FAIL $1"; bad=1; fi; }
echo "- build two installers"
pkgutil --expand-full real/TheDynamo-Mac.pkg x; find x -maxdepth 4 | head -20
rel=$PWD/rel; mkdir -p "$rel/VST3" "$rel/AU" rel2/{VST3,AU,Standalone}
cp -R "$(find x -name TheDynamo.vst3 -type d | head -1)" "$rel/VST3/"; cp -R "$(find x -name TheDynamo.component -type d | head -1)" "$rel/AU/"
O="Octave Fuzz"; cp -R "$rel/VST3/TheDynamo.vst3" "rel2/VST3/$O.vst3"; cp -R "$rel/AU/TheDynamo.component" "rel2/AU/$O.component"
osacompile -o "rel2/Standalone/$O.app" -e 'delay 1'
for b in "rel2/VST3/$O.vst3" "rel2/AU/$O.component" "rel2/Standalone/$O.app"; do /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.ufxaudio.octavefuzz" "$b/Contents/Info.plist" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string com.ufxaudio.octavefuzz" "$b/Contents/Info.plist"; done
(cd TheDynamo && bash installer/mac/make-pkg.sh "$rel" TheDynamo "TheDynamo" 1.0.0) > out/pkg1.log 2>&1 || { tail -20 out/pkg1.log; exit 1; }
(cd OctaveFuzz && bash installer/mac/make-pkg.sh "$OLDPWD/rel2" OctaveFuzz "$O" 1.0.0) > out/pkg2.log 2>&1 || { tail -20 out/pkg2.log; exit 1; }
inst(){ sudo installer -pkg TheDynamo/dist/TheDynamo-Mac.pkg -target / | tail -1; sudo installer -pkg OctaveFuzz/dist/OctaveFuzz-Mac.pkg -target / | tail -1; }
P=/Library/Audio/Plug-Ins; A="/Applications/uFx Audio"; U="$A/uFx Uninstaller.app"; T="$U/Contents/Resources/uninstall.sh"
mk(){ mkdir -p "$(dirname "$1")"; echo x > "$1"; }; D=$HOME/Documents; L=$HOME/Library
mine(){ mk "$D/uFx Presets/$O/Lead ü 100%.ufxpreset"; mk "$D/uFx Presets/TheDynamo/a.ufxpreset"; mk "$L/Application Support/$O/$O.settings"; mk "$D/The Workshop/Pack/r.wrig"; mk "$L/The Workshop/IRs/cab.wav"; mk "$L/The Workshop/NAMs/amp.nam"
  mk "$D/Modular DAW/Sessions/Song/session.mdaw"; mk "$D/Modular DAW/Sessions/Song/Reel 1/take.wav"; mk "$L/uFx Audio/Modular DAW/recent.txt"; }
inst; mine
sudo mkdir -p "$P/VST3/Other.vst3/Contents" "$P/VST3/Oxyde.vst3/Contents" "$P/Components/Other.component"; sudo touch "$P/VST3/Other.vst3/Contents/x"; mk "$D/letter.txt"; mk "$L/uFx Audio/Ridgeline 16/layout.xml"
others(){ [ -f "$P/VST3/Other.vst3/Contents/x" ] && [ -d "$P/VST3/Oxyde.vst3" ] && [ -d "$P/Components/Other.component" ] && [ -f "$D/letter.txt" ] && [ -f "$L/uFx Audio/Ridgeline 16/layout.xml" ]; }
ok "app is in Applications / uFx Audio" '[ -d "$U" ]'; codesign --verify --deep --strict "$U" && echo "  ok   signature holds"
ok "one receipt" '[ "$(pkgutil --pkgs | grep -c com.ufxaudio.uninstaller)" = 1 ]'; ls -la "$A" "$HOME/Desktop"; bash "$T" list
sudo cp -R "$P/VST3/uFx Audio/TheDynamo.vst3" "$P/VST3/"
run(){ osascript "$U/Contents/Resources/Scripts/main.scpt" "$T" "$@"; }
echo "- one product, files kept"; run keep keep OctaveFuzz
ok "Octave Fuzz gone" '[ ! -e "$P/VST3/uFx Audio/$O.vst3" ] && [ ! -e "$P/Components/$O.component" ] && [ ! -e "$A/$O.app" ] && [ ! -L "$HOME/Desktop/$O" ] && [ ! -e "$L/Application Support/$O" ] && ! pkgutil --pkgs | grep octavefuzz'
ok "TheDynamo, presets, uninstaller and others stay" '[ -d "$P/VST3/uFx Audio/TheDynamo.vst3" ] && [ -d "$P/Components/TheDynamo.component" ] && [ -d "$U" ] && [ -f "$D/uFx Presets/$O/Lead ü 100%.ufxpreset" ] && others'
echo "- a zip that cannot be made stops it"; chmod 000 "$D/Modular DAW/Sessions/Song/Reel 1/take.wav"; run zip zip all; echo "  exit code $?"; chmod 644 "$D/Modular DAW/Sessions/Song/Reel 1/take.wav"
ok "nothing removed" '[ -d "$P/VST3/uFx Audio/TheDynamo.vst3" ] && [ -f "$L/The Workshop/IRs/cab.wav" ] && ! ls "$HOME"/Desktop/*.zip 2>/dev/null'
echo "- pictures"; open "$U"; sleep 6; screencapture -x out/1.png; osascript -e 'tell application "System Events" to keystroke return' && sleep 3 && screencapture -x out/2.png; pkill -f "uFx Uninstaller.app/Contents/MacOS"; sleep 1
echo "- everything, in a zip"; inst; cp "$T" /tmp/u.sh; run zip zip all
Z="$(ls "$HOME"/Desktop/*.zip)"; python3 -I - "$Z" <<'PY'
import sys, zipfile
for i in zipfile.ZipFile(sys.argv[1]).infolist(): print("     ", i.filename, i.file_size, hex(i.flag_bits))
PY
mkdir z; ditto -x -k "$Z" z; ok "zip holds all of it" '[ -f "z/App data/The Workshop/NAMs/amp.nam" ] && [ -f "z/Documents/Modular DAW/Sessions/Song/Reel 1/take.wav" ] && [ "$(ls "z/Documents/uFx Presets/$O")" = "Lead ü 100%.ufxpreset" ] && [ -f "z/Documents/The Workshop/Pack/r.wrig" ]'
ok "plugins, app, uninstaller and receipts gone" '[ ! -e "$P/VST3/uFx Audio" ] && [ ! -e "$P/VST3/TheDynamo.vst3" ] && [ ! -e "$A" ] && ! pkgutil --pkgs | grep com.ufxaudio'
ok "own files moved out" '[ ! -e "$D/uFx Presets" ] && [ ! -e "$D/Modular DAW" ] && [ ! -e "$L/The Workshop" ] && [ ! -e "$L/uFx Audio/Modular DAW" ]'; sudo ls "$HOME/.Trash"
ok "nothing else touched" others
echo "- clicked through, with the password question"
inst; mine; rm -f "$HOME"/Desktop/*.zip; sudo dscl . -passwd /Users/$USER test1234 2>&1 || sudo sysadminctl -resetPasswordFor $USER -newPassword test1234 2>&1 | tail -1
sudo env -i /bin/bash "$T" show system TheDynamo | grep -q TheDynamo; ok "works as root without a home folder" "[ $? = 0 ]"
open "$U"; sleep 4
se(){ osascript -e "tell application \"System Events\" to $1" 2>&1; sleep 2; }
btn(){ se "tell process \"uFx Uninstaller\" to click button \"$1\" of window 1"; }
se 'keystroke "Ever"'; screencapture -x out/c1.png; btn Next; screencapture -x out/c2.png; btn "Save in a zip"; screencapture -x out/c3.png; btn Keep; screencapture -x out/c4.png; btn Remove; sleep 3; screencapture -x out/c5.png
se 'keystroke "test1234"'; se 'keystroke return'; sleep 8; screencapture -x out/c6.png; se 'keystroke "test1234"'; se 'keystroke return'; sleep 5; screencapture -x out/c7.png
ok "clicked: products gone, zip made, sessions kept" '[ ! -e "$P/VST3/uFx Audio" ] && [ ! -e "$A" ] && ls "$HOME"/Desktop/*.zip && [ ! -e "$L/The Workshop/IRs" ] && [ -f "$D/Modular DAW/Sessions/Song/session.mdaw" ]'
[ $bad = 0 ] && echo ALL PASSED; exit $bad
