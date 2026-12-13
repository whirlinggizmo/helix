// A surface shader whose instance uniforms hold five floats, one more than a record carries.
instance uniform vec4 paint;
instance uniform float flash;

void surface(inout Surface s) {
    s.albedo = mix(s.albedo, paint.rgb, flash);
}
