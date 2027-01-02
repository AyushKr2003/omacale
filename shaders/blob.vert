#version 440
// SPDX-License-Identifier: GPL-3.0-or-later
// Keeps blob.frag to the pixels that need it: it is too slow for an
// integrated GPU to run on all of a 4K screen, most of which is empty or
// deep inside a drawer. A grid vertex with nothing near it collapses, and the
// cells round it, now without area, are never shaded; cells whose vertices
// are all `solid` take the plain fill.

layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 qt_TexCoord0;
layout(location = 1) out float solid;

// The same block as blob.frag.
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;         // item size in px
    float smoothing;  // blend radius (Caelestia border.smoothing)
    float holeRadius; // inner frame rounding (border.rounding); < 0: no frame
    vec4 hole;        // inner hole: x, y, w, h
    vec4 color;
    vec4 r0;          // rects: x, y, w, h (w or h <= 0.5 disables)
    vec4 r1;
    vec4 r2;
    vec4 r3;
    vec4 r4;
    vec4 r5;
    vec4 r6;
    vec4 r7;
    vec4 r8;
    vec4 r9;
    vec4 r10;
    vec4 r11;
    vec4 c0;          // per-corner radii: tr, br, bl, tl
    vec4 c1;
    vec4 c2;
    vec4 c3;
    vec4 c4;
    vec4 c5;
    vec4 c6;
    vec4 c7;
    vec4 c8;
    vec4 c9;
    vec4 c10;
    vec4 c11;
    vec4 d0;          // deformation: m00, m01, m11 (symmetric 2x2), extra blend (liquid neck)
    vec4 d1;
    vec4 d2;
    vec4 d3;
    vec4 d4;
    vec4 d5;
    vec4 d6;
    vec4 d7;
    vec4 d8;
    vec4 d9;
    vec4 d10;
    vec4 d11;
    float excl56;     // > 0.5: r5 and r6 don't blend (Caelestia BlobRect.exclude)
    float excl18;     // > 0.5: r1 and r8 don't blend
    vec4 b0;          // liquid bumps: centre x, y, radius x, y (r <= 0.3 disables)
    vec4 b1;
    vec4 b2;
    vec4 b3;
    vec4 bk;          // each bump's blend
    vec4 glassA;      // glass: on (> 0), body opacity, smoke, milk
    vec4 glassB;      // edge light, shadow alpha, shadow reach (px), light follows the pointer (> 0.5)
    vec2 pointer;     // the pointer, in px
    vec4 glassC;      // lens on (> 0.5), bevel (px), refraction (thickness), dispersion
    vec4 glassD;      // lens: frost (0 clear .. 1), gleam, reflection, dome (magnification)
    vec4 m0;          // each rect's motion energy (0..1): r0..r3
    vec4 m1;          // r4..r7
    vec4 m2;          // r8..r11
};

const vec2 GRID = vec2(192.0, 108.0); // BlobSurface's GridMesh

// As in blob.frag.
const int PANEL_COUNT = 12;

vec4 rectAt(int i) {
    if (i == 0) return r0;
    if (i == 1) return r1;
    if (i == 2) return r2;
    if (i == 3) return r3;
    if (i == 4) return r4;
    if (i == 5) return r5;
    if (i == 6) return r6;
    if (i == 7) return r7;
    if (i == 8) return r8;
    if (i == 9) return r9;
    if (i == 10) return r10;
    return r11;
}

vec4 radiiAt(int i) {
    if (i == 0) return c0;
    if (i == 1) return c1;
    if (i == 2) return c2;
    if (i == 3) return c3;
    if (i == 4) return c4;
    if (i == 5) return c5;
    if (i == 6) return c6;
    if (i == 7) return c7;
    if (i == 8) return c8;
    if (i == 9) return c9;
    if (i == 10) return c10;
    return c11;
}

// An unset deformation (all zero) is the identity.
vec3 deformAt(int i) {
    vec4 d = d11;
    if (i == 0) d = d0;
    else if (i == 1) d = d1;
    else if (i == 2) d = d2;
    else if (i == 3) d = d3;
    else if (i == 4) d = d4;
    else if (i == 5) d = d5;
    else if (i == 6) d = d6;
    else if (i == 7) d = d7;
    else if (i == 8) d = d8;
    else if (i == 9) d = d9;
    else if (i == 10) d = d10;
    if (d.x == 0.0 && d.z == 0.0) return vec3(1.0, 0.0, 1.0);
    return d.xyz;
}

float neckAt(int i) {
    if (i == 0) return d0.w;
    if (i == 1) return d1.w;
    if (i == 2) return d2.w;
    if (i == 3) return d3.w;
    if (i == 4) return d4.w;
    if (i == 5) return d5.w;
    if (i == 6) return d6.w;
    if (i == 7) return d7.w;
    if (i == 8) return d8.w;
    if (i == 9) return d9.w;
    if (i == 10) return d10.w;
    return d11.w;
}

// Nothing drawn within a cell of p. One shape alone reaches no further than
// its edge (fw <= 8px); fillets need two within smoothing + max neck.
// Each rect's distance is scaled by its deformation's eigenvalue ratio.
bool empty(vec2 p) {
    if (glassA.x > 0.0) return false; // its shadow reaches further
    if (max(max(b0.z, b1.z), max(b2.z, b3.z)) > 0.3) return false;
    float cell = length(res / GRID);
    float neck = 0.0;
    for (int i = 0; i < PANEL_COUNT; i++) neck = max(neck, neckAt(i));
    float k = smoothing + neck;
    int near = 0;
    if (holeRadius >= 0.0) {
        vec2 hs = hole.zw * 0.5;
        float r = min(holeRadius, min(hs.x, hs.y));
        vec2 q = abs(p - hole.xy - hs) - hs + r;
        float inward = r - length(max(q, vec2(0.0))) - min(max(q.x, q.y), 0.0);
        if (inward < 8.0 + cell) return false;
        if (inward < k + cell) near++;
    }
    for (int i = 0; i < PANEL_COUNT; i++) {
        vec4 r = rectAt(i);
        if (r.z <= 0.5 || r.w <= 0.5) continue;
        vec3 m = deformAt(i);
        float halfTr = 0.5 * (m.x + m.z);
        float halfDiff = 0.5 * (m.x - m.z);
        float eigR = sqrt(halfDiff * halfDiff + m.y * m.y);
        float minEig = halfTr - eigR;
        float maxEig = halfTr + eigR;
        float det = m.x * m.z - m.y * m.y;
        if (det <= 1e-6 || minEig <= 0.01) return false;
        float scale = max(maxEig / minEig, 1.0);
        vec2 hs = r.zw * 0.5;
        vec2 q = abs(p - r.xy - hs) - vec2(abs(m.x) * hs.x + abs(m.y) * hs.y, abs(m.y) * hs.x + abs(m.z) * hs.y);
        float d = max(q.x, q.y);
        if (d < 8.0 * scale + cell) return false;
        if (d < k * scale + cell) near++;
    }
    return near < 2;
}

// Everything within a cell of p has merged < -8 (past the clamped fwidth) inside one rect.
bool inside(vec2 p) {
    if (glassA.x > 0.0) return false;
    float cell = length(res / GRID);
    for (int i = 0; i < PANEL_COUNT; i++) {
        vec4 r = rectAt(i);
        if (r.z <= 0.5 || r.w <= 0.5) continue;
        vec3 m = deformAt(i);
        float halfTr = 0.5 * (m.x + m.z);
        float halfDiff = 0.5 * (m.x - m.z);
        float minEig = halfTr - sqrt(halfDiff * halfDiff + m.y * m.y);
        float det = m.x * m.z - m.y * m.y;
        if (det <= 1e-6 || minEig <= 0.01) continue;
        vec2 hs = r.zw * 0.5;
        vec2 v = p - r.xy - hs;
        vec2 u = vec2(m.z * v.x - m.y * v.y, m.x * v.y - m.y * v.x) / det;
        vec4 rs = radiiAt(i);
        vec2 c = u.x > 0.0 ? rs.xy : rs.wz;
        float rad = u.y > 0.0 ? c.y : c.x;
        vec2 q = abs(u) - hs + rad;
        if ((min(max(q.x, q.y), 0.0) + length(max(q, vec2(0.0))) - rad) * minEig < -8.0 - cell) return true;
    }
    return false;
}

void main() {
    vec2 p = qt_MultiTexCoord0 * res;
    qt_TexCoord0 = qt_MultiTexCoord0;
    solid = inside(p) ? 1.0 : 0.0;
    // Put empty vertices beyond the far plane. The all-zero homogeneous
    // position can leave stripes at the moving drawer edge on Mesa.
    gl_Position = empty(p) ? vec4(0.0, 0.0, 1.0, 0.0) : qt_Matrix * qt_Vertex;
}
