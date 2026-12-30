#include "glsl/lib/varyings.glsl"
#include "glsl/lib/light.glsl"
#include "glsl/lib/water.glsl"
// What one can see through: lit here and laid over the finished picture.

vec4 finished(vec3 color, float alpha) {
    color = throughAir(color, position);
    float share = behindClouds(position);
    if (share > 0.0) {
        vec4 cloud = texelFetch(clouds, ivec2(gl_FragCoord.xy) / 2, 0);
        color = mix(color, color * cloud.a + cloud.rgb, share);
    }
    return vec4(color, alpha);
}

void main() {
    vec4 color = drawnTexture(uv) * tint;
    if (cutOut(color.a)) {
        discard;
    }
    color.rgb = mix(color.rgb, overlay.rgb, overlay.a);
    vec3 albedo = toLinear(color.rgb);
#if defined(DRAW_GLINT)
    scene = vec4(sqrt(albedo * 0.65), color.a); // the game adds its square
#elif defined(DRAW_GLOW) || defined(DRAW_LINES) || defined(DRAW_END_PORTAL)
    scene = finished(albedo * 2.0, color.a);
#else
#ifdef DRAW_TRANSLUCENT_TERRAIN
    if (blockMaterial == MATERIAL_WATER) {
        vec3 ripples = vec3(0.0, 0.0, 0.15);
#if MODE_SIMILARITIES
        // The game's own water, texel by texel: its brightness is taken for its height. The next texel is the one
        // towards the middle of the block: beyond the edge lies another texture.
        vec2 inward = 1.0 - 2.0 * step(0.5, fract(worldPlace(position).xz));
        vec2 texel = inward / vec2(textureSize(aetherion_texture, 0));
        float here = drawnTexture(uv).g;
        vec2 next = vec2(drawnTexture(uv + vec2(texel.x, 0.0)).g, drawnTexture(uv + vec2(0.0, texel.y)).g);
        ripples = vec3(clamp((here - next) * inward * 0.3, -0.03, 0.03), clamp((here - 0.64) * 3.2, 0.0, 1.0));
#endif
        scene = finished(waterColor(position, normal, tint.rgb, light, ripples), 1.0);
        return;
    }
#endif
    Surface s;
    s.position = position;
    s.normal = normal;
    s.albedo = albedo;
    s.occlusion = occlusion;
    s.light = light;
    s.material = blockMaterial;
    s.emission = emission;
    s.gathered = 1.0;
#if !defined(VERTEX_TERRAIN) && !defined(DRAW_PARTICLE)
    if (blockMaterial == MATERIAL_ENTITY && light.x > 0.985) {
        s.light.x = 0.45; // wind and the like: seen through, it does not shine
    }
#endif
#if defined(DRAW_PARTICLE) || defined(DRAW_WEATHER) || defined(DRAW_CLOUDS)
    s.material = MATERIAL_PLANT; // lit from all sides
#endif
#ifdef DRAW_WEATHER
    s.albedo = mix(vec3(0.42, 0.50, 0.58), vec3(0.95), step(0.75, brightness(albedo))); // rain takes on the sky's colour, snow is white
    color.a *= 0.34;
#endif
    vec3 lit = shade(s);
#ifdef DRAW_TRANSLUCENT_TERRAIN
    if (blockMaterial != MATERIAL_GLOW) {
        // Glass and ice: light goes on through them, and their surface mirrors.
        vec3 direction = normalize(position);
        vec3 up = gl_FrontFacing ? normal : -normal;
        float mirror = 0.03 + 0.60 * pow(1.0 - clamp(-dot(direction, up), 0.0, 1.0), 5.0);
        float alpha = 1.0 - (1.0 - color.a) * (1.0 - mirror);
        vec3 seen = mirrored(position, reflect(direction, up), light.y, shadowAt(position, up, 1.0, light.y), 900.0, 0.004);
        // Mixed in linear light a coloured glass would tint what is behind it far more than the eye expects.
        lit = mix(lit, vec3(brightness(lit)), 0.5) * (0.5 + 0.45 * max(up.y, 0.0));
        lit = mix(lit * color.a, seen, mirror) / alpha;
        color.a = alpha;
    }
#endif
    scene = finished(lit, color.a);
#endif
}
