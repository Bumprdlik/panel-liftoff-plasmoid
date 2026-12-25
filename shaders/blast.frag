#version 440
// SPDX-License-Identifier: GPL-2.0-or-later
// An explosion of a rocket: soft puffs that burst out hot, cool down to black smoke and rise.
// Everything is a function of the age, so any moment can be drawn.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // Seconds since the first flash
    float age;
    // When the fuel on the ground goes off; never (1000) for an explosion in the air
    float groundAt;
    // 1 = the whole rocket on the pad, less for an almost empty one
    float power;
    vec2 size;
    // The rocket from its engines to the place of the first flash; x from the middle, y up from the bottom
    vec2 base;
    vec2 tip;
};

const int FLAMES = 12;
const int GROUND = 14;
const int BALL = 17;
const int COLUMN = 9;

float random(vec2 cell)
{
    vec3 p = fract(cell.xyx * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}

float noise(vec2 p)
{
    vec2 cell = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(random(cell), random(cell + vec2(1, 0)), f.x),
               mix(random(cell + vec2(0, 1)), random(cell + vec2(1, 1)), f.x), f.y);
}

// Round lumps with sharp creases between them, like a cauliflower
float billow(vec2 p)
{
    float n = 0.62 * abs(2.0 * noise(p) - 1.0);
    p = mat2(1.6, 1.2, -1.2, 1.6) * p + 7.3;
    n += 0.27 * abs(2.0 * noise(p) - 1.0);
    p = mat2(1.6, 1.2, -1.2, 1.6) * p + 3.1;
    n += 0.14 * abs(2.0 * noise(p) - 1.0);
    p = mat2(1.6, 1.2, -1.2, 1.6) * p + 5.7;
    return n + 0.08 * abs(2.0 * noise(p) - 1.0);
}

vec3 fire(float heat)
{
    vec3 c = mix(vec3(0.20, 0.03, 0.01), vec3(0.78, 0.17, 0.02), smoothstep(0.08, 0.32, heat));
    c = mix(c, vec3(1.0, 0.50, 0.08), smoothstep(0.28, 0.55, heat));
    c = mix(c, vec3(1.0, 0.82, 0.32), smoothstep(0.5, 0.78, heat));
    return mix(c, vec3(1.0, 0.98, 0.86), smoothstep(0.78, 1.0, heat));
}

// Where the puff is, how big, how hot and how thick. The first ones are in front.
void puff(int i, out vec2 c, out float r, out float heat, out float thick)
{
    float u = random(vec2(i, 11));
    float v = random(vec2(i, 47));
    float w = random(vec2(i, 83));
    float a;
    if (i < FLAMES) {
        // What burns on the ground to the end, one flame after another
        float period = 1.1 + 0.7 * u;
        float since = age - groundAt - 0.5;
        a = mod(since + 5.0 * v, period) / period;
        float left = smoothstep(0.8, 2.8, since) * (1.0 - 0.75 * smoothstep(3.0, 10.0, age));
        c = vec2(base.x + (w - 0.5) * (46.0 - 26.0 * a) * power, 4.0 + 34.0 * a * power * left);
        r = (3.0 + 8.0 * power * left) * (1.0 - 0.7 * a);
        heat = 0.95 - 0.6 * a;
        thick = 0.9 * left * smoothstep(0.0, 0.15, a) * (1.0 - smoothstep(0.65, 1.0, a));
        return;
    }
    i -= FLAMES;
    if (i < GROUND) {
        // The fuel on the ground: runs to the sides and then lifts
        a = max(0.0, age - groundAt - 0.35 * v);
        float side = (float(i) + 0.5) / float(GROUND) * 2.0 - 1.0;
        float burst = 1.0 - exp(-a / 0.55);
        r = power * (9.0 + 19.0 * burst + 1.6 * a) * (1.15 - 0.45 * abs(side));
        c = vec2(base.x + side * 62.0 * power * burst - 2.5 * a, r * (0.55 + 0.5 * u * burst) + (3.0 + 13.0 * w * (1.0 - abs(side))) * a);
        heat = 1.12 * exp(-a / (1.5 + 1.3 * w));
        thick = smoothstep(0.0, 0.12, a) * (1.0 - smoothstep(4.0 + 2.5 * u, 8.5, a));
        return;
    }
    i -= GROUND;
    if (i < BALL) {
        // The first ball. It starts at the top and runs down along the tanks.
        float along = float(i) / float(BALL - 1);
        along = 1.0 - along * along;
        a = max(0.0, age - (1.0 - along) * (groundAt > 100.0 ? 0.5 : groundAt) * 0.9 - 0.1 * v);
        float burst = 1.0 - exp(-a / 0.42);
        float turn = 6.2832 * fract(float(i) * 0.618034);
        r = power * (7.0 + 20.0 * burst + 2.6 * a);
        c = mix(base, tip, along) + vec2(cos(turn), 0.8 * sin(turn)) * (10.0 + 22.0 * u) * power * burst;
        // Hot gas goes up, faster in the middle, so the ball turns into a mushroom
        c.y += (9.0 + 13.0 * w) * a * (1.0 - exp(-a / 1.1));
        c.x -= 2.5 * a;
        heat = 1.18 * exp(-a / (1.5 + 1.5 * v));
        thick = smoothstep(0.0, 0.08, a) * (1.0 - smoothstep(4.5 + 2.0 * u, 9.0, a));
        return;
    }
    i -= BALL;
    // Black smoke from the burning rest
    a = max(0.0, age - groundAt - 1.0 - 0.85 * float(i));
    r = power * (9.0 + 15.0 * (1.0 - exp(-a / 2.0)) + 1.5 * a);
    c = vec2(base.x + (u - 0.5) * 20.0 - 4.5 * a, 12.0 + 21.0 * a);
    heat = 0.5 * exp(-a / 0.8);
    thick = 0.9 * smoothstep(0.0, 0.5, a) * (1.0 - smoothstep(4.0, 8.0, a));
}

void main()
{
    vec2 p = vec2((qt_TexCoord0.x - 0.5) * size.x, (1.0 - qt_TexCoord0.y) * size.y);

    // How much light the fire gives, and from where
    float first = exp(-age / 1.3);
    float second = age > groundAt ? exp(-(age - groundAt) / 1.6) : 0.0;
    float shine = max(first, second);
    vec2 lamp = mix(vec2(base.x, 16.0), tip, first / (first + second + 0.25));

    vec3 color = vec3(0.0);
    float clear = 1.0;
    for (int i = 0; i < FLAMES + GROUND + BALL + COLUMN && clear > 0.02; ++i) {
        vec2 c;
        float r, heat, thick;
        puff(i, c, r, heat, thick);
        vec2 d = (p - c) / max(r, 0.01);
        if (i < FLAMES) {
            // Tongues that lick upwards
            d.x += 0.55 * (noise(vec2(p.y / 9.0 - 5.0 * age, float(i) * 5.0)) - 0.5) * (1.0 + d.y);
            d *= vec2(1.25 + 0.35 * d.y, 0.5);
        }
        if (thick <= 0.0 || dot(d, d) > 2.2) {
            continue;
        }
        // The lumps roll outwards
        float lumps = billow(d * (1.25 - 0.12 * min(age, 4.0)) + vec2(17.0 * float(i), -0.35 * age));
        float away = length(d) + 0.5 * (0.42 - lumps);
        float dense = thick * (1.0 - smoothstep(i < FLAMES ? 0.5 : 0.76, 1.0, away));
        if (dense <= 0.0) {
            continue;
        }
        float hot = heat * (0.66 + 0.85 * lumps) - 0.55 * (1.0 - heat) * (1.0 - lumps) - 0.14 * away * away;
        // Smoke: light from the sky above, from the fire on the side that faces it
        float sky = max(0.0, 0.42 + 0.5 * d.y - 0.28 * d.x);
        vec3 soot = vec3(0.085, 0.08, 0.085) + vec3(0.30, 0.29, 0.30) * sky * (0.2 + 1.3 * lumps);
        vec2 to = lamp - p;
        float facing = 0.5 + 0.5 * dot(normalize(to + 0.001), -normalize(-d + 0.001));
        soot += vec3(1.0, 0.36, 0.08) * (0.10 + 0.75 * shine) * facing * (0.4 + lumps) * exp(-length(to) / 60.0);
        vec3 own = mix(soot, fire(hot), smoothstep(0.05, 0.26, hot));
        color += clear * dense * own;
        clear *= 1.0 - dense;
    }

    // No straight line where the fire meets the ground
    float edge = smoothstep(0.0, 5.0, p.y - 4.0 * noise(vec2(p.x / 5.0, 2.0 * age)));
    // and the smoke thins out high above
    edge *= 1.0 - smoothstep(size.y - 110.0, size.y - 5.0, p.y);
    color *= edge;
    clear = mix(1.0, clear, edge);

    // The flash and the glow around the fire only add light
    float far = length(p - lamp);
    // Fades out before the edges of the picture
    float near = 1.0 - smoothstep(50.0, 115.0, far);
    float flash = exp(-age * 5.0) * smoothstep(0.0, 0.04, age) + 0.6 * second * second * second;
    color += vec3(1.0, 0.55, 0.22) * 0.55 * power * shine * exp(-far / 55.0) * near * (0.35 + 0.65 * clear);
    color += vec3(1.0, 0.93, 0.80) * 1.5 * power * flash * exp(-far * far / 1800.0) * near;
    float cover = 1.0 - clear;
    color = min(color, 1.0);
    fragColor = vec4(color, max(cover, 0.6 * max(color.r, max(color.g, color.b)) * (1.0 - cover))) * qt_Opacity;
}
