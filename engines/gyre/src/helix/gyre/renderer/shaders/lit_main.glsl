// Gyre's lit surfaces' fragment stage, for lit.frag and lit_shadowed.frag: the texel decoded from sRGB, times the vertex's color with
// the tint and the material's color (surfaceColor, linear), shaded by pbr.glsl with the material's metallic and rough values
// (surfaceMaterial's x and y) and its emission (surfaceEmissive, linear). Its alpha is the texel's times the vertex's, the tint's and
// the material's, which an opaque pipeline ignores. A mesh without normals is lit by its triangles' flat normals.
#include "pbr.glsl"
in vec3 fragPosition;
in vec3 fragNormal;
in vec2 fragTexCoord;
in vec4 fragColor;
out vec4 finalColor;
uniform sampler2D surfaceTexture;
uniform vec4 surfaceColor;
uniform vec4 surfaceEmissive;
uniform vec4 surfaceMaterial;
void main() {
    vec4 texel = texture(surfaceTexture, fragTexCoord);
    vec3 base = gyreDecodeSrgb(texel.rgb) * fragColor.rgb * surfaceColor.rgb;
    vec3 n = fragNormal;
    if (dot(n, n) < 1e-12)
        n = cross(dFdx(fragPosition), dFdy(fragPosition));
    n = normalize(n);
    finalColor = vec4(gyreShade(base, surfaceMaterial.x, surfaceMaterial.y, surfaceEmissive.rgb, fragPosition, n), texel.a * fragColor.a * surfaceColor.a);
}
