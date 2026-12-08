// Gyre's surfaces example: holes cut through the surface where a pattern of cells in the model's space falls below amount, and the
// cut's edge glowing in edgeColor. A discard cuts the shadow too.
uniform float amount;
uniform vec4 edgeColor;

// A value from 0 to 1 for each cell of a quarter unit, the same at every point of the cell.
float cellValue(vec3 p) {
    vec3 cell = floor(p * 4.0 + 0.001);
    return fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void surface(inout Surface s) {
    float value = cellValue(s.modelPosition);
    if (value < amount)
        discard;
    if (value < amount + 0.1)
        s.emissive += edgeColor.rgb;
}
