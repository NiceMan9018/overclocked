#include "glsl/lib/color.glsl"
// From light to what a screen can show.

const float EXPOSURE = 0.62;

// A smooth curve through black and white, steep in the middle: x (a x + b) / (x (c x + d) + e).
const float A = 2.51;
const float B = 0.03;
const float C = 2.43;
const float D = 0.59;
const float E = 0.14;

vec3 toPicture(vec3 light) {
    vec3 x = light * EXPOSURE;
    vec3 c = clamp(x * (A * x + B) / (x * (C * x + D) + E), 0.0, 1.0);
    return toScreen(c);
}
