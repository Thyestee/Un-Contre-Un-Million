#!/usr/bin/env bash
# Exports the Windows game (zip) and the launcher into build/.
#   GODOT=path/to/godot tools/build.sh v0.1.0
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="${1:-dev}"
GODOT="${GODOT:-godot}"

rm -rf build
mkdir -p build/jeu
touch build/.gdignore

# Stamp the version for the duration of the export only.
cp project.godot build/project.bak
cp launcher/project.godot build/launcher.bak
restore() { cp build/project.bak project.godot; cp build/launcher.bak launcher/project.godot; }
trap restore EXIT
sed -i "s|^config/version=.*|config/version=\"$VERSION\"|" project.godot launcher/project.godot

# The two projects are independent, so export them side by side.
build_game() {
	"$GODOT" --headless --path . --import
	"$GODOT" --headless --path . --export-release Windows build/jeu/Un-Contre-Un-Million.exe
}
build_launcher() {
	"$GODOT" --headless --path launcher --import
	"$GODOT" --headless --path launcher --export-release Windows ../build/Un-Contre-Un-Million-Lanceur.exe
}
build_game > build/jeu.log 2>&1 & game=$!
build_launcher > build/lanceur.log 2>&1 & launcher=$!
fail=0
wait $game || fail=1
wait $launcher || fail=1

# Godot can exit 0 after a failed export, so check the files and the log too.
for f in build/jeu/Un-Contre-Un-Million.exe build/Un-Contre-Un-Million-Lanceur.exe; do
	[ -s "$f" ] || { echo "Manquant : $f"; fail=1; }
done
if grep -E "SCRIPT ERROR|SHADER ERROR|Parse Error" build/jeu.log build/lanceur.log; then fail=1; fi
if [ $fail -ne 0 ]; then cat build/jeu.log build/lanceur.log; exit 1; fi

if command -v zip >/dev/null; then
	(cd build/jeu && zip -q -r ../Un-Contre-Un-Million-windows.zip .)
else
	powershell -NoProfile -Command "Compress-Archive -Path build/jeu/* -DestinationPath build/Un-Contre-Un-Million-windows.zip -Force"
fi
ls -la build/*.zip build/*.exe
