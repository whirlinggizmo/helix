// A surface shader of Gyre's tests: the surface's emission raised by its own values, and cut where it is see-through.
uniform float flash;
uniform vec3 shift;
uniform vec4 glow;

void surface(inout Surface s) {
    s.emissive += vec3(flash) + shift + glow.rgb;
    if (s.alpha < 0.01)
        discard;
}
