#include "glsl/lib/color.glsl"
// A quarter of the picture's size, for the glow around what is bright; nothing single may dominate.
void main() {
    vec2 o = frame.pixelSize;
    vec3 a = texture(history, uv + vec2(-o.x, -o.y)).rgb;
    vec3 b = texture(history, uv + vec2(o.x, -o.y)).rgb;
    vec3 c = texture(history, uv + vec2(-o.x, o.y)).rgb;
    vec3 d = texture(history, uv + vec2(o.x, o.y)).rgb;
    vec4 w = 1.0 / (1.0 + 0.25 * vec4(brightness(a), brightness(b), brightness(c), brightness(d)));
    TO = vec4((a * w.x + b * w.y + c * w.z + d * w.w) / dot(w, vec4(1.0)), 1.0);
}
