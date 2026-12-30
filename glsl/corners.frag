#include "glsl/lib/place.glsl"
// Corners, and the ground under grass, get less of the sky's light: how much of the space around each second pixel
// is open (McGuire, Mara and Luebke 2012, "Scalable Ambient Obscurance"). Beside it the distance, for enlarging.
const int TAPS = 7;
const float REACH = 1.1; // blocks

void main() {
    ivec2 at = ivec2(gl_FragCoord.xy) * 2 + ivec2(frame.index & 1, frame.index >> 1 & 1);
    float z = texelFetch(depth, at, 0).r;
    float distance = linearDepth(z);
    corners = vec4(1.0, clamp(distance / frame.viewDistance, 0.0, 1.0), 0.0, 1.0);
    float radius = REACH * frame.projection[1][1] * 0.5 * frame.resolution.y / distance; // in pixels
    if (z == 1.0 || radius < 2.0 || z < HAND_DEPTH * 0.5 + 0.5) {
        return;
    }
    radius = min(radius, 130.0);
    vec3 here = worldPosition((vec2(at) + 0.5) * frame.pixelSize, z);
    if (onPortal(here)) {
        corners.g = 1.0;
        return;
    }
    vec3 n = decodeNormal(texelFetch(surface, at, 0).xy);
    float turn = grain(gl_FragCoord.xy) * 6.2831853;
    float shift = fract(grain(gl_FragCoord.yx + 17.0) + 0.37);
    float sum = 0.0;
    for (int i = 0; i < TAPS; i++) {
        float share = (float(i) + shift) / float(TAPS);
        float angle = turn + float(i) * 2.399963;
        ivec2 to = at + ivec2(vec2(cos(angle), sin(angle)) * radius * share * sqrt(share));
        to = clamp(to, ivec2(0), ivec2(frame.resolution) - 1);
        float there = texelFetch(depth, to, 0).r;
        vec3 place = worldPosition((vec2(to) + 0.5) * frame.pixelSize, there);
        if (there == 0.0 || onPortal(place)) {
            continue; // another world is seen there: what this one has in that place is not known, so it counts as open
        }
        vec3 v = place - here;
        float vv = dot(v, v);
        float f = max(1.0 - vv / (REACH * REACH), 0.0);
        sum += f * f * max(dot(v, n) - 0.012 - 0.0006 * distance, 0.0) / (sqrt(vv) + 0.01);
    }
    float open = max(1.0 - sum * 2.1 / float(TAPS), 0.0);
    corners.r = mix(open, 1.0, clamp((8.0 - radius) / 6.0, 0.0, 1.0));
}
