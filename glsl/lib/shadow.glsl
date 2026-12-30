// How much of the sun's or the moon's light reaches a place.

// One map, smoothed over about four of its texels.
float shadowTaps(vec3 place, int map) {
    const float SPREAD = 1.25 / float(SHADOW_SIZE);
    float sum = 0.0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            float weight = float((2 - abs(x)) * (2 - abs(y)));
            sum += weight * texture(shadowMap, vec4(place.xy + vec2(x, y) * SPREAD, float(map), place.z));
        }
    }
    return sum / 16.0;
}

// position: relative to the camera; facing: normal towards the light, 0..1; open: used where no map reaches.
float shadowAt(vec3 position, vec3 normal, float facing, float open) {
    float distance = length(position);
    for (int map = 0; map < SHADOW_CASCADES; map++) {
        vec4 info = frame.shadowInfo[map];
        if (info.w < 0.5) {
            return open;
        }
        // Away from the surface by about its own texel, more when the light grazes it.
        vec3 lifted = position + normal * info.x * (1.0 + 2.0 * (1.0 - facing));
        vec3 place = (frame.shadowMatrix[map] * vec4(lifted, 1.0)).xyz;
        vec3 edge = abs(place - 0.5);
        float inside = max(edge.x, edge.y);
        if (inside > 0.492 || edge.z > 0.5) {
            continue;
        }
        float lit = shadowTaps(place, map);
        if (map == SHADOW_CASCADES - 1) {
            lit = mix(lit, open, smoothstep(0.42, 0.49, inside));
        } else if (inside > 0.44) {
            // Over into the next map without a line.
            vec4 next = frame.shadowInfo[map + 1];
            if (next.w > 0.5) {
                vec3 wider = position + normal * next.x * (1.0 + 2.0 * (1.0 - facing));
                float coarse = shadowTaps((frame.shadowMatrix[map + 1] * vec4(wider, 1.0)).xyz, map + 1);
                lit = mix(lit, coarse, smoothstep(0.44, 0.49, inside));
            }
        }
        return lit;
    }
    return open;
}
