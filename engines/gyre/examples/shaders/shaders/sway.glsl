// Gyre's surfaces example: each vertex swayed along x by the wind over time, more the higher it is, as reeds bend at their tops, by
// a strength each model sets for itself (Model3d.setFloat) or takes from its material.
instance uniform float strength;

void vertex(inout vec3 position, inout vec3 normal) {
    float height = max(position.y, 0.0);
    position.x += sin(gyre_time() * 2.0 + position.z) * strength * height * height;
}

void surface(inout Surface s) {}
