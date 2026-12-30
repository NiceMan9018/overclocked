#include "glsl/lib/varyings.glsl"
#include "glsl/lib/wind.glsl"
void main() {
    WorldVertex v = readVertex();
    v.position = inTheWind(v.position, v.material, v.height, v.light.y);
    tint = v.color;
    uv = v.uv;
    light = v.light;
    position = v.position;
    occlusion = v.occlusion;
    if (v.material == MATERIAL_PLANT) {
        occlusion *= 0.55 + 0.45 * v.height; // it is dark between the blades
    }
    normal = dot(v.normal, v.normal) > 0.0 ? v.normal : vec3(0.0, 1.0, 0.0);
    overlay = v.overlay;
    blockMaterial = v.material;
    emission = v.emission;
#ifndef VERTEX_TERRAIN
    mob = v.mob;
#endif
    gl_Position = clipPosition(v);
}
