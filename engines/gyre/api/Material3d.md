# Material3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Material3d.hx`](../src/helix/gyre/Material3d.hx), `import helix.gyre.Material3d;`
Types of other libraries it names: [`import helix.formats.gltf.GltfExtras;`](../../../libs/formats/api/GltfExtras.md), [`import helix.math.Vector3;`](../../../libs/math/api/Vector3.md), [`import helix.services.images.ImageData;`](../../../libs/services/api/ImageData.md), [`import helix.services.shaders.Shader;`](../../../libs/services/api/Shader.md).


Represents how a surface is shaded: its color, its metallic and rough values, its texture, or a surface shader the application provides.

A material is a resource. It is created through `Resources.createMaterial3d` and referred to by a `ResourceHandle<Material3d>`, and its values are set through the handle's resource. The scene whose code creates it retains it, and so does each model, part or sprite it's assigned to. It is released with its last use, and its uses of its texture and its shader end then. A model file's materials are resources too, shared by every model created with that file's data.

A material is shared by every model it's assigned to, and a change applies to all of them. An instance uniform's value for one model alone is set on that model (`Model3d.setShaderValue`), and a material changed for some models alone is a copy (`Resources.cloneMaterial3d`). A file's material is shaded by a surface shader through a copy too (`resources.cloneMaterial3d(part.materialHandle, flashHandle)`).

A surface shader is a GLSL file with one function, `void surface(inout Surface s)`. It is called after the material's own values are read and before the lights are applied, so the surface is still lit, skinned and instanced as with the engine's shader. The function changes the fields of `s`:

- `vec3 albedo` and `float alpha`: the base color and its opacity, in linear light.
- `vec3 normal`: the normal in world space, normalized.
- `float metallic` and `float roughness`, each from 0 to 1.
- `vec3 emissive`: the light the surface emits, in linear light, added after the lights.

These are provided to read: `s.worldPosition`, `s.modelPosition` (in model space before the skinning and `vertex`, so a pattern laid by it stays on the surface), `s.uv`, `s.cameraPosition` and `gyre_time()`, the seconds played, which stop while the scene is paused. An optional `void vertex(inout vec3 position, inout vec3 normal)` in the same file changes each vertex in model space, after the skinning and before the instance's transform.

The file's own uniforms are declared loose, each a `float`, a `vec3` or a `vec4`. A `uniform` is the material's, set with `Material3d.setFloat`, `setVector` and `setColor`. An `instance uniform` is each model's, set with `Model3d.setShaderValue` and `setShaderColor`, and models with different values are still drawn as one instanced draw. A shader's instance uniforms contain four floats in all (a `float` and a `vec3`, or one `vec4`), and more fail the build, naming the file. A uniform that isn't set is 0. An instance uniform a model doesn't set uses the material's value of that name.

The material's texture is read through `albedo` and `alpha`: the file doesn't declare a texture of its own. A `discard` in `surface` cuts the surface's shadow too. Under `lit` false, the surface is drawn at `albedo` plus `emissive`.

```glsl
instance uniform float flash;

void surface(inout Surface s) {
	s.emissive += vec3(flash);
}
```

```haxe
import helix.gyre.Material3d;

var flashHandle = resources.createShader(Material3d.compileSurface("shaders/flash.glsl"));
var flashing = resources.createMaterial3d(flashHandle);
for (enemy in enemies)
	enemy.materialHandle = flashing;
struck.setFloat("flash", 1); // this enemy alone, still one draw with the others
```

```haxe
static macro function compileSurface(path:String):haxe.macro.Expr.ExprOf<Shader>
var shaderHandle(default, null):ResourceHandle<Shader>
var color:Int
var textureHandle(default, set):ResourceHandle<ImageData>
var metallic(default, set):Float
var roughness(default, set):Float
var emissive:Int
var lit:Bool
var blend(default, set):BlendMode
var extras(default, null):GltfExtras
function setFloat(name:String, value:Float):Void
function getFloat(name:String):Float
function setVector(name:String, x:Float, y:Float, z:Float):Void
function getVector(name:String, ?out:Vector3):Vector3
function setColor(name:String, color:Int):Void
function getColor(name:String):Int
```

- `compileSurface`: Compiles a surface shader while the application builds. A shader that fails to compile fails the build, naming its file and line. In development, the shader is compiled again in place when its file changes.
  - `path`: The shader's file, relative to the build file.
  - returns: The shader, for `Resources.createShader`.
- `shaderHandle`: Gets the surface shader's handle, or `ResourceHandle.none` when the material is shaded by its values alone. The material retains it.
- `color`: Gets or sets the base color, `0xAARRGGBB` in sRGB, which is multiplied with the texture's in linear light. White by default. A file's linear base color factor is encoded to sRGB here.
  The alpha is multiplied with the texture's, the vertices' and the model's `tint`. The product is the surface's opacity under `blend` `Alpha` and `Add`, and is ignored under `Opaque`.
- `textureHandle`: Gets or sets the base color's texture, or `ResourceHandle.none` when there isn't one, which is the default. The material retains it. While the texture loads, the surfaces using the material aren't drawn. After the texture's load failed, those surfaces are drawn solid magenta.
- `metallic`: Gets or sets how metallic the surface is, from 0 to 1, clamped. 0 by default.
- `roughness`: Gets or sets how rough the surface is, from 0 (a mirror) to 1, clamped. 1 by default.
- `emissive`: Gets or sets the color the surface emits regardless of the lights, `0xAARRGGBB` in sRGB. Black by default. Added to a lit surface's light, and ignored when `lit` is false.
- `lit`: Gets or sets a value indicating whether the surface is lit by the scene's lights. True by default. When false, the surface is drawn at its color times its texture, without the lights or the tone mapping.
- `blend`: Gets or sets how the surface is combined with what's behind it. `Opaque` by default.
  An `Alpha` or `Add` surface is drawn after the opaque ones, depth tested against them without writing the depth. `Alpha` surfaces are drawn back to front with the sprites, each by the middle of its box, so the halves of two crossing surfaces aren't sorted against each other. `Add` surfaces are drawn last. Models of one mesh and one material next to each other in that order are one instanced draw.
- `extras`: Gets the custom properties of the file's material it was created from, its glTF `extras` (a Blender material's custom properties): a footstep's sound, a surface's friction. Empty for a material of an OBJ file or one the application created. A copy (`Resources.cloneMaterial3d`) has the same.
- `setFloat`: Sets a float uniform of the material's shader. An instance uniform of that name is set for each model that doesn't set its own. A uniform the shader doesn't declare is ignored.
  - `name`: The uniform's name in the shader.
  - `value`: The value.
- `getFloat`: Returns a float uniform of the material's shader, as it was last set.
  - `name`: The uniform's name in the shader.
  - returns: The value, or 0 for a uniform that wasn't set.
- `setVector`: Sets a vec3 uniform of the material's shader. An instance uniform of that name is set for each model that doesn't set its own.
  - `name`: The uniform's name in the shader.
  - `x`: The first component.
  - `y`: The second component.
  - `z`: The third component.
- `getVector`: Returns a vec3 uniform of the material's shader, as it was last set.
  - `name`: The uniform's name in the shader.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The vector, which is zero for a uniform that wasn't set.
- `setColor`: Sets a vec4 uniform of the material's shader from a color, which is converted to linear light. An instance uniform of that name is set for each model that doesn't set its own.
  - `name`: The uniform's name in the shader.
  - `color`: The color, `0xAARRGGBB`.
- `getColor`: Returns a color uniform of the material's shader, as it was last set.
  - `name`: The uniform's name in the shader.
  - returns: The color, `0xAARRGGBB`, or 0 for a uniform that wasn't set.
