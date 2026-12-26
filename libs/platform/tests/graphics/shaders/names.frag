#version 450
// Textures, a block, its members, a struct's fields and a varying, each named as one of GLSL's functions, but one texture (image). A
// program's textures, blocks and members are looked up by these names.
layout(location = 0) in vec2 dot;
struct Part { vec3 floor; float sign; };
layout(binding = 0) uniform distance { float length; vec4 mix; Part cross[2]; };
layout(binding = 0) uniform sampler2D image;
layout(binding = 1) uniform sampler2D noise;
layout(location = 0) out vec4 result;
void main() {
    vec4 _noise = texture(image, dot);
    result = vec4(texture(noise, dot).g * length, mix.g, cross[1].sign, cross[0].floor.b) * _noise.r;
}
