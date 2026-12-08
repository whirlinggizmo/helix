#version 330
// Gyre's unlit surfaces: the texture's texel multiplied by the vertex's color, the instance's tint and the material's color, opaque.
in vec2 fragTexCoord;
in vec4 fragColor;
out vec4 finalColor;
uniform sampler2D surfaceTexture;
uniform vec4 surfaceColor;
void main() {
    vec4 color = texture(surfaceTexture, fragTexCoord) * fragColor * surfaceColor;
    finalColor = vec4(color.rgb, 1.0);
}
