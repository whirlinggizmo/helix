// A surface shader of Gyre's tests that leaves its vertices where they are and its pixels drawn: the surface in each model's color.
instance uniform vec3 tint;

void surface(inout Surface s) {
    s.albedo *= tint;
}
