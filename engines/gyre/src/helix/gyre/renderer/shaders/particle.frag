#version 330
// Gyre's particles: a soft round dot of the particle's color, its alpha falling smoothly over the outer half of its radius, or a
// picture of the emitter's texture times the color. Drawn opaque, either covers the whole square.
in vec2 fragDot;
in vec2 fragTexCoord;
in vec4 fragColor;
out vec4 finalColor;
uniform sampler2D particleTexture;
// x: 0 for a dot, 1 for a picture, 2 for one whose load failed; y: 1 for opaque particles, whose alpha is written as 1.
uniform vec4 particleKind;
void main() {
    vec4 texel = texture(particleTexture, fragTexCoord);
    if (particleKind.x > 1.5)
        texel = vec4(1.0, 0.0, 1.0, 1.0);
    else if (particleKind.x < 0.5)
        texel = vec4(fragColor.rgb, fragColor.a * smoothstep(0.0, 0.5, 1.0 - length(fragDot)));
    else
        texel *= fragColor;
    finalColor = vec4(texel.rgb, max(texel.a, particleKind.y));
}
