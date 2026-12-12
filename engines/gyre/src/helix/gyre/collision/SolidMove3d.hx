package helix.gyre.collision;

/** How a solid collider moved in a step: its world matrix at the last step, and the move from that matrix to its matrix now, which a
	place moved with it is transformed by. The matrices are affine: three axes' columns and a translation. */
@:noCompletion
@:allow(helix.gyre)
class SolidMove3d {
	// Whether the matrix at the last step is known: false until the solid's first step in its layer.
	var known = false;
	// The world matrix at the last step: its columns, then its translation.
	final last:Array<Float> = [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0];
	// Whether the solid moved in the step executing, and how: from its matrix before to its matrix now, and whether without a turn.
	var moved = false;
	var plain = true;
	final by:Array<Float> = [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0];
	// Where its middle was at the last step, when it moved.
	var fromX = 0.;
	var fromY = 0.;
	var fromZ = 0.;

	function new() {}

	// The matrix at the last step forgotten, so the next step doesn't move anything.
	function forget():Void {
		known = false;
		moved = false;
	}

	// The move since the last step, from the world matrix now: not moved when the matrix at the last step isn't known, or the solid
	// isn't tested.
	function follow(collider:Collider3d, tested:Bool):Void {
		moved = false;
		var now0 = collider.xx,
			now1 = collider.xy,
			now2 = collider.xz,
			now3 = collider.yx,
			now4 = collider.yy,
			now5 = collider.yz;
		var now6 = collider.zx,
			now7 = collider.zy,
			now8 = collider.zz,
			now9 = collider.tx,
			now10 = collider.ty,
			now11 = collider.tz;
		var l = last;
		fromX = l[9];
		fromY = l[10];
		fromZ = l[11];
		var turned = now0 != l[0] || now1 != l[1] || now2 != l[2] || now3 != l[3] || now4 != l[4] || now5 != l[5] || now6 != l[6] || now7 != l[7]
			|| now8 != l[8];
		if (known && tested && (turned || now9 != l[9] || now10 != l[10] || now11 != l[11])) {
			if (!turned) {
				// Moved without a turn: exactly.
				plain = true;
				by[0] = by[4] = by[8] = 1;
				by[1] = by[2] = by[3] = by[5] = by[6] = by[7] = 0;
				by[9] = now9 - l[9];
				by[10] = now10 - l[10];
				by[11] = now11 - l[11];
				moved = true;
			} else if (invertLast()) {
				// The move is the last matrix's inverse, then the matrix now.
				plain = false;
				var i = inverse;
				for (column in 0...3) {
					var a = i[column * 3],
						b = i[column * 3 + 1],
						c = i[column * 3 + 2];
					by[column * 3] = now0 * a + now3 * b + now6 * c;
					by[column * 3 + 1] = now1 * a + now4 * b + now7 * c;
					by[column * 3 + 2] = now2 * a + now5 * b + now8 * c;
				}
				var a = i[9], b = i[10], c = i[11];
				by[9] = now0 * a + now3 * b + now6 * c + now9;
				by[10] = now1 * a + now4 * b + now7 * c + now10;
				by[11] = now2 * a + now5 * b + now8 * c + now11;
				moved = true;
			}
		}
		l[0] = now0;
		l[1] = now1;
		l[2] = now2;
		l[3] = now3;
		l[4] = now4;
		l[5] = now5;
		l[6] = now6;
		l[7] = now7;
		l[8] = now8;
		l[9] = now9;
		l[10] = now10;
		l[11] = now11;
		known = true;
	}

	// The last matrix's inverse, shared, written by invertLast.
	static final inverse:Array<Float> = [for (_ in 0...12) 0.];

	// The last matrix inverted into inverse: false when it can't be.
	function invertLast():Bool {
		var m = last;
		var a = m[0], b = m[1], c = m[2], d = m[3], e = m[4], f = m[5], g = m[6], h = m[7], k = m[8];
		var c0 = e * k - f * h, c1 = f * g - d * k, c2 = d * h - e * g;
		var determinant = a * c0 + b * c1 + c * c2;
		if (!(determinant != 0) || !WorldShape3d.finite(determinant))
			return false;
		var i = inverse, s = 1 / determinant;
		// By columns: column j contains row j of the adjugate's transpose.
		i[0] = c0 * s;
		i[1] = (c * h - b * k) * s;
		i[2] = (b * f - c * e) * s;
		i[3] = c1 * s;
		i[4] = (a * k - c * g) * s;
		i[5] = (c * d - a * f) * s;
		i[6] = c2 * s;
		i[7] = (b * g - a * h) * s;
		i[8] = (a * e - b * d) * s;
		var x = m[9], y = m[10], z = m[11];
		i[9] = -(i[0] * x + i[3] * y + i[6] * z);
		i[10] = -(i[1] * x + i[4] * y + i[7] * z);
		i[11] = -(i[2] * x + i[5] * y + i[8] * z);
		return true;
	}

	// A place's x moved with the solid.
	inline function moveX(x:Float, y:Float, z:Float):Float
		return by[0] * x + by[3] * y + by[6] * z + by[9];

	// A place's y moved with the solid.
	inline function moveY(x:Float, y:Float, z:Float):Float
		return by[1] * x + by[4] * y + by[7] * z + by[10];

	// A place's z moved with the solid.
	inline function moveZ(x:Float, y:Float, z:Float):Float
		return by[2] * x + by[5] * y + by[8] * z + by[11];
}
