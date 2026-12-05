package helix.gyre;

import helix.services.images.Image;
import helix.services.shaders.Shader;

/** Represents how a surface is shaded: its color, its metallic and rough values, its texture, or a shader the game writes.

	A material is shared by every node it's assigned to, and a change is seen by all of them. A game's shader replaces the surface's
	color and is still lit, skinned and instanced as the engine's own: it provides a `surface` function, which the engine's shader
	calls with the surface's position, normal and texture coordinate, and its uniforms are set with `setFloat`, `setVector` and
	`setColor`. */
extern class Material3D {
	/** Creates a material: white, rough and not metallic, opaque, and lit.

		@param shader  Optional. A shader the game wrote, compiled by `helix.services.shaders.Shaders`; the engine's own when omitted. */
	function new(?shader:Shader);

	/** Gets or sets the base color, `0xAARRGGBB`, multiplied with the texture's. White by default. */
	var color:Int;

	/** Gets or sets the base color's texture, or null when there isn't one. Null by default. */
	var texture:Image;

	/** Gets or sets how metallic the surface is, from 0 to 1, clamped. 0 by default. */
	var metallic:Float;

	/** Gets or sets how rough the surface is, from 0 (a mirror) to 1, clamped. 1 by default. */
	var roughness:Float;

	/** Gets or sets the color the surface emits whatever the light, `0xAARRGGBB`. Black by default. */
	var emissive:Int;

	/** Gets or sets a value indicating whether the surface is lit by the scene's lights. True by default; when false the surface is
		drawn at its color. */
	var lit:Bool;

	/** Gets or sets how the surface is combined with what's behind it. `Opaque` by default. */
	var blend:BlendMode;

	/** Sets a float uniform of the material's shader. Ignored for a uniform the shader doesn't declare.

		@param name  The uniform's name in the shader.
		@param value  The value. */
	function setFloat(name:String, value:Float):Void;

	/** Sets a vec3 uniform of the material's shader.

		@param name  The uniform's name in the shader.
		@param x  The first component.
		@param y  The second component.
		@param z  The third component. */
	function setVector(name:String, x:Float, y:Float, z:Float):Void;

	/** Sets a vec4 uniform of the material's shader from a color, `0xAARRGGBB`, converted to linear light.

		@param name  The uniform's name in the shader.
		@param color  The color. */
	function setColor(name:String, color:Int):Void;
}
