#include "glsl/lib/color.glsl"
// The colours of the day: sun, moon and sky from the height of the sun. All in linear light, where a white
// surface under the noon sun is about 3.

const vec3 MOON_LIGHT = vec3(0.42, 0.62, 1.00) * 0.20;

const vec3 DAY_ZENITH = vec3(0.20, 0.40, 0.84);
const vec3 DAY_HORIZON = vec3(0.80, 0.95, 1.24);
const vec3 NIGHT_ZENITH = vec3(0.008, 0.016, 0.029);
const vec3 NIGHT_HORIZON = vec3(0.052, 0.073, 0.106);

// 1 by day, 0 at night.
float dayAmount() {
    return smoothstep(-0.14, 0.16, frame.sunDirection.y);
}

// 1 while the sun is at the horizon.
float duskAmount() {
    float height = frame.sunDirection.y;
    return smoothstep(-0.20, -0.02, height) * (1.0 - smoothstep(0.04, 0.55, height));
}

// 0 in the golden hour, 1 once the sun touches the horizon and after that: the air loses its light then.
float sunkAmount() {
    return 1.0 - smoothstep(0.0, 0.15, frame.sunDirection.y);
}

// White sunlight after its way through the air, which is longer the lower the sun stands: blue is lost first.
vec3 sunColor() {
    float air = 1.0 / (max(frame.sunDirection.y, 0.0) + 0.08);
    return exp(-vec3(0.018, 0.118, 0.310) * air);
}

// Of any world. sky: height of the sun, brightness of the moon, rain, 1 with a sky.
vec3 sunOrMoon(vec3 sun, vec4 sky, bool isSun) {
    vec3 moon = MOON_LIGHT * (0.35 + 0.65 * sky.y) * smoothstep(0.0, 0.14, -sky.x);
    return (isSun ? sun : moon) * (1.0 - 0.92 * sky.z) * sky.w;
}

// This one.
vec4 skyHere() {
    return vec4(frame.sunDirection.y, frame.moonBrightness, frame.rain, frame.hasSky);
}

// Sunlight in the air, or moonlight; both are gone when the one takes over from the other.
vec3 directLight() {
    return sunOrMoon(sunColor() * 2.9 * smoothstep(-0.01, 0.07, frame.sunDirection.y), skyHere(), frame.sunIsLight > 0.5);
}

// The same on surfaces: nearly white at noon, golden long before the evening, red at the end. The moon's shadows are faint.
vec3 surfaceLight(vec4 sky, bool isSun) {
    float height = sky.x;
    vec3 sun = mix(vec3(4.05, 1.60, 0.45), vec3(4.10, 3.05, 1.85), clamp((height - 0.24) / 0.38, 0.0, 1.0));
    sun *= mix(vec3(1.0, 0.70, 0.20), vec3(1.0), smoothstep(0.04, 0.24, height)) * (1.0 - vec3(0.26, 0.16, 0.20) * smoothstep(0.62, 0.78, height));
    return sunOrMoon(sun * smoothstep(0.0, 0.07, height), sky, isSun) * (isSun ? 1.0 : 0.67);
}

vec3 surfaceLight() {
    return surfaceLight(skyHere(), frame.sunIsLight > 0.5);
}

// What a surface that faces up gets from all of the sky.
vec3 skyLight(vec4 sky) {
    float height = sky.x;
    vec3 light = mix(vec3(0.10, 0.14, 0.235), vec3(0.30, 0.30, 0.36), smoothstep(-0.20, 0.02, height));
    light = mix(light, vec3(0.60, 0.75, 0.94 + 0.30 * clamp((height - 0.24) / 0.5, 0.0, 1.0)), smoothstep(0.02, 0.24, height));
    return light * mix(vec3(1.0), vec3(0.50, 0.43, 0.32), sky.z);
}

vec3 skyLight() {
    return skyLight(skyHere()) * (1.0 - 0.5 * frame.thunder);
}

// The air of the Nether has its biome's hue; lava below lights it. lava: 1 right above that, 0 far from it.
vec3 netherHaze(vec3 fog, float lava) {
    fog = max(fog, 0.004);
    vec3 hue = toLinear(fog / max(fog.r, max(fog.g, fog.b)));
    return (hue * vec3(0.085, 0.080, 0.110) + vec3(0.014, 0.026, 0.026)) + vec3(0.46, 0.205, 0.055) * lava;
}

vec3 netherHaze(float lava) {
    return netherHaze(frame.fogColor, lava);
}

// The sky without sun, moon and stars, as a table that is filled once a frame: x from the side of the sky the sun
// is on to the opposite one, y from straight down to straight up. Both are finest where most happens.
const vec2 SKY_TABLE = vec2(128.0, 64.0);

vec2 horizontal(vec3 direction) {
    return normalize(direction.xz + vec2(1.0e-5, 0.0));
}

vec2 skyPlace(vec3 direction) {
    float aside = sqrt(max(0.5 - 0.5 * dot(horizontal(direction), horizontal(frame.sunDirection)), 0.0));
    float up = 0.5 + 0.5 * sign(direction.y) * sqrt(abs(direction.y));
    return (vec2(aside, up) * (SKY_TABLE - 1.0) + 0.5) / SKY_TABLE;
}

vec3 skyDirection(vec2 place) {
    vec2 p = (place * SKY_TABLE - 0.5) / (SKY_TABLE - 1.0);
    float up = p.y * 2.0 - 1.0;
    up *= abs(up);
    float towards = 1.0 - 2.0 * p.x * p.x;
    vec2 sun = horizontal(frame.sunDirection);
    vec2 flat_ = sun * towards + vec2(-sun.y, sun.x) * sqrt(max(1.0 - towards * towards, 0.0));
    flat_ *= sqrt(max(1.0 - up * up, 0.0));
    return vec3(flat_.x, up, flat_.y);
}
