#version 440
// The many small things of the desktop flight: smoke, dust, clouds, stars and waves. Each is a square,
// and where it is at the time t is calculated here, so that the processor has nothing to do with them.
// The mesh has two columns of points for each square; bits.frag leaves out what is between the squares.
//
// SPDX-License-Identifier: GPL-2.0-or-later
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 across;
layout(location = 1) out vec4 look; // lit, opacity, 1 = sharp dot, 2 = wave, how orange the smoke is
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float kind;   // 0 trail, 1 smoke of the pad, 2 dust of the landing, 4 cloud, 5 stars, 6 waves, 7 burning pieces
    float count;
    float wide;
    float tall;
    float ground;
    float burn;   // how strong the engines are
    vec2 camera;
    vec2 engine;
    vec4 place;   // depends on the kind, see Flight.qml
    float until;  // trail: seconds after the liftoff when it ends; burning pieces: the ground
};

const float RAD = 0.01745329252;

float ramp(float a, float b, float x) { return smoothstep(a, b, x); }

// The same way up as in course.js: speed and tilt of the rocket a seconds after the liftoff
vec2 speed(float a) {
    float v = 9.0 * a + 1.05 * a * a;
    float turn = 58.0 * RAD * ramp(3.0, 17.0, a);
    return v * vec2(sin(turn), cos(turn));
}

void trail(float i, out vec2 at, out float r, out float lit, out float alpha) {
    // One for every 10 units of the way
    float way = 10.0 * (i + 1.0);
    float a = min(17.0, sqrt(way / 4.5));
    for (int k = 0; k < 5; ++k) {
        a -= (4.5 * a * a + 0.35 * a * a * a - way) / (9.0 * a + 1.05 * a * a);
    }
    vec2 from = vec2(0.0);
    const int STEPS = 24;
    float d = a / float(STEPS);
    for (int k = 0; k <= STEPS; ++k) {
        from += speed(d * float(k)) * (k == 0 || k == STEPS ? 1.0 : mod(float(k), 2.0) > 0.5 ? 4.0 : 2.0) * d / 3.0;
    }
    float age = t - 5.0 - a;
    float u = 2.0 * fract(i * 0.7548776662) - 1.0;
    float turn = 58.0 * RAD * ramp(3.0, 17.0, a);
    // place.z = 1 for the three stages of Falcon Heavy, 2.2 for the thick smoke of the solid boosters of SLS
    r = 2.6 * (1.0 + 0.45 * place.z) * (4.0 + 9.0 * (1.0 - exp(-max(age, 0.0) / 3.5)) + 0.45 * age) * (1.0 + 0.2 * u);
    at = vec2(place.x + from.x - sin(turn) * place.w + age * (5.0 * sin(from.y / 240.0) + 1.5 * u),
              ground - from.y - place.w + cos(turn) * place.w + 15.6);
    lit = exp(-max(age, 0.0) * 1.6);
    alpha = age <= 0.0 || a > min(17.0, until) ? 0.0 : (0.17 + 0.14 * lit) * 1.5 * exp(-age / 15.0) * min(1.0, age * 5.0) * (1.0 - 0.75 * ramp(1000.0, 2700.0, from.y)) * (1.0 + 1.1 * ramp(1.6, 2.2, place.z));
}

void main() {
    float column = floor(qt_MultiTexCoord0.x * (2.0 * count - 1.0) + 0.5);
    float i = floor(column / 2.0);
    vec2 corner = vec2(mod(column, 2.0), qt_MultiTexCoord0.y);
    float side = mod(i, 2.0) < 0.5 ? -1.0 : 1.0;
    float u = fract(i * 0.754877);
    float v = fract(i * 0.618034);

    vec2 at = vec2(0.0);
    vec2 size = vec2(0.0);
    float r = 0.0, lit = 0.0, alpha = 0.0, form = 0.0, rust = 0.0;
    bool inWorld = true;

    if (kind < 0.5) {
        trail(i, at, r, lit, alpha);
    } else if (kind < 1.5) {
        // place: pad, light, how orange it is
        float age = t - 4.0 - 2.2 * u;
        r = 18.0 + 66.0 * (1.0 - exp(-max(age, 0.0) / 2.4)) * (0.6 + 0.6 * v);
        at = vec2(place.x + side * (18.0 + 190.0 * v) * (1.0 - exp(-age / 1.6)) + age * 3.0, ground - 0.5 * r * u - age * 2.2 * u);
        lit = 0.9 * place.y;
        rust = place.z;
        alpha = age > 0.0 ? 0.3 * exp(-age / 5.0) : 0.0;
    } else if (kind < 2.5) {
        // place: landing zone, light, time of the landing, height of the deck
        float age = t - place.z + 1.3 - 0.9 * v;
        r = 10.0 + 30.0 * (1.0 - exp(-max(age, 0.0) / 1.5));
        at = vec2(place.x + side * (12.0 + 130.0 * v) * (1.0 - exp(-age / 1.1)), ground - place.w - 0.05 * r);
        lit = 0.85 * place.y;
        alpha = age > 0.0 ? 0.3 * exp(-age / 2.4) : 0.0;
    } else if (kind < 4.5) {
        // place: middle of the cloud, its height, how near it is, opacity. The nearer ones move faster.
        inWorld = false;
        u = fract(i * 0.618 + place.y * 0.0137);
        v = fract(i * 0.754 + place.y * 0.0071);
        r = 90.0 + 110.0 * v;
        size = vec2(r, 0.22 * r);
        at = vec2(place.x - camera.x * place.z + 900.0 * (u - 0.5) + 3.0 * t, ground + (camera.y - place.y) * place.z + 46.0 * (v - 0.5));
        lit = 0.6 * burn * exp(-distance(at, engine + vec2(-camera.x, camera.y)) / 210.0);
        alpha = place.w;
    } else if (kind < 5.5) {
        // Far away, so they hardly move
        inWorld = false;
        float far = 0.03 + 0.05 * fract(i * 0.37);
        at = vec2(mod(v * (wide + 180.0) - camera.x * far, wide + 180.0) - 90.0, mod(u * (tall + 100.0) + camera.y * far, tall + 100.0) - 50.0);
        r = mod(i, 6.0) < 0.5 ? 1.7 : 1.1;
        form = 1.0;
        alpha = (0.25 + 0.55 * fract(i * 0.43)) * ramp(900.0, 2600.0, camera.y) * (1.0 - ramp(0.32, 0.63, at.y / tall));
    } else if (kind > 6.5) {
        // place: where it blew up, the time, and the size. Each piece draws 12 puffs of smoke behind it.
        float piece = floor(i / 12.0);
        float back = i - 12.0 * piece;
        u = fract(piece * 0.618034);
        v = fract(piece * 0.754878);
        float pull = 34.0 * place.w;
        float rise = (18.0 + 62.0 * v) * place.w;
        float down = (rise + sqrt(rise * rise + 2.0 * pull * max(0.0, until - place.y))) / pull;
        float age = t - place.z - 0.045 * back;
        float fly = clamp(age, 0.0, down);
        at = place.xy + vec2((mod(piece, 2.0) < 0.5 ? -1.0 : 1.0) * (12.0 + 50.0 * u) * place.w * fly, 0.5 * pull * fly * fly - rise * fly);
        r = place.w * (back < 0.5 ? 0.9 + 0.9 * v : 0.8 + 0.2 * back);
        lit = 1.0 - 0.3 * back;
        alpha = age <= 0.0 ? 0.0 : back < 0.5 ? 1.0 - clamp((age - down) / 1.2, 0.0, 1.0) : age < down ? 0.45 - 0.032 * back : 0.0;
        alpha *= 1.0 - ramp(5.0, 7.0, age);
    } else {
        // place: where the sea begins
        inWorld = false;
        float depth = fract(i * 0.381966);
        float x = mod(v * (wide + 280.0) - camera.x, wide + 280.0) - 100.0;
        lit = burn * exp(-(ground - engine.y) / 200.0) * exp(-abs(camera.x + x - engine.x) / 170.0);
        size = vec2(7.0 + 15.0 * depth, 0.6 + 0.5 * depth);
        at = vec2(x + 5.0 * sin(t * 0.7 + i), ground + 6.0 + 38.0 * depth + camera.y);
        form = 2.0;
        alpha = camera.x + at.x - size.x < place.x + 60.0 + 3.0 * depth * 40.0 ? 0.0 : 0.16 + 0.1 * sin(t * 1.3 + i * 2.0) + 0.6 * lit;
    }
    if (size.x == 0.0) {
        size = vec2(r);
    }
    if (inWorld) {
        at += vec2(-camera.x, camera.y);
    }
    // Nothing to draw outside the picture
    if (alpha < 0.004 || at.x + size.x < 0.0 || at.x - size.x > wide || at.y + size.y < 0.0 || at.y - size.y > tall) {
        size = vec2(0.0);
        alpha = 0.0;
    }
    across = vec2(column, corner.y);
    look = vec4(lit, alpha, form, rust);
    gl_Position = qt_Matrix * vec4(at + (2.0 * corner - 1.0) * size, 0.0, 1.0);
}
