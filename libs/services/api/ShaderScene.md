# ShaderScene

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderScene.hx`](../src/helix/services/shaders/ShaderScene.hx), `import helix.services.shaders.ShaderScene;`

Represents what a scene, or one pass of it, shares with every material drawn in it, whatever their shaders: its shared blocks (a camera, the lights) and shared textures (a shadow map), by name.

A values reads a shared block or texture from, in order: what it shares itself, its base's (and its base's base), then its scene (`IShaderValues.scene`), its own or else its base's. So a material created once is drawn in any scene by passing its draw that scene, and one scene binds every material in it:

```haxe
var main = new ShaderScene();
main.shareBlock(camera);
main.shareBlock(lights);
main.shareTexture("shadowMap", shadowMap);
// a depth-only pass drawing the lit variants binds every shared block they name, its own camera among them
var shadowPass = new ShaderScene();
shadowPass.shareBlock(lightCamera);
shadowPass.shareBlock(lights);
// each draw:
drawn.scene = pass == Shadow ? shadowPass : main;
```

Changing a values' scene, or a scene's blocks and textures, doesn't cost a copy: each shared slot of the values points at the new bytes or texture at its next read. A block a shader names shared that isn't shared by the values, its base or the scene causes a draw to throw, naming it. A block whose layout a shader doesn't have is refused where it is shared with the shader's values, and skipped by a scene for a shader that doesn't name it.

```haxe
function new()
function shareBlock(block:ShaderBlockValues):Void
function unshareBlock(blockName:String):Void
function shareTexture(samplerName:String, shared:ShaderSharedTexture):Void
function unshareTexture(samplerName:String):Void
function findSharedBlock(blockName:String):Null<ShaderBlockValues>
function findSharedBlockOf(uniform:ShaderUniform):Null<ShaderBlockValues>
function findSharedTexture(samplerName:String):Null<ShaderSharedTexture>
```

- `new`: Creates an empty scene.
- `shareBlock`: Shares a block with every values reading this scene, replacing one of its name.
  - `block`: The shared block.
- `unshareBlock`: Stops sharing a block of a name.
  - `blockName`: The block's name.
- `shareTexture`: Shares a texture, by sampler name, with every values reading this scene whose shader samples a texture of that name.
  - `samplerName`: The sampler's GLSL name.
  - `shared`: The shared texture.
- `unshareTexture`: Stops sharing a texture of a sampler name.
  - `samplerName`: The sampler's GLSL name.
- `findSharedBlock`: Locates a shared block by name.
  - `blockName`: The block's name.
  - returns: The block, or null.
- `findSharedBlockOf`: Locates the shared block containing a uniform, so a uniform of a shared block is written through the scene (`scene.findSharedBlockOf(viewProjection).writeMatrix(viewProjection, m)`).
  - `uniform`: The uniform.
  - returns: The block shared under its block's name, or null when the uniform isn't a shared block's or one isn't shared.
- `findSharedTexture`: Locates a shared texture by sampler name.
  - `samplerName`: The sampler's GLSL name.
  - returns: The shared texture, or null.
