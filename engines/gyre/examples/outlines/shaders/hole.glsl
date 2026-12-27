// Gyre's outlines example: a round hole through the surface, a radius around the middle of its texture coordinates.
uniform float radius;

void surface(inout Surface s) {
    if (distance(s.uv, vec2(0.5)) < radius)
        discard;
}
