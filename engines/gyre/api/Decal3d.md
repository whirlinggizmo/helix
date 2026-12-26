# Decal3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Decal3d.hx`](../src/helix/gyre/Decal3d.hx), `import helix.gyre.Decal3d;`, extends `Node3d`
Types of other libraries it names: [`import helix.services.images.ImageData;`](../../../libs/services/api/ImageData.md).


Represents a picture laid on the surfaces inside a box: blood on a floor, a crack in a wall, the marker of a spell.

The box is centered on the node. The picture is laid down the node's y axis, its top toward -z and its right toward +x, so a decal placed on a floor lies on it. For a wall, the node is rotated until its y axis points out of the wall. The decal fades out on surfaces steep to it, so blood on a floor doesn't climb the wall beside it.

Decals are laid on the opaque, lit surfaces of the layer's models that `decalMask` includes. Where decals overlap, the later in the layer's tree is on top. How they are drawn is `GraphicsSettings.decalQuality`.

```haxe
function new(textureHandle:ResourceHandle<ImageData>, ?width:Float = 1, ?height:Float = 1, ?depth:Float = 1)
var textureHandle(default, set):ResourceHandle<ImageData>
var width:Float
var height:Float
var depth:Float
var tint:Int
var normalTextureHandle(default, set):ResourceHandle<ImageData>
var roughness(default, set):Null<Float>
var emissive:Int
var decalMask:Int
```

- `new`: Creates a decal.
  - `textureHandle`: The picture's handle. Its alpha is how much of the surface it covers.
  - `width`: Optional. The box's size along x, in world units. 1 by default.
  - `height`: Optional. The box's size along z, in world units. 1 by default.
  - `depth`: Optional. The box's size along y, in world units. 1 by default.
- `textureHandle`: Gets or sets the picture. The decal retains it, and isn't drawn while it loads or after its load failed.
- `width`: Gets or sets the picture's width, the box's size along x, in world units.
- `height`: Gets or sets the picture's height, the box's size along z, in world units.
- `depth`: Gets or sets how deep the box is along y, half above the node and half below, in world units.
- `tint`: Gets or sets the tint, the color the picture is multiplied by, `0xAARRGGBB`. White by default. Its alpha fades the decal.
- `normalTextureHandle`: Gets or sets the normal map, or `ResourceHandle.none`, which is the default. Its bumps are added to the surface's own. Drawn at `Full` alone. The decal retains it, and is drawn without it while it loads or after its load failed.
- `roughness`: Gets or sets how rough the surface is where the decal covers it, from 0 (wet) to 1 (dry), clamped. Null, the default, retains the surface's own. Drawn at `Full` alone.
- `emissive`: Gets or sets the color the picture emits regardless of the lights, `0xAARRGGBB`, multiplied by the picture. Black by default. Its alpha is ignored.
- `decalMask`: Gets or sets the decal layers the decal is laid on, a bit for each of 32. Every one by default. It is laid on a model when one of the model's `Model3d.decalLayers` is among them. A decal leaves out the models of the second layer, 2, with a mask of `~2`.
