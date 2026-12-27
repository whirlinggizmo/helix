#version 330
// Gyre's outlines, first: a surface's shape drawn into the mask, in its model's outline color with an alpha of 1, or clear for one that isn't
// outlined and covers what is behind it.
out vec4 finalColor;
uniform vec4 gyreMask;
void main() {
    finalColor = gyreMask;
}
