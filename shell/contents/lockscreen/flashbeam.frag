#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float level;
    float aspect;
    float tilt;
    float spread;
} ubuf;
void main() {
    vec2 uv = qt_TexCoord0;
    float lvl = clamp(ubuf.level, 0.0, 1.0);
    if (lvl <= 0.001 || ubuf.tilt <= 0.01) { fragColor = vec4(0.0); return; }
    vec2 origin = vec2(0.5, 0.775);
    vec2 p = vec2((uv.x - origin.x) * max(0.5, ubuf.aspect), origin.y - uv.y);
    if (p.y < -0.02) { fragColor = vec4(0.0); return; }
    float h = max(0.0, p.y);
    float halfSpread = mix(0.26, 0.56, clamp(ubuf.spread, 0.0, 1.0));
    float coneHalfW = 0.045 + h * halfSpread * (0.72 + 0.28 * ubuf.tilt);
    float radialDist = abs(p.x) / max(0.001, coneHalfW);
    float edgeMask = 1.0 - smoothstep(0.45, 1.04, radialDist);
    float coreBeam = 1.0 - smoothstep(0.0, 0.52, radialDist);
    float topFade = 1.0 - smoothstep(0.46, 0.76, h);
    float baseStart = smoothstep(-0.01, 0.035, p.y);
    float falloff = exp(-h * mix(2.7, 1.55, lvl));
    float emitterHotspot = exp(-dot(p * vec2(1.4, 2.2), p * vec2(1.4, 2.2)) * 95.0);
    float beamAlpha = (edgeMask * 0.62 + coreBeam * 0.48) * topFade * baseStart * falloff + emitterHotspot * 0.65 * baseStart;
    beamAlpha *= pow(lvl, 0.78) * ubuf.tilt;
    vec3 col = mix(vec3(0.84, 0.91, 1.0), vec3(1.0, 0.965, 0.87), clamp(coreBeam * 0.7 + emitterHotspot * 0.5, 0.0, 1.0));
    float outA = clamp(beamAlpha * 0.92, 0.0, 0.95) * ubuf.qt_Opacity;
    fragColor = vec4(col * outA, outA);
}
