package helix.gyre;

import helix.gyre.renderer.ModelPass;
import helix.math.Vector3;
import helix.math.Vector4;

/** The values a material sets on its surface shaders' uniforms and instance uniforms, or a model on their instance uniforms, by name:
	each one's four floats, as the shader reads them (a color's channels in linear light), and the color it was set as. Created by the
	first value set. */
@:noCompletion
@:allow(helix.gyre)
class SurfaceValues {
	// The values' names, their floats (four a value) and their colors as set (0 for a value set as a float or a vector).
	final names:Array<String> = [];
	final floats:Array<Float> = [];
	final colors:Array<Int> = [];

	function new() {}

	// A value set: its floats and the color it was set as.
	function set(name:String, x:Float, y:Float, z:Float, w:Float, color:Int):Void {
		var i = names.indexOf(name);
		if (i < 0) {
			i = names.length;
			names.push(name);
			colors.push(0);
		}
		floats[i * 4] = x;
		floats[i * 4 + 1] = y;
		floats[i * 4 + 2] = z;
		floats[i * 4 + 3] = w;
		colors[i] = color;
	}

	// A color set: its channels in linear light, its alpha 0 to 1.
	function setColor(name:String, color:Int):Void
		set(name, ModelPass.linear((color >> 16) & 0xff), ModelPass.linear((color >> 8) & 0xff), ModelPass.linear(color & 0xff), (color >>> 24) / 255, color);

	// A value's first float, or 0 for one that wasn't set.
	function getFloat(name:String):Float {
		var i = names.indexOf(name);
		return i < 0 ? 0 : floats[i * 4];
	}

	// A value's first three floats written into a vector, zero for one that wasn't set.
	function getVector(name:String, out:Null<Vector3>):Vector3 {
		var v = out == null ? new Vector3() : out;
		var i = names.indexOf(name);
		if (i < 0)
			v.set(0, 0, 0);
		else
			v.set(floats[i * 4], floats[i * 4 + 1], floats[i * 4 + 2]);
		return v;
	}

	// A value's four floats written into a vector, zero for one that wasn't set.
	function getVector4(name:String, out:Null<Vector4>):Vector4 {
		var v = out == null ? new Vector4() : out;
		var i = names.indexOf(name);
		if (i < 0)
			v.set(0, 0, 0, 0);
		else
			v.set(floats[i * 4], floats[i * 4 + 1], floats[i * 4 + 2], floats[i * 4 + 3]);
		return v;
	}

	// A value's color as set, or 0 for one that wasn't set as a color.
	function getColor(name:String):Int {
		var i = names.indexOf(name);
		return i < 0 ? 0 : colors[i];
	}

	// A copy.
	function copy():SurfaceValues {
		var other = new SurfaceValues();
		for (i in 0...names.length) {
			other.names.push(names[i]);
			other.colors.push(colors[i]);
		}
		for (f in floats)
			other.floats.push(f);
		return other;
	}
}
