// The beams are half the size of the picture: of the four around a pixel, those at its own distance count most.
void main() {
    vec2 size = vec2(textureSize(rays, 0));
    vec2 p = uv * size - 0.5;
    ivec2 low = ivec2(floor(p));
    vec2 f = p - vec2(low);
    float here = linearDepth(texelFetch(depth, ivec2(gl_FragCoord.xy), 0).r);
    vec3 sum = vec3(0.0);
    float total = 1.0e-4;
    for (int i = 0; i < 4; i++) {
        ivec2 o = ivec2(i & 1, i >> 1);
        ivec2 at = clamp(low + o, ivec2(0), ivec2(size) - 1);
        float there = linearDepth(texture(depth, (vec2(at) + 0.5) / size).r);
        vec2 w = mix(1.0 - f, f, vec2(o));
        float weight = (w.x * w.y + 0.01) / (0.02 + abs(there - here) / (here + there));
        sum += texelFetch(rays, at, 0).rgb * weight;
        total += weight;
    }
    scene = vec4(sum / total, 0.0);
}
