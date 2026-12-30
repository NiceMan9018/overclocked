#include "glsl/lib/varyings.glsl"
#include "glsl/lib/shimmer.glsl"
#ifdef DRAW_END_PORTAL
#include "glsl/lib/end_portal.glsl"
#endif
#if defined(VERTEX_TERRAIN) && GLOWING_PARTS
// How much this spot of a block shines by itself, where only parts of it do: what is colourful in it, or what is bright.
float shiningPart(vec3 color) {
    float most = max(color.r, max(color.g, color.b));
    float hue = most - min(color.r, min(color.g, color.b));
    float part = blockMaterial == MATERIAL_ORE ? smoothstep(0.10, 0.34, hue) * smoothstep(0.25, 0.60, most)
            : blockMaterial == MATERIAL_VIVID ? 1.4 * smoothstep(0.18, 0.48, hue)
            : blockMaterial == MATERIAL_DEBRIS ? 1.4 * smoothstep(0.34, 0.54, most)
            : smoothstep(0.50, 0.85, most);
    return min(part * (GLOWING_PARTS == 1 ? 0.35 : GLOWING_PARTS == 3 ? 1.0 : 0.7), 1.0);
}
#endif

#ifndef VERTEX_TERRAIN
// The same for mobs and what flies: their eyes, or what burns.
float shiningMob(vec3 color) {
    float most = max(color.r, max(color.g, color.b));
    float least = min(color.r, min(color.g, color.b));
    return mob == MOB_CRYSTAL ? 1.0
            : mob == MOB_FLAME ? smoothstep(0.18, 0.60, most)
            : mob == MOB_EYE ? 0.9 * smoothstep(0.15, 0.60, most)
            : mob == MOB_WITHER ? smoothstep(0.58, 0.64, least)
            : mob == MOB_GUARDIAN ? smoothstep(0.68, 0.78, least)
            : mob == MOB_ELDER ? max(smoothstep(0.80, 0.86, least), smoothstep(0.04, 0.09, color.r - color.g) * step(0.6, color.r))
            : mob == MOB_MAGMA ? smoothstep(0.60, 0.85, most)
            : 0.0;
}
#endif

// What is there: colour, direction, the game's light and the kind of block. Lit later, once per pixel.
void main() {
    vec4 color = drawnTexture(uv) * tint;
    if (cutOut(color.a)) {
        discard;
    }
    vec3 unhurt = color.rgb;
    color.rgb = mix(color.rgb, overlay.rgb, overlay.a);
#ifdef VERTEX_TERRAIN
    albedo = vec4(color.rgb, occlusion);
    float shine = emission;
#if GLOWING_PARTS
    if (blockMaterial >= MATERIAL_ORE && blockMaterial <= MATERIAL_BRIGHT) {
        shine = shiningPart(color.rgb);
    }
#endif
    material = uvec2(blockMaterial, uint(shine * 255.0 + 0.5));
#else
    albedo = color;
#if defined(DRAW_GLINT)
    albedo = vec4(vec3(0.0), shimmerHue(color.rgb)); // nothing is added to the colour, the alpha is replaced
    material = uvec2(0u, shimmerStrength(color.rgb)); // the kind of what is there stays
#elif defined(DRAW_GLOW)
    float strength = color.a * min(max(color.r, max(color.g, color.b)) * 1.6, 1.0);
    if (mob == MOB_CHARGED) {
        color.rgb = mix(color.rgb, vec3(0.42, 0.85, 1.0), 0.7 * strength); // lightning, not dark blue paint
    }
    if (strength < 0.04) {
        discard;
    }
    albedo = vec4(color.rgb, 1.0) * strength; // over what is there
    material = uvec2(MATERIAL_GLOW, uint(255.0 * strength));
#else
    material = uvec2(blockMaterial, 0u);
    if (mob != 0u && blockMaterial == MATERIAL_ENTITY) {
        float shine = shiningMob(unhurt);
        if (shine > 0.02) {
            material = uvec2(MATERIAL_BRIGHT, uint(shine * 255.0 + 0.5));
            // Eyes shine paler than their texture. What burns, and the crystal, keeps its hue: the more so as light washes it out.
            if (mob == MOB_FLAME || mob == MOB_CRYSTAL) {
                vec3 hue = mob == MOB_CRYSTAL ? color.rgb * vec3(1.0, 0.74, 1.0) : color.rgb;
                float grey = dot(hue, vec3(1.0 / 3.0));
                albedo.rgb = clamp(mix(vec3(grey), hue, 1.0 + (mob == MOB_CRYSTAL ? 0.2 : 0.7) * shine) * 1.1, 0.0, 1.0);
            } else {
                albedo.rgb = mix(color.rgb, vec3(1.0), 0.4 * shine);
            }
        }
    }
#endif
#endif
#if defined(VERTEX_TERRAIN) || defined(HAS_NORMAL)
    vec3 n = normal;
#else
    vec3 n = normalize(cross(dFdx(position), dFdy(position)));
    n *= dot(n, position) > 0.0 ? -1.0 : 1.0;
#endif
#ifndef VERTEX_TERRAIN
    if (mob == MOB_WIND && color.a < 0.9) {
        n = vec3(0.0, 1.0, 0.0); // thin air has no dark side
    }
#endif
#ifdef DRAW_END_PORTAL
    albedo = vec4(endStars(position, n), 1.0);
    material = uvec2(MATERIAL_GLOW, 255u);
#endif
    vec2 lit = light;
#ifndef VERTEX_TERRAIN
    if (mob != 0u && lit.x > 0.985) {
        lit.x = 0.66; // the game draws it without any shade
    }
#endif
    surface = vec4(encodeNormal(n), lit);
}
