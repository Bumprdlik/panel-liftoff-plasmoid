#version 440
// Cold gas from a thruster that turns a stage: a pale cone that spreads and is gone in a moment
//
// SPDX-License-Identifier: GPL-2.0-or-later
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float power;
};

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void main() {
    // From the nozzle on the left; a weaker one does not reach so far
    float x = qt_TexCoord0.x / (0.45 + 0.55 * power);
    float y = 2.0 * qt_TexCoord0.y - 1.0;
    float half_ = 0.09 + 0.62 * qt_TexCoord0.x;
    float across = y / half_;
    float cone = exp(-2.4 * across * across) * smoothstep(1.0, 0.72, abs(y));
    float along = pow(max(0.0, 1.0 - x), 1.5);
    float gusts = 0.55 + 0.75 * noise(vec2(5.0 * qt_TexCoord0.x - 9.0 * t, 1.6 * across + 3.0));
    // The valves open and close quickly
    float valve = 0.72 + 0.28 * sin(t * 41.0) * sin(t * 23.0);
    float alpha = min(1.0, 1.15 * cone * along * mix(1.0, gusts, min(1.0, 3.0 * qt_TexCoord0.x)) * valve * min(1.0, 2.0 * power));
    fragColor = vec4(0.93, 0.96, 1.0, 1.0) * alpha * qt_Opacity;
}
