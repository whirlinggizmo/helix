# LightVolume3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/LightVolume3d.hx`](../src/helix/gyre/LightVolume3d.hx), `import helix.gyre.LightVolume3d;`, extends `Node3d`

Lights a box of its layer with lights baked into it, so that many of them cost what one does: a hall's torches, a street's lamps.

The box is divided into cells. `bake` computes the light that arrives in each from the lights whose `Light3d.baked` is true, and each surface and lit particle inside is then lit by the cells around it.

```haxe
for (torch in torches)
	torch.baked = true;
var volume = root.add(new LightVolume3d(42, 6, 34));
volume.transform.position.y = 2.5;
volume.bake(() -> cover.visible = false);
```

The light is as it was at the bake: a light moved, dimmed or hidden since lights the box as before until the next one. Leave a light that moves or flickers live. A baked light doesn't have reflections inside the box, and the shadows it is baked with are soft, about a cell wide. Some light passes through a wall thinner than a cell.

Create the box large enough for all that is in the place it lights, its walls and its floor too. While something drawn is partly outside, the baked lights are computed for it as if they were live.

The box is along the world's axes, around the node: a rotation or a scale doesn't change it. While the volume isn't visible, or once it is disposed, its lights are live again.

```haxe
function new(width:Float, height:Float, depth:Float, ?cellSize:Float = .5)
function bake(?completed:() -> Void):Void
```

- `new`: Creates a volume of a size, in world units, divided into cells of a size at most.
  - `width`: The size along x, above 0.
  - `height`: The size along y, above 0.
  - `depth`: The size along z, above 0.
  - `cellSize`: Optional. The most a side of a cell is: 0.5 by default.
  - throws `String`: A size that isn't above 0, or more than 256 cells along a side or 4 million in all.

  Cells half as wide require 8 times the memory and the time to bake. Each uses 16 bytes on the GPU.
- `bake`: Computes the light in every cell, over several frames, from the layer's lights that are `baked`, as they are now. The models that cast shadows block it.
  - `completed`: Optional. Called once the box is lit by the bake.
  - throws `String`: The volume isn't in a layer of a scene.

  While a model of the layer is loading, the bake waits for it. A model that follows a skeleton, a surface that isn't opaque and one whose `Model3d.castShadowType` isn't `Mesh` don't block it. Until it is done the lights are live, or the volume's last bake lights the box. Called again before then, it starts again, and the earlier call's completed isn't called.
