#version 330
// Gyre's depth clear between two layers: one triangle over the viewport at the far plane, its corners in clip space, which the
// pipeline writes into the depth with its colors masked (depth_clear.frag).
in vec2 vertexPosition;
void main() {
    gl_Position = vec4(vertexPosition, 1.0, 1.0);
}
