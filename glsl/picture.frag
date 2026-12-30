#include "glsl/lib/tone.glsl"
// From light to the screen: a little sharper than the smoothing leaves it, with the glow of what is bright.
void main() {
    ivec2 at = ivec2(gl_FragCoord.xy);
    ivec2 last = ivec2(frame.resolution) - 1;
    vec3 color = texelFetch(history, at, 0).rgb;
    vec3 a = texelFetch(history, max(at - ivec2(1, 0), ivec2(0)), 0).rgb;
    vec3 b = texelFetch(history, min(at + ivec2(1, 0), last), 0).rgb;
    vec3 c = texelFetch(history, max(at - ivec2(0, 1), ivec2(0)), 0).rgb;
    vec3 d = texelFetch(history, min(at + ivec2(0, 1), last), 0).rgb;
    vec3 low = min(color, min(min(a, b), min(c, d)));
    vec3 high = max(color, max(max(a, b), max(c, d)));
    color = clamp(color + (color - (a + b + c + d) * 0.25) * (0.225 * float(SHARPNESS)), low, high);
#if GLOW
    // The Nether's thick air spreads the light of lava farther.
    float around = (GLOW == 1 ? 0.04 : GLOW == 3 ? 0.14 : 0.075) * (frame.dimension == 1 ? 2.0 : 1.0);
    color = mix(color, texture(glow1, uv).rgb * (1.0 / 4.1), around);
#endif
    color = toPicture(color * exp2(0.35 * float(BRIGHTNESS)));
#if COLORS != 1
    color = clamp(mix(vec3(brightness(color)), color, COLORS == 0 ? 0.78 : 1.18), 0.0, 1.0);
#endif
    // Half a step of noise hides the steps of eight-bit colours in the sky.
    float noise = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    screen = vec4(color + (noise - 0.5) / 255.0, 1.0);
}
