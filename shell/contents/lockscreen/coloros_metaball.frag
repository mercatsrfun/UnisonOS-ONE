#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float dir;
    float passMode;
    vec2 itemSize;
    vec2 screenSize;
    vec4 bgRect;
    vec4 colA_bg1;
    vec4 colA_bg2;
    vec4 colA_c1;
    vec4 colA_c2;
    vec4 colB_bg1;
    vec4 colB_bg2;
    vec4 colB_c1;
    vec4 colB_c2;
} ubuf;

layout(binding = 1) uniform sampler2D bgSource;

float sdRoundBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + vec2(r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sdIosSquircle(vec2 p, vec2 b, float r, float power) {
    vec2 q = abs(p) - b + vec2(r);
    vec2 m = max(q, 0.0);
    return pow(pow(m.x, power) + pow(m.y, power), 1.0 / power) + min(max(q.x, q.y), 0.0) - r;
}

float smin(float a, float b, float k) {
    float h = clamp(0.5 + 0.5 * (b - a) / max(k, 0.0001), 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

float sdCapsule(vec2 p, vec2 a, vec2 b, float r) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
    return length(pa - ba * h) - r;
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

vec3 blendSoftLight(vec3 base, vec3 blend) {
    vec3 lo = base - (1.0 - 2.0 * blend) * base * (1.0 - base);
    vec3 d = mix(sqrt(max(base, vec3(0.0))), ((16.0 * base - 12.0) * base + 4.0) * base, step(base, vec3(0.25)));
    vec3 hi = base + (2.0 * blend - 1.0) * (d - base);
    return mix(lo, hi, step(vec3(0.5), blend));
}

vec3 evalCardGlass(vec2 uvItem, vec2 localPx, vec2 halfExt, vec4 bg1, vec4 bg2, vec4 c1, vec4 c2, float d) {
    vec2 scrUv = clamp((ubuf.bgRect.xy + uvItem * ubuf.bgRect.zw) / max(ubuf.screenSize, vec2(1.0)), vec2(0.002), vec2(0.998));
    vec3 base = texture(bgSource, scrUv).rgb;
    base = mix(base, blendLuminosity(base, vec3(0.412)), 0.40);
    float gx = clamp((localPx.x / max(halfExt.x, 1.0)) * 0.5 + 0.5, 0.0, 1.0);
    float gy = clamp((localPx.y / max(halfExt.y, 1.0)) * 0.5 + 0.5, 0.0, 1.0);
    base = mix(base, blendSoftLight(base, mix(c1.rgb, c2.rgb, gx)), 0.50);
    if (bg1.a > 0.001) {
        base = mix(base, mix(bg1.rgb, bg2.rgb, clamp(gx * 0.65 + gy * 0.35, 0.0, 1.0)), clamp(bg1.a * 0.55, 0.0, 0.65));
    }
    if (bg2.a > 0.5 && bg2.a < 1.5) {
        base += c1.rgb * exp(-dot(vec2(gx - 0.82, gy - 0.5), vec2(gx - 0.82, gy - 0.5)) * 4.5) * 0.14;
    }
    float topHi = clamp(1.0 - gy * 1.45, 0.0, 1.0);
    base += vec3(1.0) * smoothstep(-7.0, 0.0, d) * topHi * max(0.14, c2.a);
    base += vec3(1.0) * (1.0 - smoothstep(0.0, 1.35, abs(d + 0.65))) * mix(0.14, 0.30, topHi);
    return clamp(base, 0.0, 1.0);
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 sz = max(ubuf.itemSize, vec2(1.0));
    vec2 p = (uv - 0.5) * sz;
    int mode = int(floor(ubuf.passMode + 0.5));

    if (mode <= 3) {
        float tA = clamp(ubuf.progress, 0.0, 1.0);
        float sgn = ubuf.dir < 0.0 ? -1.0 : 1.0;
        vec2 halfA = vec2(85.0, 25.0) * (1.0 - 0.18 * tA);
        vec2 halfB = vec2(85.0, 25.0) * (0.86 + 0.14 * tA);
        float dA = sdRoundBox(p - vec2(sgn * tA * 54.0, 0.0), halfA, halfA.y);
        float dB = sdRoundBox(p - vec2(-sgn * (1.0 - tA) * 46.0, 0.0), halfB, halfB.y);
        float dTotal = smin(dA, dB, max(0.01, sin(tA * 3.14159265) * 16.0));
        if (mode == 1) { float m = 1.0 - smoothstep(-0.75, 0.75, dA); fragColor = vec4(1.0) * (m * ubuf.qt_Opacity); return; }
        if (mode == 3) { float m = 1.0 - smoothstep(-0.75, 0.75, dB); fragColor = vec4(1.0) * (m * ubuf.qt_Opacity); return; }
        if (mode == 2) {
            float m = 1.0 - smoothstep(-0.75, 0.75, dTotal);
            float a = (1.0 - smoothstep(0.0, 1.4, abs(dTotal + 0.65))) * mix(0.10, 0.34, 1.0 - uv.y) * m * ubuf.qt_Opacity;
            fragColor = vec4(vec3(a), a); return;
        }
        vec2 arcL = p - vec2(-(85.0 + 5.25) + 32.0, 0.0);
        vec2 arcR = p - vec2((85.0 + 5.25) - 32.0, 0.0);
        float dArcs = min(max(abs(length(arcL) - 32.0) - 1.6, arcL.x + 26.5), max(abs(length(arcR) - 32.0) - 1.6, -arcR.x + 26.5));
        float wB = clamp(smoothstep(dA + 8.0, dA - 8.0, dB) * 0.5 + tA * 0.5, 0.0, 1.0);
        float bodyM = 1.0 - smoothstep(-0.75, 0.75, dTotal);
        vec3 glass = evalCardGlass(uv, p, vec2(120.0, 30.0), mix(ubuf.colA_bg1, ubuf.colB_bg1, wB), mix(ubuf.colA_bg2, ubuf.colB_bg2, wB), mix(ubuf.colA_c1, ubuf.colB_c1, wB), mix(ubuf.colA_c2, ubuf.colB_c2, wB), dTotal);
        float arcA = (1.0 - smoothstep(-0.6, 0.6, dArcs)) * 0.38 * (1.0 - clamp(ubuf.progress * 1.6, 0.0, 1.0));
        float a = max(bodyM, arcA) * ubuf.qt_Opacity;
        fragColor = vec4(mix(vec3(0.68, 0.75, 0.88), glass, bodyM) * a, a);
        return;
    }

    if (mode == 4) {
        float outerPad = ubuf.colB_bg2.a;
        vec2 pFull = (uv - 0.5) * (sz + vec2(outerPad * 2.0));
        vec2 halfC = sz * 0.5;
        float dFinal = sdRoundBox(pFull, halfC, min(ubuf.progress, min(halfC.x, halfC.y)));
        float popT = ubuf.colB_bg1.a;
        if (outerPad > 0.5 && popT > 0.001) {
            float arcL = mix(0.0, 14.0, popT);
            vec2 cTL = vec2(-halfC.x + 18.0, -halfC.y + 18.0), cTR = vec2(halfC.x - 18.0, -halfC.y + 18.0);
            float dE = min(sdCapsule(pFull, cTL + vec2(-14.0, -2.0), cTL + vec2(-14.0 - arcL * 0.45, -8.0 - arcL * 0.45), mix(1.0, 2.3, popT)),
                           sdCapsule(pFull, cTR + vec2(14.0, -2.0), cTR + vec2(14.0 + arcL * 0.45, -8.0 - arcL * 0.45), mix(1.0, 2.3, popT)));
            dFinal = smin(dFinal, dE, 7.5 * popT);
        }
        float m = 1.0 - smoothstep(-0.75, 0.75, dFinal);
        if (m <= 0.001) { fragColor = vec4(0.0); return; }
        vec3 glass = evalCardGlass(uv, pFull, halfC, ubuf.colA_bg1, ubuf.colA_bg2, ubuf.colA_c1, ubuf.colA_c2, dFinal);
        float a = m * ubuf.qt_Opacity;
        fragColor = vec4(glass * a, a);
        return;
    }

    if (mode == 5) {
        float bt = ubuf.progress, ballM = ubuf.dir, cBall = clamp(ballM, 0.0, 1.0);
        float botW = max(30.0, 170.0 + (34.0 - 170.0) * ballM), botH = max(30.0, 50.0 + (34.0 - 50.0) * cBall);
        float dBot = sdRoundBox(p - vec2(0.0, 80.0), vec2(botW * 0.5, botH * 0.5), botH * 0.5);
        float em = bt <= 0.26 ? 0.0 : clamp((bt - 0.26) / 0.74, 0.0, 1.35);
        float sE = smoothstep(0.0, 1.0, em);
        float sW = mix(34.0, 282.0, sE), sH = mix(34.0, 94.0, sE), sCy = mix(80.0, -4.0, sE), sR = mix(17.0, 28.2, sE);
        float dSheet = sdIosSquircle(p - vec2(0.0, sCy), vec2(sW * 0.5, sH * 0.5), sR, 2.65);
        float dComb = em > 0.001 ? smin(dBot, dSheet, max(0.01, sin(clamp(em, 0.0, 1.0) * 3.14159265) * 18.0)) : dBot;
        bool topOnly = (ubuf.passMode > 5.1);
        float dRend = topOnly ? dSheet : dComb;
        float dArcs = 1000.0;
        if (em > 0.35) {
            float af = smoothstep(0.35, 0.95, em);
            float dOut = sdIosSquircle(p - vec2(0.0, sCy - 5.0 * af), vec2(sW * 0.5 + 3.0, sH * 0.5 + 3.0), sR + 3.0, 2.65);
            float dIn = sdIosSquircle(p - vec2(0.0, sCy - 5.0 * af), vec2(sW * 0.5 + 0.8, sH * 0.5 + 0.8), sR + 0.8, 2.65);
            dArcs = max(max(dOut, -dIn), max(p.y - (sCy - sH * 0.22), 38.0 - abs(p.x)));
        }
        float m = 1.0 - smoothstep(-0.75, 0.75, dRend);
        float arcM = (1.0 - smoothstep(-0.6, 0.6, dArcs)) * 0.42 * smoothstep(0.45, 1.0, em);
        float wS = topOnly ? 1.0 : smoothstep(dBot + 6.0, dBot - 6.0, dSheet);
        vec3 glass = evalCardGlass(uv, p - vec2(0.0, sCy), vec2(141.0, 47.0), mix(ubuf.colB_bg1, ubuf.colA_bg1, wS), mix(ubuf.colB_bg2, ubuf.colA_bg2, wS), mix(ubuf.colB_c1, ubuf.colA_c1, wS), mix(ubuf.colB_c2, ubuf.colA_c2, wS), dRend);
        float a = max(m, arcM) * ubuf.qt_Opacity;
        fragColor = vec4(mix(vec3(0.75, 0.82, 0.95), glass, m) * a, a);
        return;
    }

    if (mode == 6) {
        float rOut = min(sz.x, sz.y) * 0.5, dist = length(p), dOut = dist - rOut;
        float m = 1.0 - smoothstep(-0.75, 0.75, dOut);
        if (m <= 0.001) { fragColor = vec4(0.0); return; }
        vec2 scrUv = clamp((ubuf.bgRect.xy + uv * ubuf.bgRect.zw) / max(ubuf.screenSize, vec2(1.0)), vec2(0.002), vec2(0.998));
        vec3 base = texture(bgSource, scrUv).rgb;
        base = mix(base, blendLuminosity(base, vec3(0.411765)), 0.12);
        float plusLighter = mix(0.16, 0.28, clamp(ubuf.progress, 0.0, 1.0));
        base = clamp(base + vec3(plusLighter), 0.0, 1.0);
        float dShifted = length(p - vec2(0.0, 1.0)) - rOut;
        float innerShadow = smoothstep(-2.4, 1.8, dShifted);
        base = clamp(base + vec3(1.0) * innerShadow * 0.22, 0.0, 1.0);
        float topRim = clamp(0.5 - (p.y / max(rOut, 1.0)) * 0.65, 0.0, 1.0);
        base += vec3(1.0) * (1.0 - smoothstep(0.0, 1.1, abs(dOut + 0.55))) * mix(0.03, 0.15, topRim);
        float a = m * ubuf.qt_Opacity;
        fragColor = vec4(clamp(base, 0.0, 1.0) * a, a);
        return;
    }
    fragColor = vec4(0.0);
}
