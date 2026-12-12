# ShaderBlockValues

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderBlockValues.hx`](../src/helix/services/shaders/ShaderBlockValues.hx), `import helix.services.shaders.ShaderBlockValues;`, extends `ShaderUniformValues`

Represents the values of one shared block (`ShaderOptions.shared`), read by every values that shares it (`IShaderValues.shareBlock`, `ShaderScene.shareBlock`).

Per-frame data that many draws and shaders read alike (a camera, the lights) is a shared block: one the shaders declare alike in a file they include, or loose uniforms gathered by name (`ShaderSharedBlock.uniforms`). A renderer creates its own, and shares it on its scene (`ShaderScene`), so two renderers each have their own camera:

```haxe
var camera = ShaderBlockCompiler.compile("camera.glsl", "Camera");
scene.shareBlock(camera);                     // every material drawn in the scene reads it
// each frame, once:
camera.writeMatrix(lit.getUniform("viewProjection"), viewProjection);
// a shadow pass's scene contains the light's camera instead:
shadowScene.shareBlock(lightCamera);
```

It starts with every member 0, and is written by the handles of any shader that shares it; a handle outside the block throws. A typed class for it is `ShaderValueClasses.buildBlock`'s.

**A layout that changes.** When a shader sharing it is replaced in place with the block laid out anew, the block follows: it is laid out as the new shader has it, its values retained by name, and every values sharing it reads the new bytes. A sharer whose shader still has the old layout, until its own file is replaced, reads a copy packed from the block by name each time the block is written, so its values stay right. A layout two sharers' shaders declare differently once both are replaced, and so can't be one, is `layoutError`; the block retains the newest.

```haxe
function new(source:IShaderHandles, blockName:String)
final blockName:String
var bytes(default, null):haxe.io.Bytes
var layoutError(default, null):Null<String>
```

- `new`: Creates the values of a shared block, every member 0.
  - `source`: A shader, or a set of variants, that names the block shared; any shader naming it shared alike may share it.
  - `blockName`: The block's name.
  - throws `String`: A source that doesn't name a shared block of that name (`ShaderOptions.shared`).
- `blockName`: Gets the block's GLSL name.
- `bytes`: Gets the block's bytes, at its declared size, as the newest layout lays it out: what each sharing values' `uniforms` contains at its slot. The platform never writes them: an adapter flipping a matrix for a render target flips its own copy (proposal 9).
- `layoutError`: Gets why two sharers' shaders can't share the block now (their layouts differ after both were replaced), or null when they can.
