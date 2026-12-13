// A surface shader of Gyre's tests: the surface's emission raised by each model's values and the material's own, and cut where it is
// see-through.
instance uniform float flash;
instance uniform vec3 tone;
uniform vec3 shift;
uniform vec4 glow;

void surface(inout Surface s) {
    s.emissive += vec3(flash) + tone + shift + glow.rgb;
    if (s.alpha < 0.01)
        discard;
}
