#version 330
// Gyre's unlit skinned surfaces: unlit.vert's vertex moved by its bones first (skinning.glsl), in the model's space, then placed by
// its instance and the camera.
#include "color.glsl"
#include "instancing.glsl"
#include "skinning.glsl"
in vec3 vertexPosition;
in vec2 vertexTexCoord;
in vec4 vertexColor;
out vec2 fragTexCoord;
out vec4 fragColor;
uniform mat4 viewProjection;
void main() {
    fragTexCoord = vertexTexCoord;
    fragColor = vertexColor * vec4(gyreDecodeSrgb(instanceTint.rgb), instanceTint.a);
    gl_Position = viewProjection * vec4(gyreInstancePosition((gyreSkin() * vec4(vertexPosition, 1.0)).xyz), 1.0);
}
