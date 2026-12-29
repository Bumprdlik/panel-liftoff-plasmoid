#version 440
// Flame of an engine on the desktop: narrow and bright in thick air, wide and pale high up
//
// SPDX-License-Identifier: GPL-2.0-or-later
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float thin;
    float wide;   // of the nozzle, as a part of the width of the item
    float methane; // 0 = the orange flame of kerosene, 1 = violet
    float core;   // the white jet in the middle
};

void main() {
    float y = qt_TexCoord0.y;
    float x = abs(2.0 * qt_TexCoord0.x - 1.0);
    // The gas swells behind the nozzle and closes again
    float bulge = 1.1 + 3.4 * thin;
    float left = 1.0 - y;
    float half_ = wide * (left * left * left + 3.0 * bulge * left * left * y + 3.0 * bulge * left * y * y + 0.35 * bulge * y * y * y);
    float soft = max(fwidth(x) * 1.5, 0.12 * half_ * (0.3 + y));
    float body = (1.0 - smoothstep(half_ - soft, half_ + 0.2 * soft, x)) * (0.75 - 0.35 * thin);
    vec4 color = y < 0.3 ? mix(vec4(1.0, 0.886, 0.69, 1.0), vec4(1.0, 0.604, 0.29, 0.88), y / 0.3)
                         : mix(vec4(1.0, 0.604, 0.29, 0.88), vec4(0.816, 0.376, 0.188, 0.0), (y - 0.3) / 0.7);
    color.rgb = mix(color.rgb, vec3(0.86, 0.62, 1.0) * (1.0 - 0.25 * y), methane * smoothstep(0.0, 0.5, y));
    vec4 sum = vec4(color.rgb, 1.0) * color.a * body;
    // The white core
    float w = wide * 0.64 * (1.0 - 0.5 * y);
    float jet = core * (1.0 - smoothstep(w - fwidth(x), w + fwidth(x), x)) * max(0.0, 1.0 - 2.0 * y);
    sum = vec4(1.0, 0.97, 0.92, 1.0) * jet + sum * (1.0 - jet);
    fragColor = sum * qt_Opacity;
}
