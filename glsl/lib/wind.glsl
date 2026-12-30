#include "glsl/lib/place.glsl"
// Leaves and grass move in the wind, water plants with the water. Where two of them meet they move alike.
vec3 inTheWind(vec3 position, uint kind, float height, float sky) {
    float share = kind == MATERIAL_PLANT ? height : kind == MATERIAL_PLANT_TOP ? 1.0
            : kind == MATERIAL_LEAVES ? 0.45 : kind == MATERIAL_WATER_PLANT ? 0.8 * height : 0.0;
    share *= 0.5 * float(WIND);
    if (share == 0.0) {
        return position;
    }
    vec3 place = worldPlace(position);
    if (kind == MATERIAL_WATER_PLANT) {
        vec2 drift = vec2(swing(790.0, place.x * 0.7 + place.y * 0.5 + place.z * 0.3), swing(670.0, place.z * 0.8 + place.y * 0.6 - place.x * 0.2));
        return position + vec3(drift.x, 0.0, drift.y) * 0.09 * share;
    }
    // Gusts run over the land; in houses and caves the air stands still.
    float gust = 0.5 + 0.5 * swing(420.0, dot(place.xz, vec2(-0.070, -0.045)));
    float strength = (0.030 + 0.055 * gust + 0.045 * frame.rain) * share * smoothstep(0.55, 0.95, sky);
    vec2 sway = vec2(swing(1190.0, place.x * 0.90 + place.z * 0.55 + place.y * 0.4), swing(960.0, place.z * 1.05 - place.x * 0.40 + place.y * 0.5));
    vec2 flutter = vec2(swing(3310.0, place.x * 2.3 + place.y * 1.7), swing(2870.0, place.z * 2.6 + place.y * 1.4)) * 0.35;
    vec2 moved = (sway + flutter + vec2(0.7, 0.4) * gust) * strength;
    return position + vec3(moved.x, kind == MATERIAL_LEAVES ? 0.4 * moved.y : -0.8 * dot(moved, moved), moved.y);
}
