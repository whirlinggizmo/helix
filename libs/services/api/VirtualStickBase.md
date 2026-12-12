# VirtualStickBase

[Back to the library](README.md)

*abstract* in [`libs/services/src/helix/services/input/VirtualStickBase.hx`](../src/helix/services/input/VirtualStickBase.hx), `import helix.services.input.VirtualStickBase;`

Specifies where a virtual stick's base is placed.

- `VirtualStickBase.Floating`: Where the finger lands. It stays there while the finger is down.
- `VirtualStickBase.Following`: Where the finger lands. It's pulled along when the finger moves past the radius.
- `VirtualStickBase.Fixed`: At the stick's fixed base position. A finger landing anywhere in the stick's touch zone pushes the stick from the base toward the finger. While the stick isn't held by any finger, an engine draws the stick at the base, the knob at rest (`VirtualGamepad.visible`).
