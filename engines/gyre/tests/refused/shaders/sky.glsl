// A surface shader with a texture that isn't a sampler2D.
uniform samplerCube sky;

void surface(inout Surface s) {
    s.emissive += texture(sky, s.normal).rgb;
}
