// Where something is in the world, for patterns that repeat after 4096 blocks or a whole part of that.
vec3 worldPlace(vec3 position) {
    return vec3(ivec3(frame.cameraBlock.x & 4095, frame.cameraBlock.y, frame.cameraBlock.z & 4095)) + frame.cameraFraction + position;
}

// 0..1, `count` times an hour: the clock starts over after an hour, and nothing may jump then.
float turns(float count) {
    return fract(frame.time * (count / 3600.0));
}

float swing(float count, float shift) {
    return sin(turns(count) * 6.2831853 + shift);
}

// Different for every pixel and frame, evenly spread over neighbours (Jimenez 2014): what it does to the picture
// is gone once a few frames are added up.
float grain(vec2 pixel) {
    pixel += float(frame.index % 64) * 5.588238;
    return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}
