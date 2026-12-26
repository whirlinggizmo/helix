#version 330
// Gyre's scene image drawn over the whole view: one triangle, its corners in clip space. An image's rows are stored from the top.
in vec2 vertexPosition;
out vec2 fragTexCoord;
// The scale of clip space the platform writes, which orients a draw into an image (ClipFlip.ClipScale).
uniform vec4 clipScale;
void main() {
    fragTexCoord = vec2(vertexPosition.x * 0.5 + 0.5, 0.5 - vertexPosition.y * 0.5);
    gl_Position = vec4(vertexPosition, 0.0, 1.0) * clipScale;
}
