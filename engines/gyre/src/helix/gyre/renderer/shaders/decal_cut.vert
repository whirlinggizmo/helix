#version 330
// Gyre's decals at DecalQuality.Simple: the triangles cut from the surfaces under a decal (DecalCuts), in the world, with the picture's texture
// coordinates and how much of the decal shows on a surface so steep.
in vec3 vertexPosition;
in vec2 vertexTexCoord;
in float vertexCover;
out vec2 fragTexCoord;
out float fragCover;
uniform mat4 viewProjection;
void main() {
    fragTexCoord = vertexTexCoord;
    fragCover = vertexCover;
    gl_Position = viewProjection * vec4(vertexPosition, 1.0);
}
