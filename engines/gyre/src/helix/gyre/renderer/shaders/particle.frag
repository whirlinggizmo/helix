#version 330
// Gyre's particles: a soft round dot of the particle's color, its alpha falling smoothly over the outer half of its radius. Drawn
// opaque, the color covers the whole square.
in vec2 fragDot;
in vec4 fragColor;
out vec4 finalColor;
void main() {
    finalColor = vec4(fragColor.rgb, fragColor.a * smoothstep(0.0, 0.5, 1.0 - length(fragDot)));
}
