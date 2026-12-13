# DirectionalLight3d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/DirectionalLight3d.hx`](../src/helix/render/DirectionalLight3d.hx), `import helix.render.DirectionalLight3d;`, extends `Light3d`
Types of other libraries it names: [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Represents the sun: light from one direction, reaching everything alike, wherever it is.

```haxe
var sun = new DirectionalLight3d();
sun.direction.set(-1, -2, -1);
batch.lights.push(sun);
```

```haxe
function new()
final direction:Vector3
```

- `new`: Creates a white directional light of intensity π shining straight down: a surface facing it displays its own color.
- `direction`: Gets the direction it shines in, in world units; it needn't be of length 1. Straight down until changed; a direction of length 0 is treated as straight down.
