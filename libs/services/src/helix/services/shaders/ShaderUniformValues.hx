package helix.services.shaders;

import helix.math.Color;
import helix.math.Matrix4;
import helix.services.shaders.ShaderLayout.ShaderShape;

/** Provides writing uniform values by handle, which `ShaderValues`, `ShaderBlockValues` and `ShaderVariantValues` share.

	Each `write` method accepts a `ShaderUniform`, retrieved once (`getUniform`), and writes the value at its std140 offset at once, so
	it doesn't look up or convert anything when it draws. Every name here starts with `write`, so a typed class's generated `setX`
	members (`ShaderValueClasses`) never meet one, whatever a uniform is called.

	A value of the wrong kind for the uniform's type (a float for a `mat4`, an element past its end) throws, naming the uniform: it is
	the application's mistake. A handle the values' shader doesn't declare now (`ShaderUniform.declared` false, in a variant without it
	or after a reload removed it) is retained and written once the shader declares it.

	Colors: `writeColor` writes 0xAARRGGBB's channels as stored, each over 255, so 0 to 1 and still sRGB-encoded, as raylib and a 2D
	tint expect; `writeLinearColor` decodes red, green and blue from sRGB to linear light first (alpha as stored), as three.js's color
	management does with a hex color. A color without alpha (0xRRGGBB) is written with `writeRgb` or `writeLinearRgb`, the latter with
	a scale (a light's color times its intensity); `writeColor` would read its top byte as alpha 0. A color above 1 otherwise is written
	with `writeVector3` or `writeVector`.

	A values created over a base (`ShaderValues.base`) reads, for each uniform it hasn't written, its base's value now: a block it hasn't
	written into is the base's bytes by reference, and its first write into one copies it (copy on write). */
class ShaderUniformValues {
	@:allow(helix.services.shaders)
	function new() {}

	/** Writes a uniform from a value stored as data.

		@param uniform  The uniform.
		@param value  The value, written as its method writes it; a `Texture` is refused (it is a sampler's, `writeSamplerValue`).
		@param elementIndex  Optional. The index of the array element written first; defaults to 0. */
	public function write(uniform:ShaderUniform, value:ShaderValue, elementIndex:Int = 0):Void {
		switch value {
			case Float(v):
				writeFloat(uniform, v, elementIndex);
			case Vector(x, y, z, w):
				writeVector(uniform, x, y, z, w, elementIndex);
			case Color(c):
				writeColor(uniform, c, elementIndex);
			case LinearColor(c):
				writeLinearColor(uniform, c, elementIndex);
			case Rgb(c):
				writeRgb(uniform, c, elementIndex);
			case LinearRgb(c, scale):
				writeLinearRgb(uniform, c, scale, elementIndex);
			case Texture(_, _):
				throw 'shader values: ${uniform.name} is a uniform; a Texture value is a sampler\'s (writeSamplerValue)';
			case Bool(v):
				writeBool(uniform, v, elementIndex);
			case Matrix(m):
				writeMatrix(uniform, m, elementIndex);
			case Floats(values):
				writeFloats(uniform, values, elementIndex);
			case Int(v):
				writeInt(uniform, v, elementIndex);
			case Ints(values):
				writeInts(uniform, values, elementIndex);
		}
	}

	/** Writes a float uniform, or an element of one.

		@param uniform  The uniform.
		@param value  The value.
		@param elementIndex  Optional. The index of the array element written; defaults to 0. */
	public function writeFloat(uniform:ShaderUniform, value:Float, elementIndex:Int = 0):Void {
		var e = element(uniform, elementIndex, "writeFloat", FLOAT);
		if (!fresh && e[0] == value)
			return;
		e[0] = value;
		changed(uniform, elementIndex, e);
	}

	/** Writes a `vec2`, `vec3` or `vec4` uniform's components, as many as it has, or an element of one.

		@param uniform  The uniform.
		@param x  The first component.
		@param y  The second component.
		@param z  The third component, for a `vec3` or `vec4`.
		@param w  The fourth component, for a `vec4`.
		@param elementIndex  Optional. The index of the array element written; defaults to 0. */
	public function writeVector(uniform:ShaderUniform, x:Float, y:Float, z:Float, w:Float, elementIndex:Int = 0):Void {
		var e = element(uniform, elementIndex, "writeVector", VECTORS);
		if (!fresh && e[0] == x && e[1] == y && (e.length < 3 || e[2] == z) && (e.length < 4 || e[3] == w))
			return;
		e[0] = x;
		e[1] = y;
		if (e.length > 2)
			e[2] = z;
		if (e.length > 3)
			e[3] = w;
		changed(uniform, elementIndex, e);
	}

	/** Writes a `vec3` uniform, or an element of one.

		@param uniform  The uniform.
		@param x  The first component.
		@param y  The second component.
		@param z  The third component.
		@param elementIndex  Optional. The index of the array element written; defaults to 0. */
	public function writeVector3(uniform:ShaderUniform, x:Float, y:Float, z:Float, elementIndex:Int = 0):Void {
		var e = element(uniform, elementIndex, "writeVector3", VEC3);
		if (!fresh && e[0] == x && e[1] == y && e[2] == z)
			return;
		e[0] = x;
		e[1] = y;
		e[2] = z;
		changed(uniform, elementIndex, e);
	}

	/** Writes a `vec2` uniform, or an element of one.

		@param uniform  The uniform.
		@param x  The first component.
		@param y  The second component.
		@param elementIndex  Optional. The index of the array element written; defaults to 0. */
	public function writeVector2(uniform:ShaderUniform, x:Float, y:Float, elementIndex:Int = 0):Void {
		var e = element(uniform, elementIndex, "writeVector2", VEC2);
		if (!fresh && e[0] == x && e[1] == y)
			return;
		e[0] = x;
		e[1] = y;
		changed(uniform, elementIndex, e);
	}

	/** Writes a `vec4` uniform as a color's red, green, blue and alpha, or a `vec3` as its red, green and blue, or an element of one.

		@param uniform  The uniform.
		@param color  The color, as 0xAARRGGBB.
		@param elementIndex  Optional. The index of the array element written; defaults to 0. */
	public function writeColor(uniform:ShaderUniform, color:Int, elementIndex:Int = 0):Void {
		var e = element(uniform, elementIndex, "writeColor", COLORS);
		var r = (color >> 16 & 255) / 255,
			g = (color >> 8 & 255) / 255,
			b = (color & 255) / 255,
			a = (color >>> 24) / 255;
		if (!fresh && e[0] == r && e[1] == g && e[2] == b && (e.length < 4 || e[3] == a))
			return;
		e[0] = r;
		e[1] = g;
		e[2] = b;
		if (e.length > 3)
			e[3] = a;
		changed(uniform, elementIndex, e);
	}

	/** Writes a `vec3` or `vec4` uniform's red, green and blue from 0xRRGGBB as stored, each over 255, leaving a `vec4`'s fourth
		component as it was, or an element of one: a color without alpha, as three.js writes one (`0xff8040`), which `writeColor` would
		read as alpha 0.

		@param uniform  The uniform.
		@param rgb  The color, as 0xRRGGBB.
		@param elementIndex  Optional. The index of the array element written; defaults to 0. */
	public function writeRgb(uniform:ShaderUniform, rgb:Int, elementIndex:Int = 0):Void {
		var e = element(uniform, elementIndex, "writeRgb", COLORS);
		var r = (rgb >> 16 & 255) / 255,
			g = (rgb >> 8 & 255) / 255,
			b = (rgb & 255) / 255;
		if (!fresh && e[0] == r && e[1] == g && e[2] == b)
			return;
		e[0] = r;
		e[1] = g;
		e[2] = b;
		changed(uniform, elementIndex, e);
	}

	/** Writes a `vec3` or `vec4` uniform's red, green and blue from 0xRRGGBB decoded from sRGB to linear light and multiplied by a
		scale, leaving a `vec4`'s fourth component as it was, or an element of one: three.js's `color.setHex(hex)` times a light's
		intensity.

		@param uniform  The uniform.
		@param rgb  The color, as 0xRRGGBB, sRGB-encoded.
		@param scale  Optional. What each linear channel is multiplied by; defaults to 1.
		@param elementIndex  Optional. The index of the array element written; defaults to 0. */
	public function writeLinearRgb(uniform:ShaderUniform, rgb:Int, scale:Float = 1, elementIndex:Int = 0):Void {
		var e = element(uniform, elementIndex, "writeLinearRgb", COLORS);
		var r = Color.srgbToLinear((rgb >> 16 & 255) / 255) * scale,
			g = Color.srgbToLinear((rgb >> 8 & 255) / 255) * scale,
			b = Color.srgbToLinear((rgb & 255) / 255) * scale;
		if (!fresh && e[0] == r && e[1] == g && e[2] == b)
			return;
		e[0] = r;
		e[1] = g;
		e[2] = b;
		changed(uniform, elementIndex, e);
	}

	/** Writes a `vec4` uniform as a color decoded from sRGB to linear light (red, green and blue; alpha as stored), or a `vec3` as its red,
		green and blue so decoded, or an element of one.

		@param uniform  The uniform.
		@param color  The color, as 0xAARRGGBB, sRGB-encoded.
		@param elementIndex  Optional. The index of the array element written; defaults to 0. */
	public function writeLinearColor(uniform:ShaderUniform, color:Int, elementIndex:Int = 0):Void {
		var e = element(uniform, elementIndex, "writeLinearColor", COLORS);
		var r = Color.srgbToLinear((color >> 16 & 255) / 255),
			g = Color.srgbToLinear((color >> 8 & 255) / 255),
			b = Color.srgbToLinear((color & 255) / 255),
			a = (color >>> 24) / 255;
		if (!fresh && e[0] == r && e[1] == g && e[2] == b && (e.length < 4 || e[3] == a))
			return;
		e[0] = r;
		e[1] = g;
		e[2] = b;
		if (e.length > 3)
			e[3] = a;
		changed(uniform, elementIndex, e);
	}

	/** Writes a `bool` uniform, as 1 or 0, or an element of one.

		@param uniform  The uniform.
		@param value  The value.
		@param elementIndex  Optional. The index of the array element written; defaults to 0. */
	public function writeBool(uniform:ShaderUniform, value:Bool, elementIndex:Int = 0):Void {
		var e = element(uniform, elementIndex, "writeBool", BOOL);
		var v = value ? 1 : 0;
		if (!fresh && e[0] == v)
			return;
		e[0] = v;
		changed(uniform, elementIndex, e);
	}

	/** Writes a `mat4` uniform, or an element of one.

		@param uniform  The uniform.
		@param matrix  The matrix.
		@param elementIndex  Optional. The index of the array element written; defaults to 0. */
	public function writeMatrix(uniform:ShaderUniform, matrix:Matrix4, elementIndex:Int = 0):Void {
		var e = element(uniform, elementIndex, "writeMatrix", MAT4);
		var same = !fresh;
		inline function put(i:Int, value:Float):Void
			if (e[i] != value) {
				e[i] = value;
				same = false;
			}
		put(0, matrix.m0);
		put(1, matrix.m1);
		put(2, matrix.m2);
		put(3, matrix.m3);
		put(4, matrix.m4);
		put(5, matrix.m5);
		put(6, matrix.m6);
		put(7, matrix.m7);
		put(8, matrix.m8);
		put(9, matrix.m9);
		put(10, matrix.m10);
		put(11, matrix.m11);
		put(12, matrix.m12);
		put(13, matrix.m13);
		put(14, matrix.m14);
		put(15, matrix.m15);
		if (!same)
			changed(uniform, elementIndex, e);
	}

	/** Writes a float uniform from its floats in GLSL's order, packed: each element its type's floats one after another, without
		padding (3 for a `vec3`, 9 for a `mat3` by columns), whatever std140 pads them to in the block.

		@param uniform  The uniform.
		@param values  The floats, a whole number of elements, which must not run past the uniform's last element: a write past it throws,
			without writing anything.
		@param firstElementIndex  Optional. The index of the first element written; defaults to 0. */
	public function writeFloats(uniform:ShaderUniform, values:Array<Float>, firstElementIndex:Int = 0):Void {
		writeMany(uniform, values, firstElementIndex, "writeFloats", FLOATS);
	}

	/** Writes an integer uniform (`int`, `uint` as the value's bits, `bool` as 0 or not), or the first component of an integer vector, or
		an element of one.

		@param uniform  The uniform.
		@param value  The value.
		@param elementIndex  Optional. The index of the array element written; defaults to 0. */
	public function writeInt(uniform:ShaderUniform, value:Int, elementIndex:Int = 0):Void {
		var e = element(uniform, elementIndex, "writeInt", INTEGERS);
		if (!fresh && e[0] == value)
			return;
		e[0] = value;
		changed(uniform, elementIndex, e);
	}

	/** Writes an integer, unsigned or `bool` uniform from integers in order, packed as `writeFloats` packs floats: an `ivecN`'s or
		`bvecN`'s components, elements one after another (a `bool` 0 or not).

		@param uniform  The uniform.
		@param values  The integers, a whole number of elements, which must not run past the uniform's last element: a write past it
			throws, without writing anything.
		@param firstElementIndex  Optional. The index of the first element written; defaults to 0. */
	public function writeInts(uniform:ShaderUniform, values:Array<Int>, firstElementIndex:Int = 0):Void {
		var floats = [for (v in values) (v : Float)];
		writeMany(uniform, floats, firstElementIndex, "writeInts", INTEGERS);
	}

	static inline final FLOAT = ShaderShape.FLOAT;
	static inline final VEC2 = ShaderShape.VEC2;
	static inline final VEC3 = ShaderShape.VEC3;
	static inline final VECTORS = ShaderShape.VEC2 | ShaderShape.VEC3 | ShaderShape.VEC4;
	static inline final COLORS = ShaderShape.VEC3 | ShaderShape.VEC4;
	static inline final BOOL = ShaderShape.BOOL;
	static inline final MAT4 = ShaderShape.MAT4;
	static inline final FLOATS = ShaderShape.FLOATS;
	static inline final INTEGERS = ShaderShape.INTEGERS;

	// What was written, by handle: each element's components as written, whatever the layout; and the same by the handle's id, which a
	// write reads (the map is for iterating over them).
	@:allow(helix.services.shaders)
	final written = new haxe.ds.ObjectMap<ShaderUniform, helix.services.shaders.ShaderLayout.ShaderWritten>();
	final writtenById:Array<Null<helix.services.shaders.ShaderLayout.ShaderWritten>> = [];
	// Whether the element the last element() returned was created by it, its components not yet written: a write of what an element
	// already contains then doesn't change anything.
	var fresh = false;

	// What was written through a handle, created the first time.
	function writtenFor(uniform:ShaderUniform):helix.services.shaders.ShaderLayout.ShaderWritten {
		var w = uniform.id < writtenById.length ? writtenById[uniform.id] : null;
		if (w == null) {
			written.set(uniform, w = new helix.services.shaders.ShaderLayout.ShaderWritten());
			while (writtenById.length <= uniform.id)
				writtenById.push(null);
			writtenById[uniform.id] = w;
		}
		return w;
	}

	// Forgets what was written through a handle, or through every handle.

	@:allow(helix.services.shaders)
	function forgetWritten(uniform:ShaderUniform):Void {
		written.remove(uniform);
		if (uniform.id < writtenById.length)
			writtenById[uniform.id] = null;
	}

	@:allow(helix.services.shaders)
	function forgetAllWritten():Void {
		written.clear();
		writtenById.resize(0);
	}

	// The shape of a handle's type where these write it, or null where it isn't declared (a write is then retained and checked when it
	// is).

	@:allow(helix.services.shaders)
	function shapeOf(uniform:ShaderUniform):Null<ShaderShape>
		return uniform.declared ? uniform.shape : null;

	// The elements a handle has where these write it, or -1 where it isn't declared.
	function elementCountOf(uniform:ShaderUniform):Int
		return uniform.declared ? uniform.elementCount : -1;

	// What a new element starts as before a write populates part of it: what these read there now.
	function initial(uniform:ShaderUniform, elementIndex:Int, values:Array<Float>):Void {}

	// Called after a write has placed an element's components: packs them.
	function changed(uniform:ShaderUniform, elementIndex:Int, values:Array<Float>):Void {}

	// The element a write populates, its type checked: the same array each time, as long as its type's components.
	function element(uniform:ShaderUniform, elementIndex:Int, method:String, kinds:Int):Array<Float> {
		var shape = shapeOf(uniform);
		var count = elementCountOf(uniform);
		if (shape != null && shape.kind & kinds == 0)
			throw 'shader values: $method can\'t write ${uniform.name}, a ${shape.type}';
		if (elementIndex < 0 || count >= 0 && elementIndex >= count)
			throw 'shader values: ${uniform.name} doesn\'t have an element $elementIndex (it has ${count < 0 ? 1 : count})';
		var size = shape == null ? 16 : shape.size;
		var w = writtenFor(uniform);
		while (w.elements.length <= elementIndex)
			w.elements.push(null);
		var e = w.elements[elementIndex];
		fresh = e == null || e.length != size;
		if (fresh) {
			e = [for (_ in 0...size) 0.];
			initial(uniform, elementIndex, e);
			w.elements[elementIndex] = e;
		}
		return e;
	}

	// writeFloats and writeInts: elements packed one after another, checked whole before any is written.
	function writeMany(uniform:ShaderUniform, values:Array<Float>, first:Int, method:String, kinds:Int):Void {
		var shape = shapeOf(uniform);
		if (shape != null && shape.kind & kinds == 0)
			throw 'shader values: $method can\'t write ${uniform.name}, a ${shape.type}';
		var size = shape == null ? values.length : shape.size;
		if (size == 0 || values.length % size != 0)
			throw 'shader values: ${values.length} numbers provided to $method for ${uniform.name}, not a whole number of ${shape.type}s';
		var count = elementCountOf(uniform),
			elements = Std.int(values.length / size);
		if (first < 0 || count >= 0 && first + elements > count)
			throw 'shader values: $method writes ${uniform.name}\'s elements $first to ${first + elements - 1}, past its $count';
		for (k in 0...elements) {
			var e = element(uniform, first + k, method, kinds);
			var same = !fresh;
			for (i in 0...size)
				if (e[i] != values[k * size + i]) {
					e[i] = values[k * size + i];
					same = false;
				}
			if (!same)
				changed(uniform, first + k, e);
		}
	}

	// Adopts another values' written elements as these values' own: a material's values replayed into a variant's.

	@:allow(helix.services.shaders)
	function copyWritten(from:ShaderUniformValues):Void
		for (uniform => w in from.written)
			for (index => e in w.elements)
				if (e != null)
					writeElement(uniform, index, e);

	// Writes one element as provided, as a write method would; a retained value the declared type can't accept is logged and discarded.

	@:allow(helix.services.shaders)
	function writeElement(uniform:ShaderUniform, elementIndex:Int, values:Array<Float>):Void {
		var shape = shapeOf(uniform), count = elementCountOf(uniform);
		if (shape != null && (values.length < shape.size || count >= 0 && elementIndex >= count)) {
			helix.log.Log.warn('shader values: a value retained for ${uniform.name} doesn\'t fit its ${shape.type}; discarded', "shaders");
			return;
		}
		var size = shape == null ? values.length : shape.size;
		var w = writtenFor(uniform);
		while (w.elements.length <= elementIndex)
			w.elements.push(null);
		var e = values.slice(0, size);
		w.elements[elementIndex] = e;
		changed(uniform, elementIndex, e);
	}
}
