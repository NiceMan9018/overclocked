#include "glsl/lib/place.glsl"
// What an End portal or gateway shows until one can see through: stars at many depths behind its surface, drifting.
// In sRGB, like a texture.
vec3 endStars(vec3 position, vec3 normal) {
    vec3 direction = normalize(position);
    vec3 side = abs(normal);
    float slant = max(abs(dot(direction, normal)), 0.12);
    vec3 color = vec3(0.020, 0.055, 0.085);
    for (int i = 0; i < 7; i++) {
        float layer = float(i);
        vec3 there = worldPlace(position) + direction * (0.25 + 0.55 * layer) / slant;
        vec2 at = side.y > 0.5 ? there.xz : side.x > 0.5 ? there.zy : there.xy;
        float turn = 0.9 * layer;
        at = mat2(cos(turn), sin(turn), -sin(turn), cos(turn)) * at + vec2(0.0, turns(9.0) * 512.0 / (1.0 + layer));
        vec2 cell = floor(at * (13.0 - layer));
        float pick = fract(sin(dot(mod(cell, 4096.0), vec2(12.9898, 78.233)) + layer * 3.7) * 43758.5453);
        float star = smoothstep(0.955, 1.0, pick) * (1.0 - 0.09 * layer);
        vec3 hue = mix(vec3(0.25, 0.95, 0.75), vec3(0.45, 0.60, 1.00), fract(pick * 517.0));
        color += hue * star * (0.75 + 0.25 * swing(1800.0, pick * 900.0));
    }
    return min(color, vec3(1.0));
}
