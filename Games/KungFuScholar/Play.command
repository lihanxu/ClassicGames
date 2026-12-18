#!/bin/zsh
# Launch a manual play session with the locally installed Godot editor.
set -eu
cd "${0:A:h}"
engine="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$engine" ]]; then
    print -u2 '需要安装 Godot 4.8，或设置 GODOT 为可执行文件路径。'
    exit 1
fi
if [[ ! -d GodotProject/.godot/imported ]]; then
    "$engine" --headless --path GodotProject --import
fi
exec "$engine" --path GodotProject
