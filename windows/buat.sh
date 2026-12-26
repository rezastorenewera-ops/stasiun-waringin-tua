#!/bin/bash
# windows/buat.sh   -> windows/hasil/StasiunWaringinTua_v<version>_Windows.zip
set -e; cd "$(dirname "$0")/.."; v=$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot); tools/export_game.sh Windows windows/hasil/StasiunWaringinTua; cd windows/hasil; rm -f *_Windows.zip; zip -qr StasiunWaringinTua_v${v}_Windows.zip StasiunWaringinTua; ls -la
