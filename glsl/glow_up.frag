// Twice the size, softened, added to the narrower glow that is there.
void main() {
    vec2 o = 0.5 / vec2(textureSize(FROM, 0));
    vec3 sum = texture(FROM, uv + vec2(-2.0 * o.x, 0.0)).rgb + texture(FROM, uv + vec2(2.0 * o.x, 0.0)).rgb;
    sum += texture(FROM, uv + vec2(0.0, -2.0 * o.y)).rgb + texture(FROM, uv + vec2(0.0, 2.0 * o.y)).rgb;
    sum += (texture(FROM, uv + vec2(-o.x, o.y)).rgb + texture(FROM, uv + vec2(o.x, o.y)).rgb
            + texture(FROM, uv + vec2(o.x, -o.y)).rgb + texture(FROM, uv + vec2(-o.x, -o.y)).rgb) * 2.0;
    TO = vec4(sum * (0.9 / 12.0), 1.0);
}
