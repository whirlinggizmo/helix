#version 330
// Gyre's trails: the ribbon's color, without the lights.
in vec4 fragColor;
out vec4 finalColor;
void main() {
    finalColor = fragColor;
}
