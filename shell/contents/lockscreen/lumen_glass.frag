#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float cornerRadius;
    float darkMode;
    vec2 itemSize;
    vec2 screenSize;
    vec4 bgRect;
} ubuf;

layout(binding = 1) uniform sampler2D bgSource;

float sdRoundBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + vec2(r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float getLum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

vec3 setLum(vec3 c, float l) {
    c += vec3(l - getLum(c));
    float minC = min(min(c.r, c.g), c.b), maxC = max(max(c.r, c.g), c.b);
    if (minC < 0.0) c = vec3(l) + ((c - vec3(l)) * l) / max(l - minC, 0.0001);
    if (maxC > 1.0) c = vec3(l) + ((c - vec3(l)) * (1.0 - l)) / max(maxC - l, 0.0001);
    return clamp(c, 0.0, 1.0);
}

vec3 blendLuminosity(vec3 base, vec3 blend) { return setLum(base, getLum(blend)); }

void main() {
    vec2 sz = max(ubuf.itemSize, vec2(1.0));
    vec2 halfExt = sz * 0.5;
    float r = clamp(ubuf.cornerRadius, 0.0, min(halfExt.x, halfExt.y));
    vec2 p = (qt_TexCoord0 - 0.5) * sz;

    float dOut = sdRoundBox(p, halfExt, r);
    float m = 1.0 - smoothstep(-0.75, 0.75, dOut);
    if (m <= 0.001) { fragColor = vec4(0.0); return; }

    vec2 scrUv = clamp((ubuf.bgRect.xy + qt_TexCoord0 * ubuf.bgRect.zw) / max(ubuf.screenSize, vec2(1.0)), vec2(0.002), vec2(0.998));
    vec3 base = texture(bgSource, scrUv).rgb;

    base = mix(base, blendLuminosity(base, vec3(0.411765)), 0.20);

    float dm = clamp(ubuf.darkMode, 0.0, 1.0);
    float pressLift = clamp(ubuf.progress, 0.0, 1.0) * 0.12;
    vec3 lightFill = clamp(base + vec3(0.30 + pressLift), 0.0, 1.0);
    vec3 darkFill = clamp(mix(base, vec3(0.0), 0.30) + vec3(pressLift), 0.0, 1.0);
    base = mix(lightFill, darkFill, dm);

    float dTop = sdRoundBox(p - vec2(0.0, 1.0), halfExt, r);
    float innerShadow1 = smoothstep(-1.1, 0.4, dTop);
    base = clamp(base + vec3(1.0) * innerShadow1 * 0.60, 0.0, 1.0);

    float a = m * ubuf.qt_Opacity;
    fragColor = vec4(clamp(base, 0.0, 1.0) * a, a);
}
