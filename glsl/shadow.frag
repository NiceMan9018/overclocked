in vec2 uv;
void main() {
#if !defined(VERTEX_TERRAIN) || defined(ALPHA_TEST)
    if (drawnTexture(uv).a < 0.1) {
        discard;
    }
#endif
}
