# SceneTransition

[Back to the library](README.md)

*enum* in [`engines/gyre/src/helix/gyre/SceneTransition.hx`](../src/helix/gyre/SceneTransition.hx), `import helix.gyre.SceneTransition;`

Specifies how a change of scene is displayed.

- `Cut`: The next scene is displayed at once.
- `Fade(seconds:Float, color:Int)`: The view is faded to a color and back.
  - `seconds`: The length of the whole transition: half fading out, half fading in.
  - `color`: The color faded through, `0xAARRGGBB`.
