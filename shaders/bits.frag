#version 440
// See bits.vert
//
// SPDX-License-Identifier: GPL-2.0-or-later
layout(location = 0) in vec2 across;
layout(location = 1) in vec4 look;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float kind;
    float count;
    float wide;
    float tall;
    float ground;
    float burn;
    vec2 camera;
    vec2 engine;
    vec4 place;
    float until;
};

void main() {
    // Between two squares
    if (mod(floor(across.x), 2.0) > 0.5) {
        discard;
    }
    float d = length(2.0 * vec2(fract(across.x), across.y) - 1.0);
    vec3 color;
    float a;
    if (look.z > 1.5) {
        color = vec3(0.78, 0.62, 0.68) + look.x * vec3(0.22, 0.1, -0.25);
        a = 1.0;
    } else if (look.z > 0.5) {
        color = vec3(1.0);
        a = 1.0 - smoothstep(0.6, 1.0, d);
    } else {
        color = mix(mix(vec3(0.639, 0.616, 0.643), vec3(0.78, 0.46, 0.24), look.w), vec3(1.0, 0.745, 0.471), clamp(look.x, 0.0, 1.0));
        a = d < 0.45 ? mix(1.0, 0.62, d / 0.45) : d < 0.8 ? mix(0.62, 0.14, (d - 0.45) / 0.35) : 0.14 * max(0.0, (1.0 - d) / 0.2);
    }
    a *= look.y * qt_Opacity;
    fragColor = vec4(color * a, a);
}
