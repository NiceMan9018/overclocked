#include "glsl/lib/wind.glsl"
out vec2 uv;
void main() {
    WorldVertex v = readVertex();
    uv = v.uv;
    v.position = inTheWind(v.position, v.material, v.height, v.light.y);
    gl_Position = clipPosition(v);
}
