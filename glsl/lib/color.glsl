// Textures and the screen are in sRGB; light is added up in linear colours.
vec3 toLinear(vec3 c) {
    return pow(c, vec3(2.2));
}

vec3 toScreen(vec3 c) {
    return pow(c, vec3(1.0 / 2.2));
}

float brightness(vec3 c) {
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}
