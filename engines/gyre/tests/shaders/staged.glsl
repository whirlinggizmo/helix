// A surface shader of Gyre's tests whose lines the stages' and the programs' defines select.
#ifdef HELIX_FRAGMENT
uniform float inFragment;
#endif
#ifdef HELIX_VERTEX
uniform float inVertex;
#endif
#ifdef GYRE_LIT
uniform float whenLit;
#endif
#ifdef GYRE_SKINNED
uniform float whenSkinned;
#endif
#ifdef GYRE_SHADOW_PASS
uniform float whenCast;
#endif
#ifdef GYRE_RECEIVES_SHADOWS
uniform float whenReceiving;
#endif

void surface(inout Surface s) {
#ifdef HELIX_FRAGMENT
    s.emissive += vec3(inFragment);
#endif
#ifdef GYRE_LIT
    s.emissive.r += whenLit;
#endif
#ifdef GYRE_SKINNED
    s.emissive.g += whenSkinned;
#endif
#ifdef GYRE_RECEIVES_SHADOWS
    s.emissive.b += whenReceiving;
#endif
#ifdef GYRE_SHADOW_PASS
    if (whenCast > 0.5)
        discard;
#endif
}

#ifdef HELIX_VERTEX
void vertex(inout vec3 position, inout vec3 normal) {
    position.y += inVertex;
}
#endif
