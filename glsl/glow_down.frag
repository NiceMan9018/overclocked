// Half the size, softened (Bjorge 2015, "Bandwidth-Efficient Rendering").
void main() {
    vec2 o = 1.0 / vec2(textureSize(FROM, 0));
    vec3 sum = texture(FROM, uv).rgb * 4.0;
    sum += texture(FROM, uv - o).rgb + texture(FROM, uv + o).rgb;
    sum += texture(FROM, uv + vec2(o.x, -o.y)).rgb + texture(FROM, uv + vec2(-o.x, o.y)).rgb;
    TO = vec4(sum * 0.125, 1.0);
}
