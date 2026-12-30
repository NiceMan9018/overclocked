#include "glsl/lib/clouds.glsl"
#include "glsl/lib/mirror.glsl"
#include "glsl/lib/waves.glsl"
// Water, and what mirrors.

// What is seen in a mirror: the landscape where the picture has it, else sky, clouds and the sun.
// sky: how much of the sky's light gets here.
vec3 mirrored(vec3 position, vec3 direction, float sky, float shadow, float gloss, float rough) {
    // Of rough water one sees the sides of waves that face the eye: they show the sky higher up.
    vec3 up = normalize(vec3(direction.x, abs(direction.y) + rough, direction.z));
    vec3 color = skyColor(up);
    if (cloudsExist() && frame.cloudHeight > position.y) {
        // One look at the middle of the layer is enough between waves.
        float t = (frame.cloudHeight + 0.2 * CLOUD_DEPTH - position.y) / up.y;
        float cover = cloudCover(cloudPlace(worldPlace(position + up * t).xz));
        vec3 lit = directLight() * 0.34 + airColor(up) * 0.85;
        color = mix(color, lit, cover * exp(-t * (1.0 / 1400.0)) * 0.9);
    }
    float open = sky * sky;
    color *= open;
#if REFLECTIONS
    vec4 seen = seenInMirror(position, direction, grain(gl_FragCoord.xy));
#else
    vec4 seen = vec4(0.0);
#endif
    color = mix(color, seen.rgb, seen.a);
    float sparkle = max(dot(direction, frame.lightDirection), 0.0);
    color += directLight() * shadow * (1.0 - seen.a) * (9.0 * pow(sparkle, gloss) + 0.5 * pow(sparkle, gloss * 0.08));
    return color;
}

// Water seen from above or below; tint: the colour of the biome's water. All of it, with what lies behind.
// ripples: the slope that the game's texture gives it, and how bright that is (Similarities).
vec3 waterColor(vec3 position, vec3 flat_, vec3 tint, vec2 light, vec3 ripples) {
    float distance = length(position);
    vec3 direction = position / distance;
    bool level = abs(flat_.y) > 0.5;
    if (level) {
        flat_ = vec3(0.0, 1.0, 0.0);
    }
#if MODE_SIMILARITIES
    const float ROUGH = 0.09;
#else
    const float ROUGH = 0.25;
#endif
    // The waves alone bend what is seen through the water: with the texture's ripples, which jump from texel to
    // texel, the ground would fall apart into tiles. Those are for what it mirrors.
    vec3 wavy = level ? waveNormal(position, flat_, ROUGH * WAVES * 0.5 / (1.0 + 0.026 * distance)) : flat_;
    vec3 up = level ? normalize(wavy + vec3(ripples.x, 0.0, ripples.y) / (1.0 + 0.02 * distance)) : flat_;
    if (dot(flat_, direction) > 0.0) {
        flat_ = -flat_; // towards the eye
        wavy = -wavy;
        up = -up;
    }
    float facing = clamp(-dot(direction, up), 0.03, 1.0);
    float shadow = shadowAt(position, flat_, max(dot(flat_, frame.lightDirection), 0.0), light.y);

    // What lies behind the surface, shifted by the waves; not what stands in front of it.
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    vec2 at = gl_FragCoord.xy * frame.pixelSize;
    float surface_ = linearDepth(gl_FragCoord.z);
    float z = texelFetch(solidDepth, pixel, 0).r;
    vec2 bend = (mat3(frame.view) * (wavy - flat_)).xy * vec2(frame.pixelSize.x * frame.resolution.y, 1.0);
    vec2 to = at + bend * 0.45 * clamp(linearDepth(z) - surface_, 0.0, 2.5) / (2.0 + surface_);
    float shifted = textureLod(solidDepth, to, 0.0).r;
    if (any(greaterThan(abs(to - 0.5), vec2(0.5))) || linearDepth(shifted) < surface_) {
        to = at;
        shifted = z;
    }
    vec3 ground = textureLod(behind, to, 0.0).rgb;

    if (frame.eyeMedium == 1) {
        // From below: the world above in a round window, around it the water's own mirror image.
        float cosine = clamp(-dot(direction, wavy), 0.0, 1.0);
        float outside = 1.0 - (1.0 - cosine * cosine) * 1.77;
        float mirror = outside <= 0.0 ? 1.0 : 0.02 + 0.98 * pow(1.0 - sqrt(outside), 5.0);
#if REFLECTIONS
        vec4 seen = seenInMirror(position, reflect(direction, wavy), grain(gl_FragCoord.xy));
#else
        vec4 seen = vec4(0.0);
#endif
        // What it mirrors is as hazy as what one sees directly, and the way to it takes nothing from that.
        float way = max(distance - wayToEntry(direction), 0.0);
        vec3 kept = exp(min(way, 60.0) * WATER_LOSS);
        // By way of the mirror it is further than it looks: far off only haze is left, or the end of the ground would be a
        // straight edge across the picture.
        float share = seen.a * 0.35 * exp(-way * 0.06);
        return mix(ground * vec3(0.80, 0.95, 1.0), mix(waterHaze(), seen.rgb, share) * kept, mirror);
    }

    vec3 there = worldPosition(to, shifted);
    float way = shifted == 1.0 ? 200.0 : length(there - position);
    // Red is lost first; what is left of deep water is its own blue. Swamps and warm seas shift that.
    vec3 kind = pow(max(toLinear(tint) / vec3(0.046, 0.186, 0.776), 0.001), vec3(0.6));
    vec3 loses = vec3(0.25, 0.135, 0.075) / max(kind, vec3(0.35));
    if (light.y > 0.3) {
        float bright = caustics(worldPlace(there).xz - frame.lightDirection.xz * way * 0.4);
        ground *= 1.0 + (0.22 * bright - 0.02) * exp(-way * 0.22) * smoothstep(0.0, 0.7, way) * frame.sunIsLight * (1.0 - frame.rain);
    }
    vec3 above = skyColor(vec3(0.0, 1.0, 0.0)) * 0.8 + airColor(-direction) * 0.4;
    vec3 inside = (directLight() * (0.25 + 0.75 * shadow) * max(frame.lightDirection.y, 0.1) * 0.5 + above) * light.y * light.y;
    inside = (inside + TORCH_LIGHT * light.x * light.x * light.x * 0.25 + 0.004) * vec3(0.029, 0.047, 0.076) * kind;
    // Shallow water is clear like glass, its blue comes with the depth.
    vec3 clear = mix(vec3(0.77, 0.90, 0.97), vec3(0.52, 0.76, 0.95) * exp(-0.65 * loses), 1.0 - exp(-way * 0.45));
    vec3 body = ground * clear * exp(-(way + 0.25) * loses) + inside * (1.0 - exp(-(way + 0.5) * vec3(0.24, 0.26, 0.28)));

    body *= 1.0 + 0.2 * (ripples.z - 0.15);
    body += (directLight() * shadow * max(frame.lightDirection.y, 0.0) * 0.4 + above) * light.y * light.y * 0.02 * smoothstep(0.2, 1.0, ripples.z);

    // Between waves a flat look meets less of the mirror (Bruneton, Neyret and Holzschuch 2010).
    float mirror = 0.02 + 0.98 * pow(1.0 - facing, 5.0) * (1.0 / 1.1);
    vec3 bounced = reflect(direction, up);
    if (level) {
        bounced.y = abs(bounced.y);
    }
    return mix(body, mirrored(position, bounced, light.y, shadow, 420.0, 0.11), mirror);
}
