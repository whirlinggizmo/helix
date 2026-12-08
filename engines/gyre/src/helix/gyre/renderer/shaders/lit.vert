#version 330
// Gyre's lit surfaces: a mesh drawn as instances (instancing.glsl). The vertex is placed in the world by its instance, then in the view
// by viewProjection, the camera's view and projection; its normal is turned into the world, and its color, linear, multiplied by the
// instance's tint decoded from sRGB.
#include "color.glsl"
#include "instancing.glsl"
in vec3 vertexPosition;
in vec3 vertexNormal;
in vec2 vertexTexCoord;
in vec4 vertexColor;
out vec3 fragPosition;
out vec3 fragNormal;
out vec2 fragTexCoord;
out vec4 fragColor;
uniform mat4 viewProjection;
void main() {
    vec3 world = gyreInstancePosition(vertexPosition);
    fragPosition = world;
    fragNormal = gyreInstanceNormal(vertexNormal);
    fragTexCoord = vertexTexCoord;
    fragColor = vertexColor * vec4(gyreDecodeSrgb(instanceTint.rgb), instanceTint.a);
    gl_Position = viewProjection * vec4(world, 1.0);
}
