# UiStretch

[Back to the library](README.md)

*enum* in [`engines/gyre/src/helix/gyre/UiStretch.hx`](../src/helix/gyre/UiStretch.hx), `import helix.gyre.UiStretch;`

Specifies which of a UI node's sizes follow its parent's (`UiNode.stretch`).

- `None`: The node's width and height are its own.
- `Width`: The width spans the parent's, less `x` on each side.
- `Height`: The height spans the parent's, less `y` on each side.
- `Both`: Both, as `Width` and `Height` do.
