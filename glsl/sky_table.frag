#include "glsl/lib/sky.glsl"
void main() {
    vec3 direction = skyDirection(uv);
    if (frame.hasSky < 0.5) {
        vec3 color = toLinear(frame.fogColor);
        if (frame.dimension == 1) {
            color = netherHaze(0.0);
        } else if (frame.dimension == 2) {
            color = mix(vec3(0.085, 0.040, 0.140), vec3(0.310, 0.150, 0.510), exp(-max(direction.y, 0.0) * 2.4)) * (1.0 - 0.6 * smoothstep(-0.12, -0.75, direction.y));
        }
        skyTable = vec4(color, 1.0);
        return;
    }
    float height = frame.sunDirection.y;
    float day = dayAmount();
    float up = max(direction.y, 0.0);
    vec3 sky = mix(mix(NIGHT_ZENITH, DAY_ZENITH, day), mix(NIGHT_HORIZON, DAY_HORIZON, day), exp(-up * 4.6));

    sky.g *= 1.0 - 0.07 * day * exp(-up * 12.0); // a trace of violet over the land

    // A biome's own sky shifts the hue, not the brightness.
    vec3 biome = toLinear(max(frame.skyColor, 0.001));
    vec3 usual = toLinear(vec3(0.47, 0.65, 1.0));
    vec3 shift = (biome / (brightness(biome) + 1.0e-3)) / (usual / brightness(usual));
    sky *= mix(vec3(1.0), clamp(shift, 0.6, 1.6), 0.5 * day);

    // Sunrise and sunset: gold around the sun, rose and violet away from it.
    float towards = clamp(dot(horizontal(direction), horizontal(frame.sunDirection)) * 0.5 + 0.5, 0.0, 1.0); // rounding may go below 0
    // The gold gets pale and dim when the sun is gone.
    float sunk = sunkAmount();
    vec3 low = mix(mix(vec3(0.74, 0.36, 0.26), vec3(0.46, 0.27, 0.25), sunk), mix(vec3(4.50, 1.26, 0.26), vec3(1.75, 0.80, 0.46), sunk), pow(towards, 2.5));
    vec3 high = mix(vec3(0.085, 0.085, 0.18), vec3(0.17, 0.155, 0.23), towards);
    high *= 1.0 - 0.3 * sunk;
    vec3 evening = mix(high, low, exp(-up * (1.0 + 13.0 * up))) * mix(0.05, 1.0, smoothstep(-0.22, 0.05, height));
    sky = mix(sky, evening, duskAmount());

    // The glow around sun and moon.
    float toSun = dot(direction, frame.sunDirection);
    float glow = 0.05 * pow(max(toSun, 0.0), 6.0) + 0.20 * pow(max(toSun, 0.0), 70.0);
    sky += sunColor() * 3.5 * glow * smoothstep(-0.10, 0.03, height);
    sky += MOON_LIGHT * frame.moonBrightness * (0.05 * pow(max(-toSun, 0.0), 8.0)) * smoothstep(0.0, 0.14, -height);

    vec3 overcast = vec3(brightness(sky)) * vec3(0.52, 0.56, 0.62);
    skyTable = vec4(mix(sky, overcast, 0.92 * frame.rain) * (1.0 - 0.5 * frame.thunder), 1.0);
}
