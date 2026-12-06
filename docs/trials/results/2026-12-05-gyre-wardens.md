# Wardens on Gyre's draft (2026-12-05)

Whether agents can build Wardens against Gyre's draft from its types and doc comments alone. Three fresh Sonnet agents, each a
`claude -p` in a directory of its own outside any repository, in the blind trials' sandbox (`run_entrant.py --engine gyre`), at
`a1008916`. Each was given Wardens' spec and assets, the gyre brief, Gyre's README and sources, and the API references of
helix-services (with its llms.txt), helix-tweens, helix-math, helix-geometry and helix-platform. The program is compiled for
JavaScript and not run, so it isn't graded against the spec's items: what the trial reads is where an entrant found no call, guessed,
or would change the API (each entrant's NOTES.md).

| Entrant | Cost | Time | Turns | Lines | Compile errors |
|---|---:|---:|---:|---:|---:|
| sonnet-1 | $1.06 | 4.2 min | 17 | 1,161 | 0 |
| sonnet-2 | $0.99 | 4.3 min | 19 | 1,324 | 0 |
| sonnet-3 | $1.13 | 4.2 min | 18 | 1,246 | 0 |

Every program compiled at its first build and the draft's sources were left unchanged. Each loaded with `loadModelData` and
`loadAnimationData`, added the animations with `addAnimations`, posed its parts with `bindSkeleton`, and used `compileSurface`,
`ParticleEmitter3d`, `UiStick` and the services' saves.

Found by all three:

- **A pause can't keep the music.** `Application.suspended` stops every suspendable voice, and `Voice` doesn't have the
  `suspendable` flag the docs refer to (open point 5). Each froze its world by hand: its own flag, the layers' speed or `pause`, the
  emitter paused. Two asked for a subtree to be paused (`Node3d.paused`).
- **A value per node in a surface shader.** The hit flash and each spawn warning required a material of their own, copied by hand
  without `Material3d.clone`, losing any authored map `Material3d` doesn't expose.
- **A rigid weapon in a skinned hand.** Nothing states how a weapon file's unskinned mesh is placed. Each used `createBoneNode` and
  the bone's inverse bind matrix from `ModelData`. All asked for a documented attachment.
- **Focus on the touch buttons.** The arrow keys might focus the pause button during play and Space press it.
- **`UiSkin.cellPadding`:** whether it applies to every state or the short one alone.

Found by two: a model that is a skeleton alone, for modular parts (both bound four parts to a hidden head); a call that moves a
node without interpolation, for pooled nodes; UI anchors that stretch to the parent; a new emitter's state; whether `saves` is loaded
before the first scene. By one: a layer's animation length, moving a playing animation to another layer, a minimum framed width for
the camera, which way models face, and the `Model3d` example's bone "Spine", which this skeleton doesn't have (`Abdomen`).

Not answered: whether any program works, as nothing ran.
