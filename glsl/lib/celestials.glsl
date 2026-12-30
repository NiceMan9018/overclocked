// Sun, moon and stars.
float hash(vec3 p) {
    p = fract(p * 0.1031);
    p += dot(p, p.zyx + 31.32);
    return fract((p.x + p.y) * p.z);
}

vec3 celestials(vec3 direction) {
    if (frame.dimension == 2) {
        vec3 place = direction * 120.0;
        float star = hash(floor(place));
        return vec3(0.80, 0.62, 1.0) * smoothstep(0.9962, 1.0, star) * (1.0 - smoothstep(0.15, 0.45, length(fract(place) - 0.5))) * 1.6;
    }
    if (frame.hasSky < 0.5) {
        return vec3(0.0);
    }
    // The sky's own axes: what it turns around, towards the sun, and across.
    vec3 across = cross(frame.skyAxis, frame.sunDirection);
    vec3 turned = vec3(dot(direction, frame.skyAxis), dot(direction, across), dot(direction, frame.sunDirection));
    float height = frame.sunDirection.y;
    vec3 sum = vec3(0.0);

#if MODE_SIMILARITIES && SUN_PATH != 0
    // Square, and level with the horizon: on a leaning path neither ever stands right overhead.
    vec3 right = normalize(vec3(-frame.sunDirection.z, 0.0, frame.sunDirection.x));
    vec2 place_ = vec2(dot(direction, cross(frame.sunDirection, right)), dot(direction, right));
#else
    vec2 place_ = turned.xy;
#endif
    vec2 p = place_ / 0.066;
#if MODE_HORIZONS
    float sun = 1.0 - smoothstep(0.96, 1.02, length(p));
#else
    float sun = 1.0 - smoothstep(0.88, 0.94, max(abs(p.x), abs(p.y)));
#endif
    if (turned.z > 0.0) {
        sum += mix(sunColor(), vec3(1.0), 0.35) * 26.0 * sun * smoothstep(-0.12, 0.0, height);
    } else {
        p = place_ / 0.050;
        float phase = frame.moonPhase;
#if MODE_HORIZONS
        float moon = 1.0 - smoothstep(0.90, 0.98, length(p));
        float side = p.y * (phase > 4.0 ? -1.0 : 1.0) / sqrt(max(1.0 - p.x * p.x, 0.02));
        float lit = smoothstep(-0.10, 0.10, (phase > 4.0 ? (phase - 4.0) * 0.5 - 1.0 : 1.0 - phase * 0.5) - side);
        float ground = 0.80 + 0.20 * hash(floor(vec3(p * 9.0, 3.0)));
#else
        // Eight pixels across, like the game's.
        float moon = max(abs(p.x), abs(p.y)) < 1.0 ? 1.0 : 0.0;
        vec2 pixel = floor(p * 4.0) + 0.5;
        float side = pixel.y * 0.25 * (phase > 4.0 ? -1.0 : 1.0);
        float lit = side < (phase > 4.0 ? (phase - 4.0) * 0.5 - 1.0 : 1.0 - phase * 0.5) ? 1.0 : 0.0;
        float ground = 0.72 + 0.28 * step(0.35, hash(vec3(pixel, 7.0)));
#endif
        sum += vec3(0.80, 0.90, 1.00) * ground * (0.03 + 1.25 * lit) * moon * smoothstep(-0.12, 0.0, -height);
    }

    float night = 1.0 - dayAmount();
    if (night > 0.01) {
        vec3 place = turned * 170.0;
        float star = hash(floor(place));
        float inside = 1.0 - smoothstep(0.15, 0.45, length(fract(place) - 0.5));
        sum += vec3(0.75, 0.85, 1.0) * smoothstep(0.9965, 1.0, star) * inside * night * 0.7;
    }
    return sum * (1.0 - frame.rain) * smoothstep(-0.02, 0.03, direction.y);
}
