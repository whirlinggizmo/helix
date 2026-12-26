// A surface shader that reads a texture in its vertex function, which the fragment stage alone has.
uniform sampler2D noise;

void vertex(inout vec3 position, inout vec3 normal) {
    position += normal * texture(noise, position.xz).r;
}

void surface(inout Surface s) {
    s.albedo *= texture(noise, s.uv).rgb;
}
