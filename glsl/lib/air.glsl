#include "glsl/lib/sky.glsl"
// The sky as seen, and the air in front of things.

vec3 skyColor(vec3 direction) {
    return texture(skyTable, skyPlace(direction)).rgb;
}

// The colour of the air towards a direction, as fog shows it.
vec3 airColor(vec3 direction) {
    return skyColor(normalize(vec3(direction.x, max(direction.y, 0.0) * 0.6 + 0.02, direction.z)));
}

// What a block of water takes of the light that comes through it.
const vec3 WATER_LOSS = vec3(0.060, 0.022, 0.014);

// Far away in water one sees this: the biome gives its hue. The game makes that brighter the longer one is under
// water, by far too much for a haze; a little of it stays.
vec3 waterHaze() {
    float most = max(max(frame.fogColor.r, frame.fogColor.g), max(frame.fogColor.b, 0.01));
    vec3 hue = toLinear(frame.fogColor / most);
    return (vec3(0.118, 0.205, 0.265) + 0.20 * hue) * (0.90 + 0.20 * most) * (0.10 + 1.05 * dayAmount() * frame.eyeLight.y);
}

// Light hangs over the End in curtains.
float endCurtains(vec3 direction) {
    float angle = atan(direction.z, direction.x);
    float drift = frame.time * 0.01;
    float folds = sin(angle * 7.0 + drift) + sin(angle * 12.0 - drift * 1.7 + 1.0) + sin(angle * 23.0 + drift * 2.3 + 2.0) + 0.6 * sin(angle * 41.0 - drift * 3.1);
    folds = max(folds * 0.28 + 0.42, 0.0);
    float height = exp(-max(direction.y, 0.0) * 2.2) * smoothstep(-0.25, 0.10, direction.y);
    return 0.88 + 0.55 * folds * folds * height;
}

// How thick fog is, from the pack's settings.
const float FOG_AMOUNT = FOG == 0 ? 0.55 : FOG == 2 ? 1.7 : 1.0;

// position: relative to the camera. Behind a portal the air begins at the portal; what is before it is the other world's.
vec3 throughAir(vec3 color, vec3 position) {
    float distance = length(position);
    vec3 direction = position / max(distance, 1.0e-3);
    float begin = wayToEntry(direction);
    distance = max(distance - begin, 0.0);
    float loaded = max(frame.viewDistance - begin, 16.0); // from there to the edge of the world
    if (frame.eyeMedium == 1) {
        vec3 water = waterHaze();
        return mix(water, color * exp(-distance * WATER_LOSS), exp(-pow(distance * 0.024, 2.0)));
    }
    if (frame.eyeMedium == 2) {
        return mix(vec3(1.6, 0.35, 0.04), color, exp(-distance * 1.6));
    }
    if (frame.eyeMedium == 3) {
        return mix(vec3(0.75, 0.85, 1.0) * (0.05 + dayAmount()), color, exp(-distance * 1.6));
    }
    if (frame.dimension == 1) {
        float reach = min(68.0, loaded * 0.42);
        float above = float(frame.cameraBlock.y) + frame.cameraFraction.y + position.y - 31.0;
        float lava = exp(-max(above, 0.0) * (1.0 / 16.0)) * clamp(1.0 - 0.02 * max(-above, 0.0), 0.0, 1.0);
        // What shines by itself, lava above all, is seen through more of it.
        reach *= 1.0 + 0.8 * smoothstep(0.5, 1.6, brightness(color));
        color = mix(netherHaze(lava), color, exp(-pow(distance / reach, 1.6) * FOG_AMOUNT));
    } else if (frame.dimension == 2) {
        float reach = min(95.0, loaded * 0.5);
        color = mix(airColor(direction) * endCurtains(direction), color, exp(-pow(distance / reach, 2.5) * FOG_AMOUNT));
    } else if (frame.hasSky > 0.5) {
        float far = distance / loaded;
        // Haze, thicker in rain; and the end of the loaded world, hidden in the sky.
        // Golden and thick in the evening, clear once the sun is down, thicker again at night.
        float dusk = duskAmount();
        float sunk = sunkAmount();
        float night = 1.0 - smoothstep(-0.45, -0.15, frame.sunDirection.y);
        float haze = 1.0 - exp(-far * FOG_AMOUNT * (0.18 - 0.12 * dusk + 0.40 * night + 1.2 * frame.rain
                + far * (0.10 + 0.8 * dusk * (1.0 - 0.9 * sunk) + far * (0.75 * (1.0 - 0.6 * sunk * (1.0 - night)) + 1.8 * frame.rain))));
        float end = smoothstep(0.80, 0.99, length(position.xz) / frame.viewDistance);
        float outside = smoothstep(0.0, 0.5, frame.eyeLight.y);
        color = mix(color, airColor(direction), max(haze * outside, end * max(outside, 0.0)));
        color *= 1.0 - end * (1.0 - outside);
    } else {
        float share = clamp((distance - frame.fogStart) / max(frame.fogEnd - frame.fogStart, 0.1), 0.0, 1.0);
        color = mix(color, toLinear(frame.fogColor), share * share);
    }
    if (frame.blindness + frame.darkness > 0.0) {
        color *= exp(-distance * 0.6 * max(frame.blindness, frame.darkness * 0.35));
    }
    return color;
}
