#version 330
// Gyre's unlit surfaces: a mesh drawn as instances (instancing.glsl). The vertex is placed in the world by its instance, then in the
// view by viewProjection, the camera's view and projection; its color, linear, is multiplied by the instance's tint decoded from sRGB.
#include "color.glsl"
#include "instancing.glsl"
in vec3 vertexPosition;
in vec2 vertexTexCoord;
in vec4 vertexColor;
out vec2 fragTexCoord;
out vec4 fragColor;
uniform mat4 viewProjection;
void main() {
    fragTexCoord = vertexTexCoord;
    fragColor = vertexColor * vec4(gyreDecodeSrgb(instanceTint.rgb), instanceTint.a);
    gl_Position = viewProjection * vec4(gyreInstancePosition(vertexPosition), 1.0);
}
