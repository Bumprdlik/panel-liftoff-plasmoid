#!/usr/bin/env bash
# Compiles the shader; needs qsb from qt6-shadertools
cd "$(dirname "$0")" || exit 1
/usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o package/contents/shaders/blast.frag.qsb shaders/blast.frag
