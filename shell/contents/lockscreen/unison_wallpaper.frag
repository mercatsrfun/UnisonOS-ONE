#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float unlockT;
    float aspect;
    float accentHue;
    vec4 bgTop;
    vec4 bgBottom;
    vec4 lobe1ColA;
    vec4 lobe1ColB;
    vec4 lobe2ColA;
    vec4 lobe2ColB;
} ubuf;
float sdRoundBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + vec2(r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
vec2 rot2d(vec2 p, float a) {
    float c = cos(a), s = sin(a);
    return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}
void main() {
    vec2 uv = qt_TexCoord0;
    float u = clamp(ubuf.unlockT, 0.0, 1.0);
    float asp = max(0.3, ubuf.aspect);
    vec3 canvas = mix(ubuf.bgTop.rgb, ubuf.bgBottom.rgb, smoothstep(0.0, 1.0, uv.y));
    vec2 p = vec2((uv.x - 0.5) * asp, uv.y - 0.5);
    vec2 c1 = mix(vec2(-0.11, -0.14), vec2(-0.16, -0.22), u);
    float a1 = mix(-0.46, -0.24, u);
    vec2 p1 = rot2d(p - c1, a1);
    float m1 = 1.0 - smoothstep(-0.035, 0.045, sdRoundBox(p1, mix(vec2(0.24, 0.36), vec2(0.30, 0.42), u), 0.19));
    vec3 col1 = mix(ubuf.lobe1ColA.rgb, ubuf.lobe1ColB.rgb, clamp(p1.y * 1.4 + 0.5, 0.0, 1.0));
    vec2 c2 = mix(vec2(0.13, 0.16), vec2(0.18, 0.24), u);
    float a2 = mix(0.52, 0.31, u);
    vec2 p2 = rot2d(p - c2, a2);
    float m2 = 1.0 - smoothstep(-0.04, 0.05, sdRoundBox(p2, mix(vec2(0.25, 0.35), vec2(0.31, 0.40), u), 0.20));
    vec3 col2 = mix(ubuf.lobe2ColA.rgb, ubuf.lobe2ColB.rgb, clamp(p2.x * 1.5 + 0.5, 0.0, 1.0));
    canvas = mix(mix(canvas, col1, m1 * 0.90), col2, m2 * 0.86);
    vec2 glassCenter = mix(vec2(0.02, 0.03), vec2(-0.03, -0.05), u);
    float glassRad = mix(0.175, 0.215, u);
    vec2 pg = p - glassCenter;
    float blueShadow = exp(-max(0.0, length(pg - vec2(0.015, 0.028)) - glassRad * 0.85) * 14.0);
    canvas = mix(canvas, vec3(0.05, 0.18, 0.48), blueShadow * 0.34);
    float glassMask = 1.0 - smoothstep(-0.004, 0.004, length(pg) - glassRad);
    if (glassMask > 0.001) {
        vec2 n = pg / max(glassRad, 0.0001);
        float r2 = dot(n, n);
        vec2 ro = -n * (0.045 * (1.0 - r2 * 0.65));
        float rm1 = 1.0 - smoothstep(-0.03, 0.04, sdRoundBox(rot2d((p + ro) - c1, a1), mix(vec2(0.24, 0.36), vec2(0.30, 0.42), u), 0.19));
        float rm2 = 1.0 - smoothstep(-0.035, 0.045, sdRoundBox(rot2d((p + ro) - c2, a2), mix(vec2(0.25, 0.35), vec2(0.31, 0.40), u), 0.20));
        vec3 ref = mix(mix(mix(ubuf.bgTop.rgb, ubuf.bgBottom.rgb, clamp(uv.y + ro.y, 0.0, 1.0)), col1, rm1 * 0.94), col2, rm2 * 0.90);
        ref += vec3(0.06, 0.12, 0.24) * (1.0 - r2);
        float spec = clamp(dot(normalize(vec3(n, 0.85)), normalize(vec3(-0.45, -0.65, 0.62))), 0.0, 1.0);
        ref += vec3(1.0) * (pow(spec, 6.0) * 0.28 + smoothstep(0.76, 0.99, sqrt(clamp(r2, 0.0, 1.0))) * 0.24);
        canvas = mix(canvas, clamp(ref, 0.0, 1.0), glassMask);
    }
    fragColor = vec4(clamp(canvas, 0.0, 1.0) * ubuf.qt_Opacity, ubuf.qt_Opacity);
}
