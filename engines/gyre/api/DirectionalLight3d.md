# DirectionalLight3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/DirectionalLight3d.hx`](../src/helix/gyre/DirectionalLight3d.hx), `import helix.gyre.DirectionalLight3d;`, extends `Light3d`

Represents a light from far away in one direction, such as the sun.

Its direction is the node's forward direction, which is set with `transform.lookAt`. A directional light reaches every draw, and each draw is lit by the 8 lights reaching it most.

In a layer without any visible light, surfaces are lit by a default sun, white from above and behind the camera, and a dim gray ambient, so a model isn't drawn black and its faces turned away from the sun are dark but readable. A layer with a light of its own, `HemisphereLight` included, is lit by its own lights alone, and a layer is darkened by a light at an intensity of 0.

With `castsShadows`, shadows are cast in a square around the camera's target, `shadowDistance` wide, at the cost of one depth pass.

```haxe
function new()
var shadowDistance(default, set):Float
```

- `new`: Creates a white light at an intensity of 1, pointing down.
- `shadowDistance`: Gets or sets the width of the square around the camera's target in which shadows are cast, in world units, 0.01 or more, clamped. 30 by default. The camera's target is the node it follows, or the point half the width ahead of a camera that isn't following one. A shorter width draws sharper shadows.
