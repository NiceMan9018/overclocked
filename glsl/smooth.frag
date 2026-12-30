#include "glsl/lib/color.glsl"
// Adds this frame's picture to those before it. Every frame is shifted by another part of a pixel, so edges come out
// smooth, and the grain of clouds, corners and beams averages out (Karis 2014, "High Quality Temporal Supersampling").

// Bright pixels count less, or single ones would flicker.
vec3 squeezed(vec3 c) {
    return c / (1.0 + brightness(c));
}

vec3 widened(vec3 c) {
    return c / max(1.0 - brightness(c), 1.0e-3);
}

// Last frame's picture between its pixels, sharp: Catmull-Rom after MJP's SampleTextureCatmullRom (MIT license, see
// CREDITS.txt; https://gist.github.com/TheRealMJP/c83b8c0f46b63f3a88a5986f4fa982b1), without the corners (Jimenez 2016).
vec3 earlier(vec2 place) {
    vec2 at = place * frame.resolution;
    vec2 middle = floor(at - 0.5) + 0.5;
    vec2 f = at - middle;
    vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f));
    vec2 w1 = 1.0 + f * f * (-2.5 + 1.5 * f);
    vec2 w2 = f * (0.5 + f * (2.0 - 1.5 * f));
    vec2 w3 = f * f * (-0.5 + 0.5 * f);
    vec2 w12 = w1 + w2;
    vec2 t0 = (middle - 1.0) * frame.pixelSize;
    vec2 t12 = (middle + w2 / w12) * frame.pixelSize;
    vec2 t3 = (middle + 2.0) * frame.pixelSize;
    vec3 sum = textureLod(historyPrevious, t12, 0.0).rgb * (w12.x * w12.y);
    sum += textureLod(historyPrevious, vec2(t12.x, t0.y), 0.0).rgb * (w12.x * w0.y);
    sum += textureLod(historyPrevious, vec2(t0.x, t12.y), 0.0).rgb * (w0.x * w12.y);
    sum += textureLod(historyPrevious, vec2(t3.x, t12.y), 0.0).rgb * (w3.x * w12.y);
    sum += textureLod(historyPrevious, vec2(t12.x, t3.y), 0.0).rgb * (w12.x * w3.y);
    float total = w12.x * w12.y + w12.x * w0.y + w0.x * w12.y + w3.x * w12.y + w12.x * w3.y;
    return max(sum / total, vec3(0.0));
}

void main() {
    ivec2 at = ivec2(gl_FragCoord.xy);
    ivec2 last = ivec2(frame.resolution) - 1;
    vec2 shift = frame.jitter * 0.5 * frame.resolution; // in pixels
    vec3 now = vec3(0.0);
    float total = 0.0;
    vec3 mean = vec3(0.0);
    vec3 squares = vec3(0.0);
    float nearest = 1.0;
    ivec2 nearestAt = at;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            ivec2 to = clamp(at + ivec2(x, y), ivec2(0), last);
            vec3 c = squeezed(max(texelFetch(scene, to, 0).rgb, vec3(0.0)));
            vec2 d = vec2(x, y) - shift;
            float weight = exp(-2.3 * dot(d, d));
            now += c * weight;
            total += weight;
            mean += c;
            squares += c * c;
            float z = texelFetch(depth, to, 0).r;
            if (z < nearest && z > 0.0) { // 0: not a pixel of the world behind a portal
                nearest = z;
                nearestAt = to;
            }
        }
    }
    now /= total;
    mean *= 1.0 / 9.0;
    vec3 spread = sqrt(max(squares * (1.0 / 9.0) - mean * mean, vec3(0.0)));

    // Where this was a frame ago: edges move with what is in front.
    vec2 place = uv;
    bool hand = texelFetch(material, nearestAt, 0).r == MATERIAL_HAND;
    if (!hand) {
        vec3 there = worldPosition((vec2(nearestAt) + 0.5) * frame.pixelSize, nearest);
        vec4 before = frame.previousViewProjection * vec4(there, 1.0);
        vec4 after = frame.viewProjection * vec4(there, 1.0);
        place += (before.xy / before.w - (after.xy / after.w - frame.jitter)) * 0.5;
    }
    float keep = 0.93;
    if (frame.hasPrevious < 0.5 || any(greaterThan(abs(place - 0.5), vec2(0.5)))) {
        keep = 0.0;
    }
    // What was there before may be something else by now: it has to look like the pixels around.
    vec3 old = squeezed(earlier(place));
    vec3 range = spread * 1.3 + 1.0e-4;
    vec3 off = old - mean;
    vec3 far = abs(off) / range;
    old = mean + off / max(max(far.x, max(far.y, far.z)), 1.0);
    history = vec4(widened(mix(now, old, keep)), 1.0);
}
