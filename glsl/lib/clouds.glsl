#include "glsl/lib/air.glsl"
#include "glsl/lib/place.glsl"
#include "glsl/lib/layer.glsl"
// Horizons has soft clouds, Similarities flat blocks like the game's.
#if MODE_SIMILARITIES
#include "glsl/lib/clouds_blocks.glsl"
#else
#include "glsl/lib/clouds_soft.glsl"
#endif
