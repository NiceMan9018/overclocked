// The lit picture before water is drawn over it: what water reflects and lets through.
void main() {
    behind = texelFetch(scene, ivec2(gl_FragCoord.xy), 0);
}
