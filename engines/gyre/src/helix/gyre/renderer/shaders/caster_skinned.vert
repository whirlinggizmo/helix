#version 330
// Gyre's skinned shadow casters: caster.vert's vertex moved by its bones first (skinning.glsl), in the model's space, then placed by
// its instance and the layer's view and projection.
#include "instancing.glsl"
#include "skinning.glsl"
in vec3 vertexPosition;
uniform mat4 viewProjection;
void main() {
    vec3 skinned = (gyreSkin() * vec4(vertexPosition, 1.0)).xyz;
    gl_Position = viewProjection * vec4(gyreInstancePosition(skinned), 1.0);
}
