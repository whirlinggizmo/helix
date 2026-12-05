package helix.gyre;

import helix.math.Vector3;
import helix.services.images.Image;
import helix.services.shaders.Shader;

/** Represents how a surface is shaded: its color, its metallic and rough values, its texture, or a shader the application provides.

	A material is shared by every node it's assigned to, and a change applies to all of them. An application's shader replaces the
	surface's color, and the surface is still lit, skinned and instanced as with the engine's own shader. A `surface` function is
	provided by the application's shader, and is called by the engine's shader with the surface's position, normal and texture
	coordinate. Its uniforms are set with `setFloat`, `setVector` and `setColor`. */
extern class Material3d {
	/** Creates a material: white, rough and not metallic, opaque, and lit.

		@param shader  Optional. The application's shader, compiled by `helix.services.shaders.Shaders`. The engine's own is used when
			omitted. */
	function new(?shader:Shader);

	/** Gets or sets the base color, `0xAARRGGBB`, which is multiplied with the texture's. White by default. */
	var color:Int;

	/** Gets or sets the base color's texture, or null when there isn't one. Null by default. */
	var texture:Image;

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
