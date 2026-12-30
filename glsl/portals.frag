#include "glsl/lib/air.glsl"
#include "glsl/lib/layer.glsl"
#include "glsl/lib/place.glsl"
// A world behind a portal is in the picture already, with its own light and air. What lies before the portal goes over
// that: the air of the world the player is in, and its clouds.

#if PORTAL_GLOW
// The edge of what shows the other world shines in the portal's colour: along the frame, and around the hole while it opens.
vec3 shiningEdge(vec3 position) {
    vec3 sum = vec3(0.0);
    for (int i = 0; i < frame.openings; i++) {
        vec4 glow = frame.openingGlow[i];
        vec3 right = frame.openingRight[i].xyz;
        vec3 up = frame.openingUp[i].xyz;
        vec3 from = position - frame.openingCenter[i].xyz;
        vec2 size = vec2(frame.openingCenter[i].w, frame.openingRight[i].w);
        vec2 at = vec2(dot(from, right), dot(from, up));
        vec2 inside = size - abs(at);
        vec3 out_ = cross(right, up);
        if (dot(glow.rgb, glow.rgb) == 0.0 || abs(dot(from, out_)) > 0.5 || min(inside.x, inside.y) < -0.01) {
            continue;
        }
        float hole = (glow.w - length(at / size)) * min(size.x, size.y);
        float edge = max(min(min(inside.x, inside.y), hole), 0.0);
        // It flickers slowly, like the surface of a portal.
        float along = atan(at.y, at.x);
        float wave = 1.0 + (0.18 * swing(900.0, along * 3.0) + 0.14 * swing(1500.0, -along * 5.0 + 1.0)) * smoothstep(0.4, 1.0, length(at / size));
        float shine = 2.2 * exp(-edge * 14.0) + 0.42 * exp(-edge * 4.0);
        // Nobody walks into a glare.
        sum += toLinear(glow.rgb) * shine * wave * smoothstep(0.3, 1.8, abs(dot(frame.openingCenter[i].xyz, out_)));
    }
    return sum * float(PORTAL_GLOW) * 0.5;
}
#endif

void main() {
    vec3 color = texelFetch(behind, ivec2(gl_FragCoord.xy), 0).rgb;
    vec3 position = worldPosition(uv, texture(depth, uv).r); // of the portal
#if PORTAL_GLOW
    color += shiningEdge(position);
#endif
    color = throughAir(color, position);
#if CLOUDS
    vec4 cloud = texture(clouds, uv);
    color = mix(color, color * cloud.a + cloud.rgb, behindClouds(position));
#endif
    scene = vec4(color, 1.0);
}
