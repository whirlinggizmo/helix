package helix.gyre;

import helix.math.Vector3;
import helix.services.images.ImageData;
import helix.services.shaders.Shader;

/** Represents how a surface is shaded: its color, its metallic and rough values, its texture, or a surface shader the application
	provides.

	A material is a resource. It is created through `Resources.createMaterial3d` and referred to by a `ResourceHandle<Material3d>`, and
	its values are set through the handle's resource. The scene whose code creates it retains it, and so does each model, part or sprite
	it's assigned to. It is released with its last use, and its uses of its texture and its shader end then. A model file's
	materials are resources too, shared by every model created with that file's data.

	A material is shared by every model it's assigned to, and a change applies to all of them. A value for one model alone is set on
	that model (`Model3d.setFloat`), and a material changed for some models alone is a copy (`Resources.cloneMaterial3d`). A file's
	material is shaded by a surface shader through a copy too (`resources.cloneMaterial3d(part.materialHandle, flashHandle)`).

	A surface shader is a GLSL file with one function, `void surface(inout Surface s)`. It is called after the material's own values
	are read and before the lights are applied, so the surface is still lit, skinned and instanced as with the engine's shader. The
	function changes the fields of `s`:

	- `vec3 albedo` and `float alpha`: the base color and its opacity, in linear light.
	- `vec3 normal`: the normal in world space, normalized.
	- `float metallic` and `float roughness`, each from 0 to 1.
	- `vec3 emissive`: the light the surface emits, in linear light, added after the lights.

	These are provided to read: `s.worldPosition` and `s.modelPosition`, `s.uv`, `s.cameraPosition` and `gyre_time()`, in seconds.
	An optional `void vertex(inout vec3 position, inout vec3 normal)` in the same file changes each vertex in model space, after the
	skinning and before the instance's transform. The file's own uniforms are declared loose (`uniform float flash;`) and set with
	`setFloat`, `setVector` and `setColor`.

	```glsl
	uniform float flash;

	void surface(inout Surface s) {
		s.emissive += vec3(flash);
	}
	```

	```haxe
	import helix.gyre.Material3d;

	var flashHandle = resources.createShader(Material3d.compileSurface("shaders/flash.glsl"));
	var flashing = resources.createMaterial3d(flashHandle);
	flashing.resource.setFloat("flash", 1);
	``` */
extern class Material3d {
	/** Compiles a surface shader while the application builds. A shader that fails to compile fails the build, naming its file and
		line. In development, the shader is compiled again in place when its file changes.

		@param path  The shader's file, relative to the build file.
		@return  The shader, for `Resources.createShader`. */
	static function compileSurface(path:String):Shader;

	// Created by `Resources.createMaterial3d` and `cloneMaterial3d`, and for a model file's materials.
	@:allow(helix.gyre)
	private function new(?shaderHandle:ResourceHandle<Shader>);

	/** Gets the surface shader's handle, or `ResourceHandle.none` when the material is shaded by its values alone. The material retains
		it. */
	var shaderHandle(default, null):ResourceHandle<Shader>;

	/** Gets or sets the base color, `0xAARRGGBB`, which is multiplied with the texture's. White by default. */
	var color:Int;

	/** Gets or sets the base color's texture, or `ResourceHandle.none` when there isn't one, which is the default. The material retains
		it. While the texture loads, the surfaces using the material aren't drawn. After the texture's load failed, those surfaces are drawn
		solid magenta. */
	var textureHandle:ResourceHandle<ImageData>;

	/** Gets or sets how metallic the surface is, from 0 to 1, clamped. 0 by default. */
	var metallic:Float;

	/** Gets or sets how rough the surface is, from 0 (a mirror) to 1, clamped. 1 by default. */
	var roughness:Float;

	/** Gets or sets the color the surface emits regardless of the lights, `0xAARRGGBB`. Black by default. */
	var emissive:Int;

	/** Gets or sets a value indicating whether the surface is lit by the scene's lights. True by default. When false, the surface is
		drawn at its color. */
	var lit:Bool;

	/** Gets or sets how the surface is combined with what's behind it. `Opaque` by default. */
	var blend:BlendMode;

	/** Sets a float uniform of the material's shader. A uniform the shader doesn't declare is ignored.

		@param name  The uniform's name in the shader.
		@param value  The value. */
	function setFloat(name:String, value:Float):Void;

	/** Returns a float uniform of the material's shader, as it was last set.

		@param name  The uniform's name in the shader.
		@return  The value, or 0 for a uniform that wasn't set. */
	function getFloat(name:String):Float;

	/** Sets a vec3 uniform of the material's shader.

		@param name  The uniform's name in the shader.
		@param x  The first component.
		@param y  The second component.
		@param z  The third component. */
	function setVector(name:String, x:Float, y:Float, z:Float):Void;

	/** Returns a vec3 uniform of the material's shader, as it was last set.

		@param name  The uniform's name in the shader.
		@param out  Optional. The vector written to. Created when omitted.
		@return  The vector, which is zero for a uniform that wasn't set. */
	function getVector(name:String, ?out:Vector3):Vector3;

	/** Sets a vec4 uniform of the material's shader from a color, which is converted to linear light.

		@param name  The uniform's name in the shader.
		@param color  The color, `0xAARRGGBB`. */
	function setColor(name:String, color:Int):Void;

	/** Returns a color uniform of the material's shader, as it was last set.

		@param name  The uniform's name in the shader.
		@return  The color, `0xAARRGGBB`, or 0 for a uniform that wasn't set. */
	function getColor(name:String):Int;
}
