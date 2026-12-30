// The shimmer over enchanted things shines by itself, in the dark too. Until there is light its colour waits where mobs and
// items have no use for the space: its strength in the emission, its hue in the colour's alpha.
uint shimmerStrength(vec3 color) {
    return uint(dot(color, vec3(85.0)) + 0.5);
}

float shimmerHue(vec3 color) {
    vec2 share = floor(color.rg / max(color.r + color.g + color.b, 0.001) * 15.0 + 0.5);
    return (share.x * 16.0 + share.y) / 255.0;
}

vec3 shimmerColor(uint strength, float hue) {
    uint both = uint(hue * 255.0 + 0.5);
    vec2 share = vec2(both >> 4u, both & 15u) / 15.0;
    return vec3(share, max(1.0 - share.x - share.y, 0.0)) * float(strength) / 85.0;
}
