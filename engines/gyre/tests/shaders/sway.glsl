// A surface shader of Gyre's tests: each vertex lifted by its own value over time, and the surface darkened.
uniform float lift;

void vertex(inout vec3 position, inout vec3 normal) {
    position.y += lift * sin(gyre_time());
}

void surface(inout Surface s) {
    s.albedo *= 0.5;
}
