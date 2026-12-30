// From a vertex to its pixels.
#ifdef VERTEX_STAGE
#define VARYING out
#else
#define VARYING in
#endif

VARYING vec4 tint;
VARYING vec2 uv;
VARYING vec2 light;
VARYING vec3 position;
VARYING float occlusion;
flat VARYING vec3 normal;
flat VARYING vec4 overlay;
flat VARYING uint blockMaterial;
flat VARYING float emission;
#ifndef VERTEX_TERRAIN
flat VARYING uint mob;
#endif
