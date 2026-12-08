#version 330
// Gyre's shadow casters: a mesh drawn as instances (instancing.glsl) into a shadow map's layer, placed in the world by its instance,
// then by viewProjection, the layer's view and projection. Only its depth is written (caster.frag).
#include "instancing.glsl"
in vec3 vertexPosition;
uniform mat4 viewProjection;
void main() {
    gl_Position = viewProjection * vec4(gyreInstancePosition(vertexPosition), 1.0);
}
