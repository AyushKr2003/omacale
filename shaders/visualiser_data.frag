#version 440
// The bars' data as the fork's visualiser shaders read it: a strip one pixel
// high with a pixel per bar, its height in 16 bits (red, green), its held peak
// (blue) and its onset spark (alpha), as VisualiserView::rebuildDataImage packs
// them. QML has no image to fill, so this draws the strip from uniforms; it
// runs for one row of pixels, and the big quad only reads a texture.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float count;
    mat4 v0; mat4 v1; mat4 v2; mat4 v3; mat4 v4; mat4 v5; mat4 v6; mat4 v7;
    mat4 p0; mat4 p1; mat4 p2; mat4 p3; mat4 p4; mat4 p5; mat4 p6; mat4 p7;
    mat4 s0; mat4 s1; mat4 s2; mat4 s3; mat4 s4; mat4 s5; mat4 s6; mat4 s7;
};

// Qt.matrix4x4 is filled by rows, GLSL is read by columns.
float at(mat4 m, int k) { int r = k / 4; return m[k - r * 4][r]; }

void main() {
    int i = int(clamp(floor(qt_TexCoord0.x * count), 0.0, count - 1.0));
    int b = i / 16, k = i - b * 16;
    float v, p, s;
    if (b == 0) { v = at(v0, k); p = at(p0, k); s = at(s0, k); }
    else if (b == 1) { v = at(v1, k); p = at(p1, k); s = at(s1, k); }
    else if (b == 2) { v = at(v2, k); p = at(p2, k); s = at(s2, k); }
    else if (b == 3) { v = at(v3, k); p = at(p3, k); s = at(s3, k); }
    else if (b == 4) { v = at(v4, k); p = at(p4, k); s = at(s4, k); }
    else if (b == 5) { v = at(v5, k); p = at(p5, k); s = at(s5, k); }
    else if (b == 6) { v = at(v6, k); p = at(p6, k); s = at(s6, k); }
    else { v = at(v7, k); p = at(p7, k); s = at(s7, k); }
    float q = floor(clamp(v, 0.0, 1.0) * 65025.0 + 0.5);
    fragColor = vec4(floor(q / 256.0) / 255.0, mod(q, 256.0) / 255.0, clamp(p, 0.0, 1.0), clamp(s, 0.0, 1.0));
}
