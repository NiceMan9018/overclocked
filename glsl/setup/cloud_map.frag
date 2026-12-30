#include "glsl/lib/noise.glsl"
#if MODE_SIMILARITIES
// Clouds on a grid of 128 cells: the way to the nearest edge of one, 0.5 on it, more outside; 64 blocks are 1.
bool cloudAt(ivec2 cell) {
    vec3 p = vec3((vec2(cell) + 0.5) / 128.0, 0.0);
    float amount = 0.55 * hills(p * 32.0 + vec3(0.0, 0.0, 0.37), 32, 31u) + 0.45 * hills(p * 11.0 + vec3(0.0, 0.0, 0.6), 11, 32u);
    amount += 0.13 * (random(ivec3(cell, 0), 128, 33u).x - 0.5);
    return amount > 0.585 - 0.045 * float(CLOUD_AMOUNT - 1);
}

void main() {
    vec2 place = uv * 128.0;
    ivec2 cell = ivec2(floor(place));
    bool inside = cloudAt(cell);
    float nearest = 2.0;
    for (int y = -2; y <= 2; y++) {
        for (int x = -2; x <= 2; x++) {
            ivec2 other = cell + ivec2(x, y);
            if (cloudAt((other + 128) % 128) != inside) {
                vec2 way = max(max(vec2(other) - place, place - vec2(other) - 1.0), 0.0);
                nearest = min(nearest, length(way));
            }
        }
    }
    cloudMap = vec4(0.5 + (inside ? -0.25 : 0.25) * nearest, 0.0, 0.0, 1.0);
}
#else
// Where clouds are: x: puffs, y: wide areas with more and with fewer of them.
void main() {
    vec3 p = vec3(uv, 0.0);
    float soft = 0.0;
    float share = 0.55;
    for (int i = 0; i < 4; i++) {
        int period = 5 << i;
        soft += share * hills(p * float(period) + vec3(0.0, 0.0, 0.37), period, uint(i));
        share *= 0.5;
    }
    soft /= 1.03;
    float round_ = 0.62 * lumps(p * 9.0 + vec3(0.0, 0.0, 0.5), 9, 11u) + 0.26 * lumps(p * 21.0 + vec3(0.0, 0.0, 0.5), 21, 12u)
            + 0.12 * lumps(p * 45.0 + vec3(0.0, 0.0, 0.5), 45, 13u);
    float wide = 0.7 * hills(p * 4.0 + vec3(0.0, 0.0, 0.6), 4, 21u) + 0.3 * hills(p * 9.0 + vec3(0.0, 0.0, 0.6), 9, 22u);
    cloudMap = vec4(clamp((soft - 0.5) * 1.5 + 0.5, 0.0, 1.0) * 0.55 + round_ * 0.62, clamp((wide - 0.5) * 1.8 + 0.5, 0.0, 1.0), 0.0, 1.0);
}
#endif
