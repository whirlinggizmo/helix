#version 330
// Gyre's particles: an emitter's particles drawn as instances of one quad facing the camera, each computed from its age. A particle's
// record is three texels of particleRecords, written once at its birth: where (xyz) and when (w) it was born, counted from the emitter's
// epoch; its velocity (xyz) and its lifetime (w); and its color at birth. Its instance's number counts from the emitter's oldest
// particle, and a particle that isn't alive is placed outside the view.
in float particleCorner;
in float particleIndex;
out vec2 fragDot;
out vec4 fragColor;
uniform mat4 viewProjection;
uniform sampler2D particleRecords;
// xyz: the camera's right; w: the oldest particle's slot.
uniform vec4 particleRight;
// xyz: the camera's up; w: the emitter's capacity, its slots.
uniform vec4 particleUp;
// x: the emitter's clock now, from its epoch; y: the particles' size; z: the acceleration on y; w: the particles a row of the records
// contains.
uniform vec4 particleClock;
// The particles' color at the end of their lives.
uniform vec4 particleEndColor;
// The particles' size at the end of their lives, as a share of their size.
uniform float particleEndScale;
void main() {
    int capacity = int(particleUp.w + 0.5);
    int slot = (int(particleRight.w + 0.5) + int(particleIndex + 0.5)) % capacity;
    int row = int(particleClock.w + 0.5);
    ivec2 at = ivec2(slot % row * 3, slot / row);
    vec4 born = texelFetch(particleRecords, at, 0);
    vec4 motion = texelFetch(particleRecords, at + ivec2(1, 0), 0);
    vec4 color = texelFetch(particleRecords, at + ivec2(2, 0), 0);
    float age = particleClock.x - born.w;
    if (age < 0.0 || age >= motion.w) {
        gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
        fragDot = vec2(0.0);
        fragColor = vec4(0.0);
        return;
    }
    vec3 position = born.xyz + motion.xyz * age + vec3(0.0, 0.5 * particleClock.z * age * age, 0.0);
    // The corner this vertex is, 0 to 3: the top left, the bottom left, the bottom right and the top right; the first, second and third
    // corners, then the first, third and fourth, form the two triangles.
    int corner = int(particleCorner + 0.5);
    vec2 side = vec2(corner < 2 ? -1.0 : 1.0, (corner == 0 || corner == 3) ? 1.0 : -1.0);
    fragDot = side;
    float spent = age / motion.w;
    fragColor = mix(color, particleEndColor, spent);
    float halfSize = particleClock.y * 0.5 * mix(1.0, particleEndScale, spent);
    gl_Position = viewProjection * vec4(position + (particleRight.xyz * side.x + particleUp.xyz * side.y) * halfSize, 1.0);
}
