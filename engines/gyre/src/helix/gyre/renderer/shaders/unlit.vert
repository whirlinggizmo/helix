#version 330
// Gyre's unlit surfaces: a mesh drawn as instances, each instance a record of its world matrix's top three rows, its tint and its
// first bone (56 bytes). The vertex is placed in the world by the rows, then in the view by viewProjection, the camera's view
// and projection.
in vec3 vertexPosition;
in vec2 vertexTexCoord;
in vec4 vertexColor;
in vec4 instanceRow0;
in vec4 instanceRow1;
in vec4 instanceRow2;
in vec4 instanceTint;
out vec2 fragTexCoord;
out vec4 fragColor;
uniform mat4 viewProjection;
void main() {
    vec4 position = vec4(vertexPosition, 1.0);
    vec3 world = vec3(dot(instanceRow0, position), dot(instanceRow1, position), dot(instanceRow2, position));
    fragTexCoord = vertexTexCoord;
    fragColor = vertexColor * instanceTint;
    gl_Position = viewProjection * vec4(world, 1.0);
}
