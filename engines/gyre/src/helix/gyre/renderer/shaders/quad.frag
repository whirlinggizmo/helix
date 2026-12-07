#version 330
// Gyre's quad batch: the texture's texel multiplied by the quad's color.
in vec2 fragTexCoord;
in vec4 fragColor;
out vec4 finalColor;
uniform sampler2D quadTexture;
void main() {
    finalColor = texture(quadTexture, fragTexCoord) * fragColor;
}
