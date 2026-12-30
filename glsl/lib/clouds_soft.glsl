// Clouds: a layer with flat bottoms and round tops, from two tables: where they are, and what frays their edges.

const float CLOUD_REACH = 3200.0; // none farther than this

// place: x and z in the world, moved by the wind; up: 0 at the bottom of the layer, 1 at the top.
vec2 cloudPlace(vec2 place) {
    return place + vec2(4096.0, 1024.0) * turns(1.0);
}

float cloudBody(vec2 place, float up) {
    float puffs = textureLod(cloudMap, place * (1.0 / 1024.0), 0.0).r;
    float many = textureLod(cloudMap, place * (1.0 / 4096.0), 0.0).g;
    float amount = puffs - mix(0.57 - 0.30 * many, 0.22, frame.rain) + 0.09 * float(CLOUD_AMOUNT - 1);
    return amount - 0.52 * up * up - 0.22 * (1.0 - smoothstep(0.0, 0.16, up));
}

float cloudCover(vec2 place) {
    return smoothstep(0.0, 0.14, cloudBody(place, 0.2));
}

// Light that a cloud sends on, by the angle to the sun (Henyey and Greenstein 1941); 1 is the same everywhere.
float scattered(float cosine, float g) {
    float d = 1.0 + g * g - 2.0 * g * cosine;
    return (1.0 - g * g) / (d * sqrt(d));
}

// What the clouds along a ray add to the picture (rgb), and how much of what is behind them is left (a).
vec4 cloudsTowards(vec3 direction, float reach, float noise, int steps) {
    if (!cloudsExist()) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float slope = abs(direction.y) < 1.0e-3 ? (direction.y < 0.0 ? -1.0e-3 : 1.0e-3) : direction.y;
    float a = frame.cloudHeight / slope;
    float b = (frame.cloudHeight + CLOUD_DEPTH) / slope;
    float from = max(min(a, b), 0.0);
    float to = min(min(max(a, b), min(reach, CLOUD_REACH)), from + 900.0);
    if (to <= from) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    float stride = (to - from) / float(steps);
    float toSun = dot(direction, frame.lightDirection);
    vec3 sun = directLight() * (1.0 - 0.55 * duskAmount()) * (0.66 * scattered(toSun, -0.10) + 0.16 * scattered(toSun, 0.72));
    vec3 above = skyColor(vec3(0.0, 1.0, 0.0));
    vec3 around = airColor(direction);
    vec3 top = above * 0.45 + around * 0.62;
    vec3 bottom = above * 0.17 + around * 0.23 + directLight() * 0.03;
    top *= 1.0 + 0.5 * frame.rain;
    bottom *= 1.0 + 0.9 * frame.rain;
    vec3 start = worldPlace(vec3(0.0));
    vec3 sum = vec3(0.0);
    float left = 1.0;
    float middle = 0.0;
    float weight = 0.0;
    for (int i = 0; i < steps; i++) {
        float t = from + (float(i) + noise) * stride;
        float up = (direction.y * t - frame.cloudHeight) * (1.0 / CLOUD_DEPTH);
        vec3 p = start + direction * t;
        p.xz = cloudPlace(p.xz);
        float body = cloudBody(p.xz, up);
        if (body <= 0.0) {
            continue;
        }
        body -= 0.20 * (1.0 - textureLod(cloudDetail, p * vec3(1.0 / 64.0, 1.0 / 48.0, 1.0 / 64.0), 0.0).r);
        if (body <= 0.0) {
            continue;
        }
        // How much cloud the light has come through.
        float way = 0.0;
        vec3 l = frame.lightDirection;
        way += 9.0 * max(cloudBody(p.xz + l.xz * 5.0, up + l.y * (5.0 / CLOUD_DEPTH)), 0.0);
        way += 16.0 * max(cloudBody(p.xz + l.xz * 16.0, up + l.y * (16.0 / CLOUD_DEPTH)), 0.0);
        way += 30.0 * max(cloudBody(p.xz + l.xz * 38.0, up + l.y * (38.0 / CLOUD_DEPTH)), 0.0);
        float lit = 0.74 * exp(-way * 0.75) + 0.26 * exp(-way * 0.16);
        vec3 color = sun * lit + mix(bottom, top, clamp(up * 1.3, 0.0, 1.0));
        float passes = exp(-min(body * 0.9, 0.16) * stride);
        sum += color * (left * (1.0 - passes));
        middle += t * left * (1.0 - passes);
        weight += left * (1.0 - passes);
        left *= passes;
        if (left < 0.03) {
            left = 0.0;
            break;
        }
    }
    if (weight < 1.0e-3) {
        return vec4(0.0, 0.0, 0.0, 1.0);
    }
    // Far away they fade into the air.
    middle /= weight;
    float clear = exp(-middle * (1.0 / 1700.0) * (1.0 + 0.8 * duskAmount())) * (1.0 - smoothstep(0.72, 1.0, middle / CLOUD_REACH));
    return vec4(sum * clear, 1.0 - (1.0 - left) * clear);
}
