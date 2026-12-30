#include "glsl/lib/place.glsl"
// The surface of water: its slope along x and z, from one table laid over itself twice.
vec3 waveNormal(vec3 position, vec3 flat_, float amount) {
    vec2 place = worldPlace(position).xz;
    vec2 first = texture(waves, place * (1.0 / 32.0) + vec2(turns(150.0), turns(95.0)), -0.7).xy;
    // Turned and smaller, still a whole number of times into 4096 blocks.
    const mat2 TURN = mat2(3.0, -1.0, 1.0, 3.0);
    vec2 second = texture(waves, TURN * place * (1.0 / 64.0) + vec2(-turns(210.0), turns(130.0)), -0.7).xy;
    vec2 slope = first + (second * TURN) * (0.8 / 3.1623);
    return normalize(flat_ + vec3(-slope.x, 0.0, -slope.y) * amount);
}

// Light that waves gather on the ground below them.
float caustics(vec2 place) {
    float a = texture(waves, place * (1.0 / 16.0) + vec2(turns(260.0), turns(140.0))).z;
    float b = texture(waves, place.yx * (1.0 / 16.0) + vec2(-turns(190.0), turns(230.0))).z;
    float line = max(1.0 - abs(a - b) * 7.0, 0.0); // bright where both are alike: a net of thin lines
    return line * line * line;
}
