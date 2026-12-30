#include "glsl/lib/light.glsl"
#include "glsl/lib/celestials.glsl"
#include "glsl/lib/layer.glsl"
#include "glsl/lib/waves.glsl"
#include "glsl/lib/shimmer.glsl"

// The picture is kept in few bits: noise of half a step hides that in skies.
vec4 kept(vec3 color) {
    float noise = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.00583715, 0.06711056))));
    return vec4(color * (1.0 + (noise - 0.5) * vec3(1.0, 1.0, 2.0) / 64.0), 1.0);
}

// How open a place is, from the picture of half the size: of the four around, those at its own distance count most.
float openAt(float distance) {
#if !CORNER_SHADOWS
    return 1.0;
#endif
    vec2 size = vec2(textureSize(corners, 0));
    vec2 f = fract(uv * size - 0.5);
    vec4 near = vec4((1.0 - f.x) * f.y, f.x * f.y, f.x * (1.0 - f.y), (1.0 - f.x) * (1.0 - f.y)); // the order of gather
    vec4 there = gather(corners, uv, 1) * frame.viewDistance;
    vec4 weight = (near + 0.02) / (0.04 + abs(there - distance) / distance);
    return dot(gather(corners, uv, 0), weight) / dot(weight, vec4(1.0));
}

void main() {
    float z = texture(depth, uv).r;
#if CLOUDS
    vec4 cloud = texture(clouds, uv);
#else
    vec4 cloud = vec4(0.0, 0.0, 0.0, 1.0);
#endif
    if (z == 1.0) {
        vec3 direction = normalize(worldDirection(uv));
        if (frame.dimension == 1) {
            // Where the loaded world ends its haze goes on.
            scene = kept(throughAir(vec3(0.0), direction * frame.viewDistance));
            return;
        }
        vec3 sky = skyColor(direction) + celestials(direction);
        if (frame.dimension == 2) {
            sky *= endCurtains(direction);
        } else {
            // Below the horizon the haze goes on, a little darker.
            sky *= 1.0 - 0.35 * smoothstep(0.0, -0.4, direction.y);
        }
        sky = sky * cloud.a + cloud.rgb;
        scene = kept(frame.eyeMedium == 0 ? sky : throughAir(sky, direction * frame.viewDistance));
        return;
    }
    vec4 color = texture(albedo, uv);
    vec4 facts = texture(surface, uv);
    uvec2 kind = texelFetch(material, ivec2(gl_FragCoord.xy), 0).rg;
    if (kind.x == MATERIAL_HAND) {
        z = handDepth(z);
    }
    Surface s;
    s.position = worldPosition(uv, z);
    s.normal = decodeNormal(facts.xy);
    s.albedo = toLinear(color.rgb);
    s.occlusion = (kind.x >= MATERIAL_ENTITY ? 1.0 : color.a) * (kind.x == MATERIAL_HAND ? 1.0 : openAt(linearDepth(z)));
    s.light = facts.zw;
    s.material = kind.x;
    bool shimmers = kind.x >= MATERIAL_ENTITY && kind.y > 0u;
    s.emission = shimmers ? 0.0 : float(kind.y) / 255.0;
    if (kind.x == MATERIAL_ENTITY && !shimmers && s.light.x > 0.985) {
        // Mobs the game draws without any shade, like glow squids: only what is bright in them shines, the rest is lit.
        s.light.x = 0.66;
        s.emission = 0.7 * smoothstep(0.50, 0.90, max(color.r, max(color.g, color.b)));
    }
    s.gathered = 1.0;
    if (frame.eyeMedium == 1 && s.light.y < 0.95) {
        s.gathered = 0.55 + 2.2 * caustics(worldPlace(s.position).xz - frame.lightDirection.xz * 3.0);
    }
    vec3 lit = shade(s);
    if (shimmers) {
        lit += toLinear(shimmerColor(kind.y, color.a)) * 0.65;
    }
    lit = throughAir(lit, s.position);
    // The clouds are half the size and reach over outlines: only for what is behind them.
    scene = kept(mix(lit, lit * cloud.a + cloud.rgb, kind.x == MATERIAL_HAND ? 0.0 : behindClouds(s.position)));
}
