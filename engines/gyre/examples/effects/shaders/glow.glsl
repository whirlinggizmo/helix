// Gyre's effects example: a surface that emits its own color, brightness times as bright as white.
uniform float brightness;

void surface(inout Surface s) {
    s.emissive += s.albedo * brightness;
}
