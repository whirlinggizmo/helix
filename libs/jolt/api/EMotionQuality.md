# EMotionQuality

[Back to the library](README.md)

*abstract* in [`libs/jolt/src/helix/jolt/EMotionQuality.hx`](../src/helix/jolt/EMotionQuality.hx), `import helix.jolt.EMotionQuality;`

Specifies how a moving body's motion is tested for collisions.

- `EMotionQuality.EMotionQuality_Discrete`: Tested where the body is at each step, so a fast, thin body may pass through another.
- `EMotionQuality.EMotionQuality_LinearCast`: Cast along its motion each step, so a fast body stops at what it would pass through: a bullet.
