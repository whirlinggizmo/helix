#version 330
// Gyre's quad batch for a distance-field font's glyphs: the texel's alpha is a signed distance, 0.5 on the outline, drawn as an edge a
// pixel wide at any size, multiplied by the quad's color.
in vec2 fragTexCoord;
in vec4 fragColor;
out vec4 finalColor;
uniform sampler2D quadTexture;
void main() {
    vec4 t = texture(quadTexture, fragTexCoord);
    float w = max(fwidth(t.a), 1.0 / 255.0) * 0.5;
    t.a = smoothstep(0.5 - w, 0.5 + w, t.a);
    finalColor = t * fragColor;
}
