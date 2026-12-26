import haxe.io.Bytes;
import helix.gyre.renderer.Program;
import helix.gyre.renderer.SceneLights;

/** A light as a draw's light table contains it. */
typedef TableLight = {
	/** Its place in the world. */
	x:Float,

	y:Float,
	z:Float,

	/** Its range, 0 for a directional light. */
	range:Float,

	/** Its color in linear light times its intensity. */
	red:Float,

	green:Float,
	blue:Float,

	/** Its specular intensity. */
	specular:Float,

	/** The direction it shines. */
	dx:Float,

	dy:Float,
	dz:Float,

	/** 0 for a directional light, 1 for a point light, 2 for a spot light. */
	kind:Int,

	/** Its shadows' caster's index plus 1, 0 without shadows. */
	caster:Int,

	/** A spot light's inner and outer cosines. */
	inner:Float,

	outer:Float,

	/** The light layers it lights. */
	mask:Int
}

/** Reads the lights of a lit draw `RecordingGraphics` recorded, from the light table bound to it, as `lights.glsl` does. */
@:access(helix.gyre.renderer)
class LightReadings {
	/** Returns the program a draw of a lit part was drawn through: the lit program or a shadowed twin of it.
		@param draw  The draw.
		@param pass  The models' pass.
		@return  The program. */
	public static function litOf(draw:Dynamic, pass:helix.gyre.renderer.ModelPass):Program {
		var shadowed = Lambda.find(pass.shadowedPrograms, p -> p != null && p.handle == draw.pipeline.shader);
		return shadowed != null ? shadowed : pass.litProgram;
	}

	/** Returns a component of a uniform of a draw.
		@param draw  The draw.
		@param program  The program it is drawn through.
		@param name  The uniform's name.
		@param component  The component, from 0.
		@return  The component. */
	public static function uniform(draw:Dynamic, program:Program, name:String, component = 0):Float {
		var place = program.shader.findUniformPlace(program.shader.getUniform(name));
		var block:Bytes = draw.uniforms[place.blockSlot] != null ? draw.uniforms[place.blockSlot] : draw.uniforms[4 + place.blockSlot];
		return block.getFloat(place.offset + component * 4);
	}

	/** Returns every light of a draw: the sun its uniforms contain, then its table's, the directional ones first.
		@param draw  The draw.
		@param program  The program it is drawn through.
		@return  The lights. */
	public static function all(draw:Dynamic, program:Program):Array<TableLight> {
		var found = [];
		var sun = (name:String, component:Int) -> uniform(draw, program, name, component);
		if (sun("sunColor", 0) + sun("sunColor", 1) + sun("sunColor", 2) > 0)
			found.push({
				x: 0.,
				y: 0.,
				z: 0.,
				range: 0.,
				red: sun("sunColor", 0),
				green: sun("sunColor", 1),
				blue: sun("sunColor", 2),
				specular: sun("sunColor", 3),
				dx: -sun("sunDirection", 0),
				dy: -sun("sunDirection", 1),
				dz: -sun("sunDirection", 2),
				kind: 0,
				caster: Std.int(sun("sunDirection", 3)),
				inner: 1.,
				outer: 1.,
				mask: Std.int(uniform(draw, program, "lightLayers")) | Std.int(uniform(draw, program, "lightLayers", 1)) << 16
			});
		// The shadows' casters' place follows the table's lights.
		for (i in 0...Std.int(uniform(draw, program, "lightSlices", 3) / SceneLights.LIGHT_TEXELS))
			found.push(light(draw, program, i));
		return found;
	}

	/** Returns the lights that may light a point: the directional ones, then those its cell lists.
		@param draw  The draw.
		@param program  The program it is drawn through.
		@param x  The point's x.
		@param y  The point's y.
		@param z  The point's z.
		@return  The lights, by their indices among all's. */
	public static function listed(draw:Dynamic, program:Program, x:Float, y:Float, z:Float):Array<Int> {
		// The sun, 0, and the table's directional lights after it.
		var first = uniform(draw, program, "sunColor") + uniform(draw, program, "sunColor", 1) + uniform(draw, program, "sunColor", 2) > 0 ? 1 : 0;
		var found = [for (i in 0...first + Std.int(uniform(draw, program, "lightCounts"))) i];
		if (uniform(draw, program, "lightSlices", 2) < 1)
			return found;
		var row = (name:String) -> uniform(draw, program, name) * x + uniform(draw, program, name, 1) * y + uniform(draw, program, name, 2) * z
			+ uniform(draw, program, name, 3);
		var depth = Math.max(row("lightViewW"), 1e-6);
		var across = cell((row("lightViewX") / depth * .5 + .5) * SceneLights.ACROSS, SceneLights.ACROSS),
			up = cell((row("lightViewY") / depth * .5 + .5) * SceneLights.UP, SceneLights.UP),
			deep = cell(Math.log(depth) * uniform(draw, program, "lightSlices") + uniform(draw, program, "lightSlices", 1), SceneLights.DEEP);
		var index = (deep * SceneLights.UP + up) * SceneLights.ACROSS + across;
		var at = Std.int(uniform(draw, program, "lightCounts", 2)) * 4 + index * 2;
		var start = Std.int(texel(draw, program, at)),
			count = Std.int(texel(draw, program, at + 1));
		var entries = Std.int(uniform(draw, program, "lightCounts", 3)) * 4;
		for (i in 0...count)
			found.push(first + Std.int(texel(draw, program, entries + start + i)));
		return found;
	}

	/** Returns a float of a caster of a draw's table: 16 of its view and projection by rows, then its first map layer, its kind and its
		scale.
		@param draw  The draw.
		@param program  The program it is drawn through.
		@param caster  The caster's index.
		@param at  The float's index.
		@return  The float. */
	public static function caster(draw:Dynamic, program:Program, caster:Int, at:Int):Float
		return texel(draw, program, (Std.int(uniform(draw, program, "lightSlices", 3)) + caster * SceneLights.CASTER_TEXELS) * 4 + at);

	static function cell(value:Float, count:Int):Int
		return Std.int(Math.max(0, Math.min(value, count - .5)));

	// A float of a draw's light table as it was at the draw.
	static function texel(draw:Dynamic, program:Program, at:Int):Float {
		var data:Bytes = draw.data[program.lightSlot];
		return data.getFloat(at * 4);
	}

	static function light(draw:Dynamic, program:Program, index:Int):TableLight {
		var f = [for (k in 0...16) texel(draw, program, index * SceneLights.LIGHT_TEXELS * 4 + k)];
		var code = Std.int(f[11]);
		return {
			x: f[0],
			y: f[1],
			z: f[2],
			range: f[3] > 0 ? 1 / Math.sqrt(f[3]) : 0.,
			red: f[4],
			green: f[5],
			blue: f[6],
			specular: f[7],
			dx: f[8],
			dy: f[9],
			dz: f[10],
			kind: code % 4,
			caster: code >> 3,
			inner: f[12],
			outer: f[13],
			mask: Std.int(f[14]) | Std.int(f[15]) << 16
		};
	}
}
