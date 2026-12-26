#version 450
// texture.vert, its texture coordinate named as one of GLSL's functions on both sides.
layout(location = 0) in vec2 position;
layout(location = 1) in vec2 step;
layout(binding = 0) uniform clip { vec4 scale; };
layout(location = 0) out vec2 dot;
void main() {
    gl_Position = vec4(position * scale.xy, 0.0, 1.0);
    dot = step;
}
