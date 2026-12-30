// The table behind all water: many small waves in many directions, each going round a whole number of times, so that
// the table goes on without a seam. x, y: slope; z: height, 0..1.
void main() {
    vec2 at = uv * 6.2831853;
    vec2 slope = vec2(0.0);
    float height = 0.0;
    float total = 0.0;
    float weight = 1.0;
    float turnsPerTile = 6.0;
    for (int i = 0; i < 34; i++) {
        float angle = 0.6 + 1.9 * sin(float(i) * 2.399963); // mostly with the wind
        vec2 k = round(vec2(cos(angle), sin(angle)) * turnsPerTile);
        float x = dot(k, at) + float(i) * 1.7;
        // Narrow crests and wide troughs (Finch 2004, GPU Gems chapter 1).
        float s = 0.5 + 0.5 * sin(x);
        float crest = s * s;
        float change = s * cos(x);
        height += crest * weight;
        slope += k * (change * weight / turnsPerTile);
        total += weight;
        // Each wave pushes the ones after it aside a little: no straight lines.
        at -= normalize(k) * change * weight * 0.9 / turnsPerTile;
        weight *= 0.90;
        turnsPerTile *= 1.075;
    }
    waves = vec4(slope / sqrt(total), height / total, 1.0);
}
