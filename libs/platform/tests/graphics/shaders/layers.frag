#version 450
// Four columns, each a layer of the array: its top level over the top half, its second level over the next quarter, its last (3) below.
layout(location = 0) in vec2 v_uv;
layout(binding = 0) uniform sampler2DArray layers;
layout(location = 0) out vec4 result;
void main() {
    float column = v_uv.x * 4.0, level = v_uv.y < 0.5 ? 0.0 : v_uv.y < 0.75 ? 1.0 : 3.0;
    result = textureLod(layers, vec3(fract(column), fract(v_uv.y * 2.0), floor(column)), level);
}
