# MeshState3d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/MeshState3d.hx`](../src/helix/render/MeshState3d.hx), `import helix.render.MeshState3d;`
Types of other libraries it names: [`import helix.platform.Blend;`](../../platform/api/Blend.md), [`import helix.platform.ColorChannels;`](../../platform/api/ColorChannels.md), [`import helix.platform.CullFace;`](../../platform/api/CullFace.md), [`import helix.platform.DepthTest;`](../../platform/api/DepthTest.md).


Represents state a mesh draw uses in place of its material's: its blend, depth test, depth write, cull and color channels, each null for the material's own.

`Batch3d.drawMesh` and `drawModel` (and `DrawList3d`'s) accept one, read as each draw is created, and don't change anything in the material. A layer whose state is global retains one and updates it as its state changes: helix-raylib maintains one mirroring rlgl's, passed to every mesh draw, while the materials stay as three.js expects them.

```haxe
var rlState = new MeshState3d();
rlState.depthWrite = false; // rlDisableDepthMask
batch.drawModel(model, transform, null, tint, rlState);
```

```haxe
function new()
var blend:Null<Blend>
var depthTest:Null<DepthTest>
var depthWrite:Null<Bool>
var cull:Null<CullFace>
var colorWrite:Null<ColorChannels>
```

- `new`: Creates state that doesn't override anything in the material: every value null.
- `blend`: Gets or sets how the draw is blended, or null for the material's `blend`: null until set.
- `depthTest`: Gets or sets the draw's depth test, or null for the material's `depthTest`: null until set.
- `depthWrite`: Gets or sets whether the draw writes depth, or null for the material's `depthWrite`: null until set.
- `cull`: Gets or sets which faces the draw omits, or null for the material's `cull`: null until set.
- `colorWrite`: Gets or sets the color channels the draw writes, or null for the material's `colorWrite`: null until set.
