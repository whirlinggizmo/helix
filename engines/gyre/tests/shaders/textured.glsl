// A surface shader with two textures of its own: a color multiplied by one, and cut where another's red is dark, in its shadow too.
uniform sampler2D paint;
uniform sampler2D holes;
uniform float cut;

void surface(inout Surface s) {
    s.albedo *= texture(paint, s.uv).rgb * float(textureSize(paint, 0).x > 0);
    if (textureLod(holes, s.uv, 0.0).r < cut)
        discard;
}
