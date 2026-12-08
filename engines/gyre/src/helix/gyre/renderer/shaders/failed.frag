#version 330
// Gyre's surfaces whose texture failed to load: the texel alone, opaque, which is the magenta texel the models' pass binds, without
// the lights, the material's color, the vertices' colors or the tint, so the failure stands out.
in vec2 fragTexCoord;
in vec4 fragColor;
out vec4 finalColor;
uniform sampler2D surfaceTexture;
void main() {
    finalColor = vec4(texture(surfaceTexture, fragTexCoord).rgb, 1.0);
}
