#version 330
// Gyre's scene image drawn over the whole view, as it is.
in vec2 fragTexCoord;
out vec4 finalColor;
uniform sampler2D sceneImage;
void main() {
    finalColor = vec4(texture(sceneImage, fragTexCoord).rgb, 1.0);
}
