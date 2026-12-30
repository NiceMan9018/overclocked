// What a mirror shows: a walk along the ray over the picture without water, to where it goes behind something.
// Returns that colour and how much to trust it: 0 where the ray leaves the picture or meets nothing.
vec4 seenInMirror(vec3 position, vec3 direction, float noise) {
    vec4 from = frame.viewProjection * vec4(position, 1.0);
    vec4 along = frame.viewProjection * vec4(direction, 0.0);
    float stride = 0.25 + 0.012 * length(position);
    float before = 0.0;
    float t = stride * (0.3 + noise);
    for (int i = 0; i < 16; i++) {
        vec4 p = from + along * t;
        if (p.w < 0.05) {
            break;
        }
        vec3 q = p.xyz / p.w * 0.5 + 0.5;
        if (any(greaterThan(abs(q - 0.5), vec3(0.5)))) {
            break;
        }
        float there = textureLod(solidDepth, q.xy, 0.0).r;
        if (there == 0.0) {
            break; // beside the portal this world is seen through
        }
        if (there < q.z) {
            float gap = linearDepth(q.z) - linearDepth(there);
            if (gap < 1.0 + (t - before) * 1.6) {
                // Between the last step and this one: halve it a few times.
                float low = before;
                float high = t;
                for (int k = 0; k < 5; k++) {
                    float half_ = (low + high) * 0.5;
                    vec4 m = from + along * half_;
                    vec3 r = m.xyz / m.w * 0.5 + 0.5;
                    if (textureLod(solidDepth, r.xy, 0.0).r < r.z) {
                        high = half_;
                        q = r;
                    } else {
                        low = half_;
                    }
                }
                vec2 edge = smoothstep(0.0, 0.08, 0.5 - abs(q.xy - 0.5));
                return vec4(textureLod(behind, q.xy, 0.0).rgb, edge.x * edge.y);
            }
        }
        before = t;
        t += stride;
        stride *= 1.42;
    }
    return vec4(0.0);
}
