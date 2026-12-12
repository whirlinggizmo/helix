# EAllowedDOFs

[Back to the library](README.md)

*abstract* in [`libs/jolt/src/helix/jolt/EAllowedDOFs.hx`](../src/helix/jolt/EAllowedDOFs.hx), `import helix.jolt.EAllowedDOFs;`

Specifies the directions a body may move and turn in, as bits combined with `|`.

- `EAllowedDOFs.EAllowedDOFs_TranslationX`: Moving along x.
- `EAllowedDOFs.EAllowedDOFs_TranslationY`: Moving along y.
- `EAllowedDOFs.EAllowedDOFs_TranslationZ`: Moving along z.
- `EAllowedDOFs.EAllowedDOFs_RotationX`: Turning about x.
- `EAllowedDOFs.EAllowedDOFs_RotationY`: Turning about y.
- `EAllowedDOFs.EAllowedDOFs_RotationZ`: Turning about z.
- `EAllowedDOFs.EAllowedDOFs_Plane2D`: Moving along x and y and turning about z: a body in 2D.
- `EAllowedDOFs.EAllowedDOFs_All`: Moving and turning freely.
