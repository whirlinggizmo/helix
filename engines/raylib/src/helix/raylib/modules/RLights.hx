package helix.raylib.modules;

#if !macro
import helix.raylib.*;
import helix.raylib.Raylib.*;
import helix.raylib.modules.RCore.*;
import helix.raylib.extras.*;
import helix.raylib.extras.Lighting.*;
#end

/** Contains the scene's lights, from `rlights.h` in raylib's lighting examples. `helix.raylib.extras.Lighting` forwards to each
	function (`tools/gen_raylib.py`). */
@:noCompletion
@:allow(helix.raylib)
class RLights {
	#if !macro
	/** Creates a light of the scene, as `CreateLight` in raylib's lighting examples' `rlights.h` creates one of a shader. The light
		shines on every lit draw, whichever shader it was created with: the Lighting extra's `LoadLightingShader` and `LoadPbrShader`,
		and a shader declaring rlights' `lights`, such as raylib's examples' `lighting.fs` or one including
		`<helix/raylib/shaders/lights.glsl>`. An application creates as many lights as it requires.

		Each draw is lit by the lights reaching it most, as many as its shader's `lights` contains, 8 at most. The light's fields are
		read at each draw, so the light moves or changes by setting them, the Lighting extra's `intensity`, `range`, `specular` and spot cone among
		them.
		`UnloadLight` removes the light from the scene.

		@param type  `LIGHT_DIRECTIONAL`, `LIGHT_POINT`, or the Lighting extra's `LIGHT_SPOT`.
		@param position  Where it is.
		@param target  Where it points, for a directional or spot light.
		@param color  Its color.
		@param shader  The shader it is created with, as rlights accepts one.
		@return  The light. */
	static function CreateLight(type:Int, position:Vector3, target:Vector3, color:Color, shader:Shader):Light {
		var light = new Light();
		light.enabled = true;
		light.type = type;
		light.position = position;
		light.target = target;
		light.color = color;
		helix.raylib.internal.SceneLights.add(light);
		return light;
	}

	/** Retained as `UpdateLightValues` in raylib's lighting examples' `rlights.h`, for an application written for it. A light's fields
		are read at each draw, so the draws after a change display it with or without this call.

		@param shader  The shader.
		@param light  The light. */
	static function UpdateLightValues(shader:Shader, light:Light):Void {}
	#end
}
