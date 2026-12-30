#include "glsl/lib/clouds.glsl"
// The clouds, at half the size: they are soft, and the smoothing over time fills in the rest.
void main() {
    // The farthest thing around: clouds go right up to the edges of what stands before them.
    vec2 step_ = frame.pixelSize * 2.0;
    vec4 a = gather(depth, uv + step_ * vec2(-0.5, -0.5), 0);
    vec4 b = gather(depth, uv + step_ * vec2(0.5, -0.5), 0);
    vec4 c = gather(depth, uv + step_ * vec2(-0.5, 0.5), 0);
    vec4 d = gather(depth, uv + step_ * vec2(0.5, 0.5), 0);
    vec4 most = max(max(a, b), max(c, d));
    float z = max(max(most.x, most.y), max(most.z, most.w));
    vec3 direction = normalize(worldDirection(uv));
    float reach = z == 1.0 ? 1.0e6 : length(worldPosition(uv, z));
    int steps = frame.hasPrevious > 0.5 ? 14 : 40; // nothing to add up with yet: finer at once
    clouds = cloudsTowards(direction, reach, grain(gl_FragCoord.xy), steps);
}
