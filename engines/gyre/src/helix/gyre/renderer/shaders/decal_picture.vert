#version 330
// Gyre's decals' pictures copied into a level of a layer of their texture array (DecalPictures): one triangle over the whole level, its
// corners in clip space.
in vec2 vertexPosition;
out vec2 fragTexCoord;
// The scale of clip space the platform writes, which orients a draw into an image (ClipFlip.ClipScale).
uniform vec4 clipScale;
void main() {
    fragTexCoord = vec2(vertexPosition.x * 0.5 + 0.5, 0.5 - vertexPosition.y * 0.5);
    gl_Position = vec4(vertexPosition, 0.0, 1.0) * clipScale;
}
