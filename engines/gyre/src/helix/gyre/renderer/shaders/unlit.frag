#version 330
// Gyre's unlit surfaces: the texel decoded from sRGB, times the vertex's color with the tint and the material's color (surfaceColor,
// linear), encoded back to sRGB. Its alpha is the texel's times the vertex's, the tint's and the material's, which an opaque pipeline
// ignores. A white texel of a white vertex is drawn at the material's color.
#include "color.glsl"
#include "output.glsl"
in vec2 fragTexCoord;
in vec4 fragColor;
out vec4 finalColor;
uniform sampler2D surfaceTexture;
uniform vec4 surfaceColor;
void main() {
    vec4 texel = texture(surfaceTexture, fragTexCoord);
    vec3 color = gyreDecodeSrgb(texel.rgb) * fragColor.rgb * surfaceColor.rgb;
    finalColor = gyreWrite(gyreEncodeSrgb(clamp(color, 0.0, 1.0)), color, texel.a * fragColor.a * surfaceColor.a);
}
