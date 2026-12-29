#version 330
// Gyre's image of a model in the UI copied as it is, with its alpha.
in vec2 fragTexCoord;
out vec4 finalColor;
uniform sampler2D sceneImage;
void main() {
    finalColor = texture(sceneImage, fragTexCoord);
}
