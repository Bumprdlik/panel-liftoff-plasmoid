#!/usr/bin/env bash
# Compiles the shaders; needs qsb from qt6-shadertools
cd "$(dirname "$0")" || exit 1
for shader in shaders/*.frag shaders/*.vert; do
    /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "package/contents/$shader.qsb" "$shader" || exit 1
done
