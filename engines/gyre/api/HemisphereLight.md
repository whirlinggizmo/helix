# HemisphereLight

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/HemisphereLight.hx`](../src/helix/gyre/HemisphereLight.hx), `import helix.gyre.HemisphereLight;`, extends `Node3d`

Represents a soft light from all around: a sky color from above and a ground color from below, blended by a surface's normal.

With one color for both, it is an even ambient light. Its position and rotation are ignored. Every hemisphere light in a layer lights every surface of the layer, summed. A hemisphere light that isn't visible, or is under a node that isn't, isn't summed.

A layer without any visible light is lit by a default sun and a dim gray ambient (`DirectionalLight3d`), which a hemisphere light replaces: a layer lit by a hemisphere light alone isn't lit by the default sun.

```haxe
function new()
var skyColor:Int
var groundColor:Int
var intensity(default, set):Float
```

- `new`: Creates a light at an intensity of 0.3, its sky color a pale blue and its ground color a dark brown.
- `skyColor`: Gets or sets the color from above, `0xAARRGGBB`. Its alpha is ignored.
- `groundColor`: Gets or sets the color from below, `0xAARRGGBB`. Its alpha is ignored.
- `intensity`: Gets or sets the light's intensity, 0 or more, clamped. 0.3 by default.
