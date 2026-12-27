package helix.gyre;

#if !macro
import helix.formats.gltf.GltfExtras;
import helix.gyre.renderer.ModelPass;
import helix.math.Vector4;
import helix.services.images.EncodedImageData;
import helix.services.images.ImageData;
import helix.services.shaders.Shader;
#end

/** Represents how a surface is shaded: its color, its metallic and rough values, its images, or a surface shader the application
	provides.

	A material is a resource. It is created through `Resources.createMaterial3d` and referred to by a `ResourceHandle<Material3d>`, and
	its values are set through the handle's resource. The scene whose code creates it retains it, and so does each model, part or sprite
	it's assigned to. It is released with its last use, and its uses of its images and its shader end then. A model file's
	materials are resources too, shared by every model created with that file's data.

	A material is shared by every model it's assigned to, and a change applies to all of them. An instance uniform's value for one model
	alone is set on that model (`Model3d.setShaderValue`), and a material changed for some models alone is a copy (`Resources.cloneMaterial3d`).
	A file's material is shaded by a surface shader through a copy too (`resources.cloneMaterial3d(part.materialHandle, flashHandle)`).

	A surface shader is a GLSL file with one function, `void surface(inout Surface s)`. It is called after the material's own values
	are read and before the lights are applied, so the surface is still lit, skinned and instanced as with the engine's shader. The
	function changes the fields of `s`:

	- `vec3 albedo` and `float alpha`: the base color and its opacity, in linear light.
	- `vec3 normal`: the normal in world space, normalized.
	- `float metallic` and `float roughness`, each from 0 to 1.
	- `float occlusion`: how much of the surrounding light reaches the surface, from 0 to 1.
	- `vec3 emissive`: the light the surface emits, in linear light, added after the lights.

	These are provided to read: `s.worldPosition`, `s.modelPosition` (in model space before the skinning and `vertex`, so a pattern
	laid by it stays on the surface), `s.uv`, `s.cameraPosition` and `gyre_time()`, the seconds played, which stop while the scene is
	paused. An optional `void vertex(inout vec3 position, inout vec3 normal)` in the same file changes each vertex in model space, after
	the skinning and before the instance's transform.

	The file's own uniforms are declared loose, each a `float`, a `vec3` or a `vec4`. A `uniform` is the material's, set with
	`Material3d.setShaderValue` and `setShaderColor`. An `instance uniform` is each model's, set with `Model3d.setShaderValue`
	and `setShaderColor`, and models with different values are still drawn as one instanced draw. A shader's instance uniforms contain four
	floats in all (a `float` and a `vec3`, or one `vec4`), and more fail the build, naming the file. A uniform that isn't set is 0. An
	instance uniform a model doesn't set uses the material's value of that name.

	The material's own textures are read into these fields already. The file declares up to three more, each a `uniform sampler2D`, set with
	`Material3d.setShaderTexture` and read in `surface`. A `discard` in `surface`
	cuts the surface's shadow too, and one executed only where `gyre_in_shadow_pass()` is false leaves the shadow whole. Under `lit` false, the surface is drawn at `albedo` plus `emissive`.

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
	struck.setShaderValue("flash", 1); // this enemy alone, still one draw with the others
	``` */
class Material3d {
	/** Compiles a surface shader while the application builds. A shader that fails to compile fails the build, naming its file and
		line. In development, the shader is compiled again in place when its file changes.

		@param path  The shader's file, relative to the build file.
		@return  The shader, for `Resources.createShader`. */
	public static macro function compileSurface(path:String):haxe.macro.Expr.ExprOf<helix.services.shaders.Shader> {
		return helix.gyre.macros.SurfaceCompiler.compile(path, haxe.macro.Context.currentPos());
	}

	#if !macro
	// Created by `Resources.createMaterial3d` and `cloneMaterial3d`, and for a model file's materials.

	@:allow(helix.gyre)
	private function new() {}

	/** Gets the surface shader's handle, or `ResourceHandle.none` when the material is shaded by its values alone. The material retains
		it. */
	public var shaderHandle(default, null):ResourceHandle<Shader> = ResourceHandle.none;

	/** Gets or sets the base color, `0xAARRGGBB` in sRGB, which is multiplied with the image's in linear light. White by default. A
		file's linear base color factor is encoded to sRGB here.

		The alpha is multiplied with the image's, the vertices' and the model's `tint`. The product is the surface's opacity under
		`blend` `Alpha` and `Add`, and is ignored under `Opaque`. */
	public var color:Int = 0xffffffff;

	/** Gets or sets the base color's image, or `ResourceHandle.none` when there isn't one, which is the default. The material retains
		it. While the image loads, the surfaces using the material aren't drawn. After the image's load failed, those surfaces are drawn
		solid magenta. */
	public var imageHandle(default, set):ResourceHandle<ImageData> = ResourceHandle.none;

	/** Gets or sets how metallic the surface is, from 0 to 1, clamped. 0 by default. */
	public var metallic(default, set):Float = 0;

	/** Gets or sets how rough the surface is, from 0 (a mirror) to 1, clamped. 1 by default. */
	public var roughness(default, set):Float = 1;

	/** Gets or sets the image of the metallic and rough values, or `ResourceHandle.none`, which is the default. Its blue channel is
		multiplied with `metallic` and its green with `roughness`, as in a glTF file.

		A model file's own is drawn while this is `ResourceHandle.none`, as with `imageHandle`, `normalImageHandle`,
		`occlusionImageHandle` and `emissiveImageHandle`. The material retains each. While one loads, the surfaces using the material aren't drawn. One whose load
		failed is left out. */
	public var metallicRoughnessImageHandle(default, set):ResourceHandle<ImageData> = ResourceHandle.none;

	/** Gets or sets the normal map, or `ResourceHandle.none`, which is the default. It bends the light over the surface, so a flat mesh
		displays dents, seams and folds. Its green channel points up the image, as in a glTF file. */
	public var normalImageHandle(default, set):ResourceHandle<ImageData> = ResourceHandle.none;

	/** Gets or sets how strongly the normal map bends the light, 0 or more, clamped. 1 by default. */
	public var normalScale(default, set):Float = 1;

	/** Gets or sets the image of how much of the surrounding light reaches each point, or `ResourceHandle.none`, which is the default.
		Its red channel darkens the `HemisphereLight`'s light in creases, and doesn't change the other lights. */
	public var occlusionImageHandle(default, set):ResourceHandle<ImageData> = ResourceHandle.none;

	/** Gets or sets how much the occlusion image darkens, from 0 (not at all) to 1, clamped. 1 by default. */
	public var occlusionStrength(default, set):Float = 1;

	/** Gets or sets the color the surface emits regardless of the lights, `0xAARRGGBB` in sRGB. Black by default. Added to a lit
		surface's light, and ignored when `lit` is false. */
	public var emissive:Int = 0xff000000;

	/** Gets or sets the image of what the surface emits, or `ResourceHandle.none`, which is the default: a sign's letters, a machine's lamps. Its
		colors are multiplied by `emissive`, which is black until it is set, so set that to white for the image's own colors. While its load
		has failed, the surface doesn't emit light. */
	public var emissiveImageHandle(default, set):ResourceHandle<ImageData> = ResourceHandle.none;

	/** Gets or sets what the emitted color is multiplied by, 0 or more, clamped. 1 by default. Above 1, the surface may be brighter than white, and it
		glows in a layer with a bloom (`SceneLayer3d.bloomStrength`). It doesn't light the surfaces around it. A glTF file's material has
		its own (`KHR_materials_emissive_strength`), a Blender material's emission strength. */
	public var emissiveIntensity(default, set):Float = 1;

	/** Gets or sets a value indicating whether the surface is lit by the scene's lights. True by default. When false, the surface is
		drawn at its color times its image, without the lights or the tone mapping. */
	public var lit:Bool = true;

	/** Gets or sets how the surface is combined with what's behind it. `Opaque` by default.

		An `Alpha` or `Add` surface is drawn after the opaque ones, depth tested against them without writing the depth. `Alpha` surfaces
		are drawn back to front with the sprites, each by the middle of its box, so the halves of two crossing surfaces aren't sorted
		against each other. `Add`
		surfaces are drawn last. Models of one mesh and one material next to each other in that order are one instanced draw. */
	public var blend(default, set):BlendMode = Opaque;

	/** Gets the custom properties of the file's material it was created from, its glTF `extras` (a Blender material's custom
		properties): a footstep's sound, a surface's friction. Empty for a material of an OBJ file or one the application created. A copy
		(`Resources.cloneMaterial3d`) has the same. */
	@:allow(helix.gyre)
	public var extras(default, null):GltfExtras = GltfExtras.empty;

	/** Sets a uniform of the material's shader. The shader reads the components its declaration states: `x` for a `float`, `x`, `y` and
		`z` for a `vec3`, all four for a `vec4`. An instance uniform of that name is set for each model that doesn't set its own
		(`Model3d.setShaderValue`). A uniform the shader doesn't declare is ignored.

		@param name  The uniform's name in the shader.
		@param x  The first component.
		@param y  Optional. The second component: 0 by default.
		@param z  Optional. The third component: 0 by default.
		@param w  Optional. The fourth component: 0 by default. */
	public function setShaderValue(name:String, x:Float, y:Float = 0, z:Float = 0, w:Float = 0):Void {
		useValues().set(name, x, y, z, w, 0);
	}

	/** Returns a uniform of the material's shader, as it was last set (`setShaderValue`).

		@param name  The uniform's name in the shader.
		@param out  Optional. The vector written to. Created when omitted.
		@return  The vector, its components as set, or zero for a uniform that wasn't set. */
	public function getShaderValue(name:String, ?out:Vector4):Vector4 {
		if (values == null)
			return out == null ? new Vector4() : out.set(0, 0, 0, 0);
		return values.getVector4(name, out);
	}

	/** Sets a `vec4` uniform of the material's shader from a color, which is converted to linear light. An instance uniform of that name
		is set for each model that doesn't set its own (`Model3d.setShaderColor`).

		@param name  The uniform's name in the shader.
		@param color  The color, `0xAARRGGBB`. */
	public function setShaderColor(name:String, color:Int):Void {
		useValues().setColor(name, color);
	}

	/** Returns a color uniform of the material's shader, as it was last set (`setShaderColor`).

		@param name  The uniform's name in the shader.
		@return  The color, `0xAARRGGBB`, or 0 for a uniform that wasn't set as a color. */
	public function getShaderColor(name:String):Int {
		return values == null ? 0 : values.getColor(name);
	}

	/** Sets a texture of the material's shader, a `uniform sampler2D`. It is filtered linearly between its mipmaps and repeated past its
		edges, and its texels are read as stored, so a color picture's are sRGB. The material retains it. While it loads, the surfaces
		using the material aren't drawn. One that isn't set, or whose load failed, is white. A texture the shader doesn't declare is
		ignored.

		@param name  The uniform's name in the shader.
		@param imageHandle  The image's handle, or `ResourceHandle.none` for a white one. */
	public function setShaderTexture(name:String, imageHandle:ResourceHandle<ImageData>):Void {
		if (released)
			return;
		if (shaderTextures == null)
			shaderTextures = new SurfaceTextureValues();
		shaderTextures.set(name, imageHandle);
	}

	/** Returns a texture of the material's shader, as it was last set (`setShaderTexture`).

		@param name  The uniform's name in the shader.
		@return  The image's handle, or `ResourceHandle.none` for one that wasn't set. */
	public function getShaderTexture(name:String):ResourceHandle<ImageData> {
		return shaderTextures == null ? ResourceHandle.none : shaderTextures.get(name);
	}

	// The textures set on the material's shader, null until the first. It doesn't have an initial value, so an application that doesn't set
	// one doesn't link them.
	@:allow(helix.gyre)
	var shaderTextures:Null<SurfaceTextureValues>;

	// The values set on the material's shader, created by the first one set.
	@:allow(helix.gyre)
	var values:Null<SurfaceValues> = null;

	function useValues():SurfaceValues {
		if (values == null)
			values = new SurfaceValues();
		return values;
	}

	// The base color's image read from a model's file, a resource the material retains, drawn when imageHandle is ResourceHandle.none:
	// a file's images are decoded for the GPU, not retained as an ImageData. ResourceHandle.none for a material without one. Retaining
	// the image, not the file's data, permits the material to draw it after the data's release.
	@:allow(helix.gyre)
	var fileImageHandle(default, set):ResourceHandle<EncodedImageData> = ResourceHandle.none;

	// Whether the file names a base color image that couldn't be read or decoded: the surfaces are drawn solid magenta.
	@:allow(helix.gyre)
	var fileImageFailed = false;

	// The images of the file's other textures, each drawn when the texture of its kind is ResourceHandle.none, as fileImageHandle.
	@:allow(helix.gyre)
	var fileMetallicRoughnessHandle(default, set):ResourceHandle<EncodedImageData> = ResourceHandle.none;

	@:allow(helix.gyre)
	var fileNormalHandle(default, set):ResourceHandle<EncodedImageData> = ResourceHandle.none;

	@:allow(helix.gyre)
	var fileOcclusionHandle(default, set):ResourceHandle<EncodedImageData> = ResourceHandle.none;
	@:allow(helix.gyre)
	var fileEmissiveHandle(default, set):ResourceHandle<EncodedImageData> = ResourceHandle.none;

	// Whether it has a texture besides the base color's, its own or its file's: a lit one is then drawn through the mapped program.
	@:allow(helix.gyre)
	var mapped = false;

	// The blend as the models' pass reads it: 0 opaque, 1 blended by alpha, 2 added; set with blend. It doesn't have an initial value,
	// so an application that doesn't set a blend doesn't link BlendMode, and reads 0 (undefined in a page, read as more than 0 or not).
	@:allow(helix.gyre)
	var blendState:Int;

	// Whether the material was released: its uses ended.
	var released = false;

	// A copy: the values, the textures and the file's images, the copy's uses of them begun.

	@:allow(helix.gyre)
	function copy():Material3d {
		var other = new Material3d();
		other.color = color;
		other.imageHandle = imageHandle;
		other.metallic = metallic;
		other.roughness = roughness;
		other.metallicRoughnessImageHandle = metallicRoughnessImageHandle;
		other.normalImageHandle = normalImageHandle;
		other.normalScale = normalScale;
		other.occlusionImageHandle = occlusionImageHandle;
		other.occlusionStrength = occlusionStrength;
		other.emissive = emissive;
		other.emissiveIntensity = emissiveIntensity;
		other.emissiveImageHandle = emissiveImageHandle;
		other.lit = lit;
		// Written without the setter: the blend's installation is the original's.
		@:bypassAccessor other.blend = blend;
		other.blendState = blendState;
		other.fileImageHandle = fileImageHandle;
		other.fileImageFailed = fileImageFailed;
		other.fileMetallicRoughnessHandle = fileMetallicRoughnessHandle;
		other.fileNormalHandle = fileNormalHandle;
		other.fileOcclusionHandle = fileOcclusionHandle;
		other.fileEmissiveHandle = fileEmissiveHandle;
		other.extras = extras;
		if (shaderHandle != ResourceHandle.none)
			other.useShader(shaderHandle);
		if (values != null)
			other.values = values.copy();
		if (shaderTextures != null)
			other.shaderTextures = shaderTextures.copy();
		return other;
	}

	// The material's uses of its textures and its file's images ended, as its resource is released.

	@:allow(helix.gyre)
	function release():Void {
		if (released)
			return;
		released = true;
		Resources.endObjectUse(imageHandle);
		Resources.endObjectUse(fileImageHandle);
		Resources.endObjectUse(metallicRoughnessImageHandle);
		Resources.endObjectUse(fileMetallicRoughnessHandle);
		Resources.endObjectUse(normalImageHandle);
		Resources.endObjectUse(fileNormalHandle);
		Resources.endObjectUse(occlusionImageHandle);
		Resources.endObjectUse(fileOcclusionHandle);
		Resources.endObjectUse(emissiveImageHandle);
		Resources.endObjectUse(fileEmissiveHandle);
		Resources.endObjectUse(shaderHandle);
		if (shaderTextures != null)
			shaderTextures.release();
	}

	// The material shaded by a surface shader, its use begun and the last one's ended.

	@:allow(helix.gyre)
	function useShader(handle:ResourceHandle<Shader>):Void {
		if (handle == shaderHandle || released)
			return;
		Resources.beginObjectUse(handle);
		var old = shaderHandle;
		shaderHandle = handle;
		Resources.endObjectUse(old);
	}

	// The use of a texture or an image that replaces another begun, and the last one's ended.
	function replaceUse<T>(old:ResourceHandle<T>, value:ResourceHandle<T>):Void
		if (value != old && !released) {
			Resources.beginObjectUse(value);
			Resources.endObjectUse(old);
		}

	function set_fileImageHandle(value:ResourceHandle<EncodedImageData>):ResourceHandle<EncodedImageData> {
		replaceUse(fileImageHandle, value);
		return fileImageHandle = value;
	}

	function set_imageHandle(value:ResourceHandle<ImageData>):ResourceHandle<ImageData> {
		replaceUse(imageHandle, value);
		return imageHandle = value;
	}

	function set_metallicRoughnessImageHandle(value:ResourceHandle<ImageData>):ResourceHandle<ImageData> {
		replaceUse(metallicRoughnessImageHandle, value);
		metallicRoughnessImageHandle = value;
		findMapped();
		return value;
	}

	function set_fileMetallicRoughnessHandle(value:ResourceHandle<EncodedImageData>):ResourceHandle<EncodedImageData> {
		replaceUse(fileMetallicRoughnessHandle, value);
		fileMetallicRoughnessHandle = value;
		findMapped();
		return value;
	}

	function set_normalImageHandle(value:ResourceHandle<ImageData>):ResourceHandle<ImageData> {
		replaceUse(normalImageHandle, value);
		normalImageHandle = value;
		findMapped();
		return value;
	}

	function set_fileNormalHandle(value:ResourceHandle<EncodedImageData>):ResourceHandle<EncodedImageData> {
		replaceUse(fileNormalHandle, value);
		fileNormalHandle = value;
		findMapped();
		return value;
	}

	function set_occlusionImageHandle(value:ResourceHandle<ImageData>):ResourceHandle<ImageData> {
		replaceUse(occlusionImageHandle, value);
		occlusionImageHandle = value;
		findMapped();
		return value;
	}

	function set_fileOcclusionHandle(value:ResourceHandle<EncodedImageData>):ResourceHandle<EncodedImageData> {
		replaceUse(fileOcclusionHandle, value);
		fileOcclusionHandle = value;
		findMapped();
		return value;
	}

	function set_emissiveImageHandle(value:ResourceHandle<ImageData>):ResourceHandle<ImageData> {
		replaceUse(emissiveImageHandle, value);
		emissiveImageHandle = value;
		findMapped();
		return value;
	}

	function set_fileEmissiveHandle(value:ResourceHandle<EncodedImageData>):ResourceHandle<EncodedImageData> {
		replaceUse(fileEmissiveHandle, value);
		fileEmissiveHandle = value;
		findMapped();
		return value;
	}

	function findMapped():Void
		mapped = metallicRoughnessImageHandle != ResourceHandle.none
			|| fileMetallicRoughnessHandle != ResourceHandle.none
			|| normalImageHandle != ResourceHandle.none
			|| fileNormalHandle != ResourceHandle.none
			|| occlusionImageHandle != ResourceHandle.none
			|| fileOcclusionHandle != ResourceHandle.none
			|| emissiveImageHandle != ResourceHandle.none
			|| fileEmissiveHandle != ResourceHandle.none;

	function set_normalScale(value:Float):Float
		return normalScale = value > 0 && value < Math.POSITIVE_INFINITY ? value : 0;

	function set_emissiveIntensity(value:Float):Float
		return emissiveIntensity = value > 0 ? value : 0;

	function set_occlusionStrength(value:Float):Float
		return occlusionStrength = value > 0 ? (value < 1 ? value : 1) : 0;

	function set_metallic(value:Float):Float
		return metallic = value > 0 ? (value < 1 ? value : 1) : 0;

	function set_roughness(value:Float):Float
		return roughness = value > 0 ? (value < 1 ? value : 1) : 0;

	function set_blend(value:BlendMode):BlendMode {
		if (value != Opaque)
			ModelPass.installBlending();
		blendState = value == Alpha ? 1 : value == Add ? 2 : 0;
		return blend = value;
	}
	#end
}
