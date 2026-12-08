#version 330
// Gyre's unlit surfaces: the texel decoded from sRGB, times the vertex's color with the tint and the material's color (surfaceColor,
// linear), encoded back to sRGB, opaque. A white texel of a white vertex is drawn at the material's color.
#include "color.glsl"
in vec2 fragTexCoord;
in vec4 fragColor;
out vec4 finalColor;
uniform sampler2D surfaceTexture;
uniform vec4 surfaceColor;
void main() {
    vec3 color = gyreDecodeSrgb(texture(surfaceTexture, fragTexCoord).rgb) * fragColor.rgb * surfaceColor.rgb;
    finalColor = vec4(gyreEncodeSrgb(clamp(color, 0.0, 1.0)), 1.0);
}
