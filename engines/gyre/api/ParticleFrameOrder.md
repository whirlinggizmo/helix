# ParticleFrameOrder

[Back to the library](README.md)

*enum* in [`engines/gyre/src/helix/gyre/ParticleFrameOrder.hx`](../src/helix/gyre/ParticleFrameOrder.hx), `import helix.gyre.ParticleFrameOrder;`

Which of its image's pictures a particle has (`ParticleEmitter3d.frameOrder`).

- `OverLifetime`: Each particle plays every picture of the range once, in order, evenly over its lifetime.
- `Random`: Each particle has one picture of the range, drawn at random as it is emitted, its whole life.
