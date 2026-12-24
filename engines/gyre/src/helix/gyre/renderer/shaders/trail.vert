#version 330
// Gyre's trails: a ribbon's triangles in the world, each corner's color as it is drawn.
in vec3 vertexPosition;
in vec4 vertexColor;
out vec4 fragColor;
uniform mat4 viewProjection;
void main() {
    fragColor = vertexColor;
    gl_Position = viewProjection * vec4(vertexPosition, 1.0);
}
