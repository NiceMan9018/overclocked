#include "glsl/lib/sky.glsl"
#include "glsl/lib/shadow.glsl"
#include "glsl/lib/place.glsl"
// Sunlight in the air between the camera, or the portal, and what it sees: beams where something stands in the way of
// the rest.
const int STEPS = 9;

float litAt(vec3 position) {
    for (int map = 0; map < SHADOW_CASCADES; map++) {
        if (frame.shadowInfo[map].w < 0.5) {
            break;
        }
        vec3 place = (frame.shadowMatrix[map] * vec4(position, 1.0)).xyz;
        if (all(lessThan(abs(place - 0.5), vec3(0.49)))) {
            return texture(shadowMap, vec4(place.xy, float(map), place.z));
        }
    }
    return frame.eyeLight.y;
}

void main() {
    rays = vec4(0.0);
    if (frame.hasSky < 0.5 || frame.eyeMedium > 1) {
        return;
    }
    bool water = frame.eyeMedium == 1;
    float z = texture(depth, uv).r;
    vec3 end = worldPosition(uv, z);
    float distance = length(end);
    vec3 direction = end / distance;
    float begin = min(wayToEntry(direction), distance);
    float reach = min(distance - begin, water ? 40.0 : min(frame.viewDistance, 160.0));
    float sum = 0.0;
    float noise = grain(gl_FragCoord.xy);
    float before = 0.0;
    for (int i = 0; i < STEPS; i++) {
        // Short steps close by, long ones far away.
        float share = (float(i) + 1.0) / float(STEPS);
        float next = reach * share * share;
        sum += litAt(direction * (begin + mix(before, next, noise))) * (next - before);
        before = next;
    }
    float toLight = dot(direction, frame.lightDirection);
    float around = 0.30 + 0.9 * pow(max(toLight, 0.0), 5.0) + 1.1 * pow(max(toLight, 0.0), 40.0);
    vec3 light = directLight() * (LIGHT_RAYS == 1 ? 0.5 : LIGHT_RAYS == 3 ? 1.9 : 1.0);
    if (water) {
        rays = vec4(light * vec3(0.13, 0.25, 0.50) * sum * 0.008 * (0.3 + around), 1.0);
        return;
    }
    float thick = (0.00030 + 0.00055 * duskAmount()) * (1.0 - 0.95 * sunkAmount() * float(frame.sunIsLight > 0.5));
    // The sky's own colour has the light of all its air already.
    rays = vec4(light * sum * thick * around * (z == 1.0 ? 0.4 : 1.0), 1.0);
}
