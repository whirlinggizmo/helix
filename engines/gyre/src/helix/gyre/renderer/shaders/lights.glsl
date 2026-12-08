// Gyre's lights, for a fragment stage, cribbed from helix-raylib's lights.glsl: a draw's lights, up to 8, the scene's hemisphere lights
// summed, and the camera's position, written by the models' pass.
//
// Each light is four vectors: lightPositions[i] its place in the world and its range (w, 0 for a directional light),
// lightDirections[i] the direction it shines and its kind (w: 0 directional, 1 point, 2 spot), lightColors[i] its color in linear
// light times its intensity, and lightCones[i] a spot light's inner and outer cosines (x and y) and its shadows' caster's index plus 1
// (z, 0 for a light without shadows, read by shadows.glsl). lightCount is how many are written.
#ifndef GYRE_LIGHTS_GLSL
#define GYRE_LIGHTS_GLSL

#define GYRE_MAX_LIGHTS 8

uniform vec4 lightPositions[GYRE_MAX_LIGHTS];
uniform vec4 lightDirections[GYRE_MAX_LIGHTS];
uniform vec4 lightColors[GYRE_MAX_LIGHTS];
uniform vec4 lightCones[GYRE_MAX_LIGHTS];
uniform vec4 skyLight;
uniform vec4 groundLight;
uniform vec4 cameraPosition;
uniform float lightCount;

// A light's strength at a point: for a point or spot light, the inverse square of the distance faded to zero at its range, as glTF's
// KHR_lights_punctual has it, and a spot light's cone, smooth between its angles; 1 for a directional light.
float gyreLightStrength(int i, vec3 position) {
    float kind = lightDirections[i].w;
    if (kind < 0.5)
        return 1.0;
    float d = length(lightPositions[i].xyz - position);
    float w = clamp(1.0 - pow(d / lightPositions[i].w, 4.0), 0.0, 1.0);
    float strength = w * w / max(d * d, 0.0001);
    if (kind > 1.5) {
        float c = dot(normalize(position - lightPositions[i].xyz), lightDirections[i].xyz);
        float inner = lightCones[i].x, outer = lightCones[i].y;
        strength *= inner - outer > 1e-6 ? smoothstep(outer, inner, c) : step(outer, c);
    }
    return strength;
}

// The direction toward a light from a point.
vec3 gyreLightDirection(int i, vec3 position) {
    if (lightDirections[i].w < 0.5)
        return -lightDirections[i].xyz;
    return normalize(lightPositions[i].xyz - position);
}

// The hemisphere lights' sum at a normal: the sky's color facing up, the ground's facing down.
vec3 gyreHemisphere(vec3 normal) {
    return mix(groundLight.rgb, skyLight.rgb, 0.5 * normal.y + 0.5);
}

#endif
