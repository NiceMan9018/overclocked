#include "glsl/lib/air.glsl"
#include "glsl/lib/shadow.glsl"
// Light on a surface.

#if TORCHES == 0
const vec3 TORCH_LIGHT = vec3(0.92, 0.83, 0.92) * 3.0;
#elif TORCHES == 2
const vec3 TORCH_LIGHT = vec3(1.12, 0.66, 0.42) * 3.2;
#else
const vec3 TORCH_LIGHT = vec3(1.00, 0.74, 0.72) * 3.2;
#endif

// Grass and leaves of the game are a cold green; under the sun they look warmer.
vec3 foliage(vec3 albedo, float amount) {
    albedo.g -= amount * max(albedo.g - max(albedo.r, albedo.b), 0.0);
    return albedo;
}

// Textures are painted with more contrast than things have in the light, and with stronger colours: snow, wool and faces
// would be glaring in the sun, bark and night-black things without any shape. This brings them closer together.
vec3 surfaceColor(vec3 albedo) {
    albedo = 0.64 * pow(albedo, vec3(0.77));
    return albedo * (1.0 - 0.36 * brightness(albedo)) + 0.008;
}

// Thin things that light shines through and that stand on their own.
bool isPlant(uint material) {
    return material >= MATERIAL_PLANT && material <= MATERIAL_STALK;
}

struct Surface {
    vec3 position;   // relative to the camera
    vec3 normal;
    vec3 albedo;     // linear
    float occlusion; // 1 open
    vec2 light;      // from blocks, from the sky
    uint material;
    float emission;
    float gathered;  // how much of the sun's light waves above send here, 1 without any
};

// Never quite black. The Nether glows from below, the End has a pale light of its own.
vec3 leastLight(int dimension, vec3 fog, vec3 normal) {
    if (dimension == 1) {
        vec3 haze = netherHaze(fog, 0.10);
        return mix(vec3(0.78, 0.74, 0.66), haze / brightness(haze), 0.22) * (0.18 - 0.07 * normal.y) * (0.6 + 0.8 * frame.brightness);
    }
    if (dimension == 2) {
        return vec3(0.150, 0.108, 0.320) * (0.62 + 0.38 * normal.y + 0.12 * normal.x) * (0.6 + 0.8 * frame.brightness);
    }
    return vec3(0.75, 0.85, 1.0) * (0.012 + 0.012 * frame.brightness);
}

// The light a thing in an opening between two worlds has on average, in one of them.
vec3 lightAt(int side) {
    vec4 sky = frame.sideSky[side];
    vec2 light = frame.sideLight[side].xy;
    float torch = light.x * light.x * (0.22 + 0.78 * light.x * light.x * light.x);
    float day = smoothstep(-0.14, 0.16, sky.x) * light.y * sky.w;
    return surfaceLight(sky, sky.x > 0.0) * 0.35 * smoothstep(0.6, 0.95, light.y) + skyLight(sky) * 0.8 * pow(light.y, 1.6)
            + TORCH_LIGHT * torch * 0.9 * (1.0 - 0.75 * day) + leastLight(int(frame.sideFog[side].w + 0.5), frame.sideFog[side].rgb, vec3(0.0));
}

// What it sends into the other one: from the Nether also the red of its air.
vec3 sentFrom(int side, vec3 light, float air) {
    return frame.sideFog[side].w == 1.0 ? light + air * netherHaze(frame.sideFog[side].rgb, 0.35) : light;
}

// 1 between two dimensions. Two places in one only light each other as far as their light differs: where it is the same, nobody
// may see that there is an opening.
float unlike(int i, vec3 here, vec3 there) {
    if (frame.sideFog[2 * i].w != frame.sideFog[2 * i + 1].w) {
        return 1.0;
    }
    vec3 ours = sentFrom(2 * i, here, 5.0);
    vec3 theirs = sentFrom(2 * i + 1, there, 5.0);
    return smoothstep(0.02, 0.25, brightness(abs(ours - theirs)) / max(max(brightness(ours), brightness(theirs)), 1.0e-4));
}

// Two worlds meet in an opening. On its surface both have the same light, halfway between theirs, so nothing changes at
// once for what passes it. Two blocks away each is itself again, but the light of the other shines on far into it.
vec3 throughOpenings(vec3 light, vec3 position, vec3 normal, float occluded) {
    for (int i = 0; i < frame.openings; i++) {
        vec3 from = position - frame.openingCenter[i].xyz;
        if (dot(from, from) > 256.0) {
            continue;
        }
        vec3 right = frame.openingRight[i].xyz;
        vec3 up = frame.openingUp[i].xyz;
        vec3 out_ = cross(right, up);
        float off = dot(from, out_);
        float away = abs(off);
        vec2 beside = abs(vec2(dot(from, right), dot(from, up))) - vec2(frame.openingCenter[i].w, frame.openingRight[i].w);
        // The frame, a block deep, holds it back at the sides.
        float seen = 1.0 - smoothstep(0.06, 0.08 + 2.2 * max(away - 0.5, 0.0), max(beside.x, beside.y));
        float shine = seen * (1.0 - smoothstep(6.0, 16.0, length(from))) / (1.0 + 0.08 * away * away);
        if (shine <= 0.0) {
            continue;
        }
        vec3 here = lightAt(2 * i);
        vec3 there = lightAt(2 * i + 1);
        vec3 middle = sqrt(sentFrom(2 * i, here, 1.5) * sentFrom(2 * i + 1, there, 1.5));
        float towards = clamp(0.5 - 0.5 * sign(off) * dot(normal, out_), 0.0, 1.0);
        float strength = frame.openingUp[i].w * unlike(i, here, there);
        float merged = strength * seen * (1.0 - smoothstep(0.0, 2.2, away));
        light += sentFrom(2 * i + 1, there, 5.0) * 0.9 * strength * shine * mix(1.0, towards, smoothstep(0.0, 0.8, away)) * mix(occluded, 1.0, 0.3);
        // What stands in the shade of one world may not in the other: little of that is left on the surface.
        float shaded = pow(clamp(brightness(light) / brightness(middle), 0.1, 4.0), 0.2);
        light = mix(light, middle * shaded, merged);
    }
    return light;
}

// Portals shine in their own colour, on both of their sides alike. Their blocks give light too, and where none of that arrives
// a wall is in between.
vec3 portalGlow(vec3 position, vec3 normal, float blockLight) {
    vec3 sum = vec3(0.0);
#if PORTAL_GLOW
    for (int i = 0; i < frame.openings; i++) {
        vec3 color = frame.openingGlow[i].rgb;
        vec3 from = position - frame.openingCenter[i].xyz;
        if (dot(color, color) == 0.0 || dot(from, from) > 400.0) {
            continue;
        }
        vec3 right = frame.openingRight[i].xyz;
        vec3 up = frame.openingUp[i].xyz;
        vec2 size = vec2(frame.openingCenter[i].w, frame.openingRight[i].w);
        vec2 at = clamp(vec2(dot(from, right), dot(from, up)), -size, size);
        vec3 way = from - right * at.x - up * at.y; // from the nearest place in the opening
        float far = length(way);
        float towards = mix(0.6, clamp(0.5 - 0.5 * dot(normal, way) / max(far, 1.0e-3), 0.0, 1.0), smoothstep(0.0, 0.5, far));
        sum += toLinear(color) * (0.2 + 0.8 * towards) * (1.0 - smoothstep(4.0, 11.0, far)) / (1.0 + 0.35 * far * far);
    }
    sum *= float(PORTAL_GLOW) * 1.6 * smoothstep(0.05, 0.45, blockLight);
#endif
    return sum;
}

vec3 shade(Surface s) {
    vec3 toLight = frame.lightDirection;
    bool plant = isPlant(s.material);
    bool soft = s.material == MATERIAL_LEAVES || plant;
    float facing = dot(s.normal, toLight);
    // The ground is lit well by a low sun too, walls only where they really face it.
    float slanted = max(facing, 0.0);
    float upward = max(s.normal.y, 0.0);
    upward *= upward;
    float direct = sqrt(slanted) * mix(0.92 * slanted * slanted, 0.68, upward);
    if (soft) {
        // Light shines through leaves: they are bright from behind too.
        direct = plant ? 0.86 - 0.43 * dot(normalize(s.position), toLight) : max(direct, 0.39 + 0.21 * facing);
    }
    float open = smoothstep(0.85, 0.97, s.light.y);
    float shadow = 0.0;
    if (max(direct, facing) > 0.0 && s.light.y > 0.02 && frame.hasSky > 0.5) {
        shadow = plant ? shadowAt(s.position, toLight * 4.0, 1.0, open) : shadowAt(s.position, s.normal, max(facing, 0.0), open);
    }
    vec3 light = surfaceLight() * direct * shadow * mix(1.0, s.occlusion, plant ? 0.7 : 0.35);
    if (frame.eyeMedium == 1) {
        light *= s.gathered * vec3(0.38, 0.54, 0.98) * exp(-(1.0 - s.light.y) * vec3(4.5, 2.4, 1.3)); // weaker with each block of water
    }

    // The sky lights walls half as well as the ground, and what is turned away from the sun least.
    float skyShare = pow(s.light.y, 1.6);
    vec3 around = skyLight() * (plant ? 1.1 : mix((0.60 + 0.20 * min(facing, 0.0)) * (1.0 - 0.1 * max(-s.normal.y, 0.0)), 1.0, upward));
    // Sunny ground sends some light back: to walls in the sun, and to those it just passes by, whose own shadow is short.
    float bounced = s.light.y * s.light.y * s.light.y;
    bounced *= bounced;
    around += surfaceLight() * 0.205 * (1.0 - s.normal.y) * mix(pow(1.0 - abs(facing), 5.5), 1.0, shadow) * bounced * bounced
            * smoothstep(0.0, 0.25, toLight.y);
    if (frame.eyeMedium == 1) {
        around *= vec3(0.40, 0.49, 0.72);
    }
    float occluded = s.occlusion * mix(s.occlusion, 1.0, 0.3);
    if (s.material == MATERIAL_LEAVES) {
        occluded *= occluded * (1.0 - 0.5 * max(-s.normal.y, 0.0)); // a treetop is dark inside and from below
    } else if (s.material == MATERIAL_GRASS) {
        around *= 0.75; // blades stand in each other's shade
    }
    light += around * skyShare * occluded;

    // Torches: strong close by, with a long faint tail.
    float block = max(s.light.x, frame.heldLight * clamp(1.0 - length(s.position) / 14.0, 0.0, 1.0));
    float torch = block * block * (0.22 + 0.78 * block * block * block);
    // Eyes used to daylight see little of them.
    light += TORCH_LIGHT * torch * (0.85 + 0.15 * abs(s.normal.y)) * mix(s.occlusion, 1.0, 0.35) * (1.0 - 0.75 * dayAmount() * s.light.y * frame.hasSky);

    light += (leastLight(frame.dimension, frame.fogColor, s.normal) + 0.45 * frame.nightVision) * occluded;
    light = throughOpenings(light, s.position, s.normal, occluded);
    light += portalGlow(s.position, s.normal, s.light.x) * mix(s.occlusion, 1.0, 0.35);

    if (soft || s.material == MATERIAL_GRASS) {
        s.albedo = foliage(s.albedo, s.material == MATERIAL_LEAVES ? 0.30 : s.material == MATERIAL_GRASS ? 0.15 : 0.08);
    }
    vec3 lit = surfaceColor(s.albedo) * light;
    if (s.material == MATERIAL_GRASS && shadow > 0.0) {
        // Towards a low sun the blades shine, pale like the sun itself, most at a flat view.
        vec3 view = normalize(s.position);
        float steep = max(-dot(view, s.normal), 0.04);
        lit += directLight() * shadow * pow(1.0 - steep, 5.0) * (0.33 + 0.038 / steep) * pow(max(dot(reflect(view, s.normal), toLight), 0.0), 10.0);
    }
    if (s.emission > 0.0) {
        // What shines by itself is brightest where its texture is.
        float glow = brightness(s.albedo);
        float share = s.material >= MATERIAL_GLOW && s.material <= MATERIAL_BRIGHT || s.material == MATERIAL_ENTITY ? 1.0 : smoothstep(0.25, 0.75, glow);
        lit += s.albedo * s.emission * share * (0.8 + 2.2 * glow * s.emission) * (frame.dimension == 1 ? 1.7 : 1.0);
    }
    return lit;
}
