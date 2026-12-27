#version 330
// Gyre's trails: the ribbon's color, without the lights.
in vec4 fragColor;
out vec4 finalColor;
// x: 1 for an opaque trail, whose alpha is written as 1.
uniform vec4 trailKind;
void main() {
    finalColor = vec4(fragColor.rgb, max(fragColor.a, trailKind.x));
}
