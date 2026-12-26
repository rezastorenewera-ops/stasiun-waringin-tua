#!/bin/bash
# linux/buat.sh   -> linux/hasil/StasiunWaringinTua_v<version>_Linux.tar.gz
set -e; cd "$(dirname "$0")/.."; v=$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot); tools/export_game.sh Linux linux/hasil/StasiunWaringinTua; tar czf linux/hasil/StasiunWaringinTua_v${v}_Linux.tar.gz -C linux/hasil StasiunWaringinTua; ls -la linux/hasil
