// The layer of air that clouds are in.
#if MODE_SIMILARITIES
const float CLOUD_DEPTH = 7.0;
#else
const float CLOUD_DEPTH = 52.0; // from the bottoms to the highest tops, in blocks
#endif

bool cloudsExist() {
    return CLOUDS != 0 && frame.hasSky > 0.5 && frame.cloudHeight > -1.0e5;
}

// How much of the layer lies between the camera and a place, 0..1.
float behindClouds(vec3 position) {
    if (!cloudsExist()) {
        return 0.0;
    }
    float bottom = frame.cloudHeight;
    float top = bottom + CLOUD_DEPTH;
    float between = max(min(max(position.y, 0.0), top) - max(min(position.y, 0.0), bottom), 0.0);
    return clamp(between * (1.0 / CLOUD_DEPTH), 0.0, 1.0);
}
