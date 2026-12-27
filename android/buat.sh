#!/bin/bash
# android/buat.sh [debug]   -> android/hasil/StasiunWaringinTua-<version>.apk
# The phone gets the light picture only, so it is built from a copy of game/ that holds just that, with textures in the phones' own formats (ASTC, ETC2).
# Release signing: KUNCI=<keystore> KUNCI_NAMA=<alias> KUNCI_SANDI=<password>. The key is not in the repository.
set -e; cd "$(dirname "$0")/.."; R=$PWD; T=$R/work/android/game; mkdir -p $T android/hasil; mode=${1:-release}
sync() { mkdir -p "$T/$1"; (cd game && find "$1" -type f | grep -vE "${2:-^$}" | xargs -d "\n" cp -u --parents -t "$T"); (cd "$T" && find "$1" -type f | while read -r f; do [ -e "$R/game/$f" ] || rm -f "$f"; done); }
sync lite; sync audio; sync core "core/main.tscn"; sync ui "icon.ico"; sync player "player.tscn"; sync master "master.tscn"
[ -z "$UJI" ] || sync tests; [ -n "$UJI" ] || rm -rf "$T/tests"
mkdir -p $T/assets; for f in clips explorer_skin rain_height; do cp -u game/assets/$f.res $T/assets/; done; cp game/export_presets.cfg $T/
# A separately signed test APK must never replace a player's original installation.
suffix=
if [ "${UJI_APK:-0}" = 1 ]; then
    suffix=-uji
    sed -i 's/^package\/unique_name=.*/package\/unique_name="id.waringintua.stasiun.uji"/;s/^package\/name=.*/package\/name="Stasiun Waringin Tua Uji"/' "$T/export_presets.cfg"
fi
# same project, but ASTC/ETC2 instead of the PC's formats
sed 's#^textures/default_filters#textures/vram_compression/import_etc2_astc=true\ntextures/vram_compression/import_s3tc_bptc=false\ntextures/default_filters#' game/project.godot > $T/project.godot.new; cmp -s $T/project.godot.new $T/project.godot && rm $T/project.godot.new || mv $T/project.godot.new $T/project.godot
timeout ${LIMIT:-900} godot --headless --path $T --import > work/android/impor.log 2>&1 || { tail -20 work/android/impor.log; exit 1; }; grep -E "SCRIPT ERROR|Parse Error|Error importing" work/android/impor.log && exit 1
[ "$2" = impor ] && exit 0
v=$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot); o=$R/android/hasil/StasiunWaringinTua-$v$suffix.apk; rm -f "$o" "$o.idsig"
if [ "$mode" = release ]; then : "${KUNCI:?isi KUNCI, KUNCI_NAMA, dan KUNCI_SANDI}"; export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$(realpath "$KUNCI") GODOT_ANDROID_KEYSTORE_RELEASE_USER=$KUNCI_NAMA GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$KUNCI_SANDI; fi
timeout ${LIMIT:-900} godot --headless --path $T --export-$mode Android "$o" > work/android/ekspor.log 2>&1 || { tail -20 work/android/ekspor.log; exit 1; }
grep -E "ERROR|SCRIPT" work/android/ekspor.log | head -20; [ -f "$o" ] || { tail -20 work/android/ekspor.log; exit 1; }
rm -f "$o.idsig"; ls -la "$o"
