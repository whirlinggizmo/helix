#version 330
// Gyre's outlines, last: the line around the shapes in the mask, drawn over a rectangle of the view. A pixel outside a shape has the color of the
// nearest one, as covered as that one is a line's width away. The mask's colors are multiplied by how much of a pixel a shape covers, as its samples
// are averaged.
in vec2 fragTexCoord;
out vec4 finalColor;
uniform sampler2D outlineMask;
// The rectangle drawn, as a share of the mask: its left and top, its width and height.
uniform vec4 outlineRectangle;
// xy: a pixel, as a share of the mask; z: the line's width, in pixels; w: the alpha of the line.
uniform vec4 outlineLine;
const int TURNS = 24;
void main() {
    vec2 at = outlineRectangle.xy + fragTexCoord * outlineRectangle.zw;
    float inside = textureLod(outlineMask, at, 0.0).a, covered = 0.0;
    vec4 color = vec4(0.0);
    int rings = int(ceil(outlineLine.z));
    for (int ring = 1; ring <= rings; ring++) {
        float far = min(float(ring), outlineLine.z);
        for (int turn = 0; turn < TURNS; turn++) {
            float angle = float(turn) * (6.28318531 / float(TURNS));
            vec4 near = textureLod(outlineMask, at + vec2(cos(angle), sin(angle)) * far * outlineLine.xy, 0.0);
            covered = max(covered, near.a);
            color += near;
        }
    }
    finalColor = color.a > 0.0 ? vec4(color.rgb / color.a, covered * (1.0 - inside) * outlineLine.w) : vec4(0.0);
}
