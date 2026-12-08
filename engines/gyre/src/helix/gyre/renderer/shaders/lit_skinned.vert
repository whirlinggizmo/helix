#version 330
// Gyre's lit skinned surfaces: lit.vert's vertex moved by its bones first (skinning.glsl), in the model's space, then placed by its
// instance and the camera.
#include "color.glsl"
#include "instancing.glsl"
#include "skinning.glsl"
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
    mat4 skin = gyreSkin();
    vec3 world = gyreInstancePosition((skin * vec4(vertexPosition, 1.0)).xyz);
    fragPosition = world;
    fragNormal = gyreInstanceNormal(gyreSkinNormal(skin, vertexNormal));
    fragTexCoord = vertexTexCoord;
    fragColor = vertexColor * vec4(gyreDecodeSrgb(instanceTint.rgb), instanceTint.a);
    gl_Position = viewProjection * vec4(world, 1.0);
}
