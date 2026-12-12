# EMotionType

[Back to the library](README.md)

*abstract* in [`libs/jolt/src/helix/jolt/EMotionType.hx`](../src/helix/jolt/EMotionType.hx), `import helix.jolt.EMotionType;`

Specifies how a body moves.

- `EMotionType.EMotionType_Static`: Never moves: the ground, a wall.
- `EMotionType.EMotionType_Kinematic`: Moved by the application (`BodyInterface.MoveKinematic`), pushing dynamic bodies aside.
- `EMotionType.EMotionType_Dynamic`: Moved by the simulation: falling, pushed, thrown.
