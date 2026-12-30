// Clouds: flat slabs with rounded edges. The table has the way to the nearest edge, so a ray takes long steps
// through free air (Hart 1996, "Sphere Tracing").

const float CLOUD_REACH = 3200.0; // none farther than this
const float ROUNDING = 1.7;

vec2 cloudPlace(vec2 place) {
    return place + vec2(2048.0, 512.0) * turns(1.0);
}

// The way to the nearest edge along the ground, in blocks, at most 32; below 0 inside.
float cloudEdge(vec2 place) {
    return (textureLod(cloudMap, place * (1.0 / 2048.0), 0.0).r - 0.5) * 64.0 - 3.0 * frame.rain;
}

float cloudCover(vec2 place) {
    return smoothstep(0.8, -0.8, cloudEdge(place));
}

float cloudShape(vec3 p) {
    vec2 q = vec2(cloudEdge(p.xz), abs(p.y - 0.5 * CLOUD_DEPTH) - 0.5 * CLOUD_DEPTH) + ROUNDING;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - ROUNDING;
}

// What the clouds along a ray add to the picture (rgb), and how much of what is behind them is left (a).
vec4 cloudsTowards(vec3 direction, float reach, float noise, int steps) {
    if (!cloudsExist()) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float slope = abs(direction.y) < 1.0e-3 ? (direction.y < 0.0 ? -1.0e-3 : 1.0e-3) : direction.y;
    float a = frame.cloudHeight / slope;
    float b = (frame.cloudHeight + CLOUD_DEPTH) / slope;
    float t = max(min(a, b), 0.0);
    float to = min(max(a, b), min(reach, CLOUD_REACH));
    vec3 start = worldPlace(vec3(0.0));
    start.xz = cloudPlace(start.xz);
    start.y = -frame.cloudHeight;
    vec3 p;
    bool met = false;
    for (int i = 0; i < 36 && t < to; i++) {
        p = start + direction * t;
        float free = cloudShape(p);
        if (free < 0.02 + 0.0006 * t) {
            met = true;
            break;
        }
        t += max(free * 0.96, 0.05);
    }
    if (!met) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float up = clamp(p.y * (1.0 / CLOUD_DEPTH), 0.0, 1.0);
    const vec2 O = vec2(1.5, 0.0);
    vec2 side = vec2(cloudEdge(p.xz + O.xy) - cloudEdge(p.xz - O.xy), cloudEdge(p.xz + O.yx) - cloudEdge(p.xz - O.yx));
    side *= smoothstep(-2.5, -0.5, cloudEdge(p.xz)) / max(length(side), 0.5);
    vec3 above = skyColor(vec3(0.0, 1.0, 0.0));
    vec3 around = airColor(direction);
    vec3 top = above * 0.45 + around * 0.62;
    vec3 bottom = above * 0.24 + around * 0.44;
    // The light comes from above and gets lost on its way down; sides towards the sun have more of it.
    float lit = smoothstep(0.0, 1.0, up) * (0.80 + 0.20 * dot(side, frame.lightDirection.xz));
    // Thin edges let the sun behind them through.
    float through = pow(max(dot(direction, frame.lightDirection), 0.0), 8.0) * length(side);
    vec3 color = mix(bottom, top, up) + directLight() * (1.0 - 0.45 * duskAmount()) * (0.34 * lit + 0.35 * through);
    color *= 1.0 + 0.35 * frame.rain * up;
    float clear = 0.95 * exp(-t * (1.0 / 1900.0) * (1.0 + 0.8 * duskAmount())) * (1.0 - smoothstep(0.72, 1.0, t / CLOUD_REACH));
    return vec4(color * clear, 1.0 - clear);
}
