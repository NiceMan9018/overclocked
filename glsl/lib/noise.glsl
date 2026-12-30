// Noise for the tables that are made once. All of it goes on without a seam: it repeats after `period` cells.

// Three random numbers 0..1 for a cell. The hash is pcg3d (Jarzynski and Olano 2020, "Hash Functions for GPU Rendering").
vec3 random(ivec3 cell, int period, uint seed) {
    uvec3 v = uvec3((cell + period) % period) + seed * 101u;
    v = v * 1664525u + 1013904223u;
    v.x += v.y * v.z;
    v.y += v.z * v.x;
    v.z += v.x * v.y;
    v ^= v >> 16u;
    v.x += v.y * v.z;
    v.y += v.z * v.x;
    v.z += v.x * v.y;
    return vec3(v) * (1.0 / 4294967295.0);
}

// Soft hills, about 0..1, half of them above 0.5.
float hills(vec3 p, int period, uint seed) {
    ivec3 c = ivec3(floor(p));
    vec3 f = p - vec3(c);
    vec3 s = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    float sum = 0.0;
    for (int i = 0; i < 8; i++) {
        ivec3 o = ivec3(i & 1, i >> 1 & 1, i >> 2);
        vec3 slope = random(c + o, period, seed) * 2.0 - 1.0;
        vec3 w = mix(1.0 - s, s, vec3(o));
        sum += dot(slope, f - vec3(o)) * w.x * w.y * w.z;
    }
    return clamp(sum * 0.85 + 0.5, 0.0, 1.0);
}

// Round lumps: 1 in the middle of each, 0 where they meet.
float lumps(vec3 p, int period, uint seed) {
    ivec3 c = ivec3(floor(p));
    vec3 f = p - vec3(c);
    float nearest = 1.0;
    for (int z = -1; z <= 1; z++) {
        for (int y = -1; y <= 1; y++) {
            for (int x = -1; x <= 1; x++) {
                vec3 to = vec3(x, y, z) + random(c + ivec3(x, y, z), period, seed) - f;
                nearest = min(nearest, dot(to, to));
            }
        }
    }
    return 1.0 - sqrt(nearest);
}
