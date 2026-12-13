// Gyre's surfaces example: bands of the surface painted in paint, a color each model sets for itself (Model3d.setColor) or takes
// from its material, stripes bands a unit up the model.
instance uniform vec4 paint;
uniform float stripes;

void surface(inout Surface s) {
    float band = step(0.5, fract(s.modelPosition.y * stripes));
    s.albedo = mix(s.albedo, paint.rgb, band);
}
