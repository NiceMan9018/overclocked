#include "glsl/lib/noise.glsl"
// What frays the edges of clouds.
void main() {
    vec3 p = vec3(uv, (float(layer) + 0.5) / 32.0);
    cloudDetail = vec4(0.6 * lumps(p * 4.0, 4, 31u) + 0.4 * lumps(p * 8.0, 8, 32u));
}
