# ProcessMode

[Back to the library](README.md)

*enum* in [`engines/gyre/src/helix/gyre/ProcessMode.hx`](../src/helix/gyre/ProcessMode.hx), `import helix.gyre.ProcessMode;`

Specifies whether a node or an audio player runs while its scene is paused (`Scene.paused`).

- `Inherit`: It runs as its parent does. A node at the top of a tree, such as a scene's `root`, and an audio player run as `Pausable`.
- `Pausable`: It stops while the scene is paused, where it is, and continues from there once the pause ends.
- `Always`: It runs whether the scene is paused or not, such as a pause menu's 3D preview or its music.
