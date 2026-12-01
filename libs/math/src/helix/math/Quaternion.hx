package helix.math;

/** Represents a rotation in 3 dimensions, as a unit quaternion.

	Two rotations blend along the shortest arc (`slerp`), which matrices can't do, so an animation's rotations are stored as these and
	converted to a matrix to draw. A static `fromX` creates a rotation, and `slerp`, `nlerp` and `compose` create one from others. Each
	of those, and each operation on a rotation (`append`, `invert`, `normalize`, `transformPoint`, `toMatrix`), writes its result into an
	optional out, the last argument, and returns it. Without one it creates a new result and this rotation remains unchanged; provided
	this rotation, it works in place (`q.normalize(q)`). The out may be this rotation or any other argument, and calls chain through what
	each returns. `set`, `copyFrom` and `makeIdentity` change this rotation and return it. It uses `Trig`, so a rotation is computed
	identically on every target. Space is right-handed with +y up, as every 3D type here.

	```haxe
	var turn = Quaternion.fromAxisAngle(0, 1, 0, Math.PI / 2);
	var halfway = Quaternion.slerp(from, turn, .5);
	var facing = turn.transformPoint(0, 0, -1);
	``` */
@:structInit
class Quaternion {
	/** Gets or sets the quaternion's x, the axis's x scaled by the sine of half the angle. */
	public var x:Float;

	/** Gets or sets the quaternion's y. */
	public var y:Float;

	/** Gets or sets the quaternion's z. */
	public var z:Float;

	/** Gets or sets the quaternion's w, the cosine of half the angle. */
	public var w:Float;

	/** Creates a rotation, the identity unless the quaternion is provided.

		@param x  Optional. The quaternion's x; defaults to 0.
		@param y  Optional. The quaternion's y; defaults to 0.
		@param z  Optional. The quaternion's z; defaults to 0.
		@param w  Optional. The quaternion's w; defaults to 1. */
	public function new(x = 0., y = 0., z = 0., w = 1.) {
		set(x, y, z, w);
	}

	/** Returns a turn around an axis.

		An axis of length 0 produces the identity.
		@param axisX  The axis's x; it needn't be of length 1.
		@param axisY  The axis's y.
		@param axisZ  The axis's z.
		@param radians  The angle, counterclockwise looking down the axis toward the origin.
		@param out  Optional. The rotation to populate; a new one when omitted.
		@return  The rotation. */
	public static function fromAxisAngle(axisX:Float, axisY:Float, axisZ:Float, radians:Float, ?out:Quaternion):Quaternion {
		var ax = real(axisX), ay = real(axisY), az = real(axisZ);
		var length = Math.sqrt(ax * ax + ay * ay + az * az);
		if (length == 0)
			return result(out, 0, 0, 0, 1);
		var half = Trig.turn(real(radians) / 2), sin = half.sin / length;
		return result(out, ax * sin, ay * sin, az * sin, half.cos);
	}

	/** Returns the rotation of three turns around x, y and z, each around the world's axes.

		@param pitch  The turn around x, in radians.
		@param yaw  The turn around y, in radians.
		@param roll  The turn around z, in radians.
		@param order  Optional. The order the turns are applied in; defaults to `ZYX`: around x, then y, then z.
		@param out  Optional. The rotation to populate; a new one when omitted.
		@return  The rotation. */
	public static function fromEuler(pitch:Float, yaw:Float, roll:Float, order = EulerOrder.ZYX, ?out:Quaternion):Quaternion {
		var x = Trig.turn(real(pitch) / 2),
			y = Trig.turn(real(yaw) / 2),
			z = Trig.turn(real(roll) / 2);
		var cx = x.cos, sx = x.sin, cy = y.cos, sy = y.sin, cz = z.cos, sz = z.sin;
		// Each order's product of the three turns differs from the others' by four signs alone.
		var px, py, pz, pw;
		switch order {
			case ZYX:
				px = -1.;
				py = 1.;
				pz = -1.;
				pw = 1.;
			case XYZ:
				px = 1.;
				py = -1.;
				pz = 1.;
				pw = -1.;
			case YXZ:
				px = 1.;
				py = -1.;
				pz = -1.;
				pw = 1.;
			case ZXY:
				px = -1.;
				py = 1.;
				pz = 1.;
				pw = -1.;
			case YZX:
				px = 1.;
				py = 1.;
				pz = -1.;
				pw = -1.;
			case XZY:
				px = -1.;
				py = -1.;
				pz = 1.;
				pw = 1.;
		}
		return result(out, sx * cy * cz
			+ px * (cx * sy * sz), cx * sy * cz
			+ py * (sx * cy * sz), cx * cy * sz
			+ pz * (sx * sy * cz),
			cx * cy * cz
			+ pw * (sx * sy * sz));
	}

	/** Returns the rotation that turns -z to face a direction, +y maintained as near to up as it can be.

		A direction of length 0 produces the identity; an up along the direction is replaced by another axis.
		@param forwardX  The direction to face's x; it needn't be of length 1.
		@param forwardY  The direction's y.
		@param forwardZ  The direction's z.
		@param upX  Optional. Up's x; defaults to 0.
		@param upY  Optional. Up's y; defaults to 1.
		@param upZ  Optional. Up's z; defaults to 0.
		@param out  Optional. The rotation to populate; a new one when omitted.
		@return  The rotation. */
	public static function fromLookRotation(forwardX:Float, forwardY:Float, forwardZ:Float, upX = 0., upY = 1., upZ = 0., ?out:Quaternion):Quaternion {
		var fx = real(forwardX), fy = real(forwardY), fz = real(forwardZ);
		var length = Math.sqrt(fx * fx + fy * fy + fz * fz);
		if (length == 0)
			return result(out, 0, 0, 0, 1);
		// Its own axes: z the way back, x right, y up.
		var zx = -fx / length, zy = -fy / length, zz = -fz / length;
		var ux = real(upX), uy = real(upY), uz = real(upZ);
		var xx = uy * zz - uz * zy,
			xy = uz * zx - ux * zz,
			xz = ux * zy - uy * zx;
		length = Math.sqrt(xx * xx + xy * xy + xz * xz);
		if (length == 0) {
			// Up along the direction, or of length 0: +y, or facing straight up or down, the up a turn from level would produce, -z
			// below, +z above.
			if (zx == 0 && zz == 0) {
				ux = 0;
				uy = 0;
				uz = -zy;
			} else {
				ux = 0;
				uy = 1;
				uz = 0;
			}
			xx = uy * zz - uz * zy;
			xy = uz * zx - ux * zz;
			xz = ux * zy - uy * zx;
			length = Math.sqrt(xx * xx + xy * xy + xz * xz);
		}
		xx /= length;
		xy /= length;
		xz /= length;
		return fromBasis(xx, xy, xz, zy * xz - zz * xy, zz * xx - zx * xz, zx * xy - zy * xx, zx, zy, zz, out);
	}

	/** Returns the shortest turn from one direction to another.

		Opposite directions produce half a turn around an axis square to them. A direction of length 0 produces the identity.
		@param from  The first direction; it needn't be of length 1.
		@param to  The second direction.
		@param out  Optional. The rotation to populate; a new one when omitted.
		@return  The rotation. */
	public static function fromBetween(from:Vector3, to:Vector3, ?out:Quaternion):Quaternion {
		var ax = real(from.x),
			ay = real(from.y),
			az = real(from.z),
			bx = real(to.x),
			by = real(to.y),
			bz = real(to.z);
		var lengths = Math.sqrt((ax * ax + ay * ay + az * az) * (bx * bx + by * by + bz * bz));
		if (lengths == 0)
			return result(out, 0, 0, 0, 1);
		// Half way between the two, as a quaternion: their cross product and the product of their lengths plus their dot product.
		var cx = ay * bz - az * by,
			cy = az * bx - ax * bz,
			cz = ax * by - ay * bx,
			w = lengths + ax * bx + ay * by + az * bz;
		var length = Math.sqrt(cx * cx + cy * cy + cz * cz + w * w);
		if (length > lengths * 1e-12)
			return result(out, cx / length, cy / length, cz / length, w / length);
		// Opposite: a half turn around +y orthogonalized against the first, or around +x when the first is along y.
		var la = Math.sqrt(ax * ax + ay * ay + az * az);
		ax /= la;
		ay /= la;
		az /= la;
		var px = -ay * ax, py = 1 - ay * ay, pz = -ay * az;
		if (ax == 0 && az == 0) {
			px = 1;
			py = 0;
			pz = 0;
		}
		length = Math.sqrt(px * px + py * py + pz * pz);
		return result(out, px / length, py / length, pz / length, 0);
	}

	/** Returns the rotation of a matrix that is a rotation alone.

		A matrix with a scale or a shear produces a quaternion that isn't a rotation. See `Matrix4.getRotation` for a matrix with a
		scale.

		@param matrix  The rotation matrix: its three axes of length 1 and square to one another.
		@param out  Optional. The rotation to populate; a new one when omitted.
		@return  The rotation. */
	public static function fromRotationMatrix(matrix:Matrix4, ?out:Quaternion):Quaternion {
		return inline fromBasis(matrix.m0, matrix.m1, matrix.m2, matrix.m4, matrix.m5, matrix.m6, matrix.m8, matrix.m9, matrix.m10, out);
	}

	/** Returns the rotation part way from one rotation to another along the shortest arc, at an even speed (slerp).

		@param from  The rotation at 0.
		@param to  The rotation at 1.
		@param amount  How far, 0 to 1; outside it the turn proceeds past either end.
		@param out  Optional. The rotation to populate; a new one when omitted. It may be from or to.
		@return  The rotation. */
	public static function slerp(from:Quaternion, to:Quaternion, amount:Float, ?out:Quaternion):Quaternion {
		var ax = real(from.x),
			ay = real(from.y),
			az = real(from.z),
			aw = real(from.w);
		var bx = real(to.x), by = real(to.y), bz = real(to.z), bw = real(to.w);
		var cos = ax * bx + ay * by + az * bz + aw * bw;
		// q and -q are the same rotation; the one nearer from is the shorter way.
		if (cos < 0) {
			cos = -cos;
			bx = -bx;
			by = -by;
			bz = -bz;
			bw = -bw;
		}
		var amount = real(amount);
		if (cos > 1 - 1e-9) {
			// So near that a straight line between them is the arc, to the last bit; and the sine below would be all rounding.
			if (out == null)
				out = new Quaternion();
			return out.set(ax + (bx - ax) * amount, ay + (by - ay) * amount, az + (bz - az) * amount, aw + (bw - aw) * amount).normalize(out);
		}
		// The angle's sine is the square root of 1 less its cosine squared.
		var angle = Trig.acosAcute(cos),
			sin = Math.sqrt((1 - cos) * (1 + cos));
		// The angle is from 0 to pi/2, and so is each part of it between the two rotations.
		var between = amount >= 0 && amount <= 1;
		inline function sine(x:Float):Float
			return between ? Trig.sinAcute(x) : Trig.sin(x);
		var a = sine((1 - amount) * angle) / sin,
			b = sine(amount * angle) / sin;
		return result(out, ax * a + bx * b, ay * a + by * b, az * a + bz * b, aw * a + bw * b);
	}

	/** Returns the rotation part way from one rotation to another along the shortest arc, faster than `slerp` but at an uneven speed
		(nlerp).

		@param from  The rotation at 0.
		@param to  The rotation at 1.
		@param amount  How far, 0 to 1.
		@param out  Optional. The rotation to populate; a new one when omitted. It may be from or to.
		@return  The rotation. */
	public static function nlerp(from:Quaternion, to:Quaternion, amount:Float, ?out:Quaternion):Quaternion {
		var ax = real(from.x),
			ay = real(from.y),
			az = real(from.z),
			aw = real(from.w);
		var bx = real(to.x), by = real(to.y), bz = real(to.z), bw = real(to.w);
		if (ax * bx + ay * by + az * bz + aw * bw < 0) {
			bx = -bx;
			by = -by;
			bz = -bz;
			bw = -bw;
		}
		var amount = real(amount);
		if (out == null)
			out = new Quaternion();
		return out.set(ax + (bx - ax) * amount, ay + (by - ay) * amount, az + (bz - az) * amount, aw + (bw - aw) * amount).normalize(out);
	}

	/** Returns the rotation on a curve from one rotation to another, the curve departing and arriving along two tangents (a cubic
		Hermite curve, as glTF's CUBICSPLINE animation uses).

		@param from  The rotation at 0.
		@param fromTangent  The tangent departing `from`, four numbers stored in a quaternion.
		@param to  The rotation at 1.
		@param toTangent  The tangent arriving at `to`, four numbers stored in a quaternion.
		@param amount  How far along, 0 to 1.
		@param out  Optional. The rotation to populate; a new one when omitted. It may be any of the four.
		@return  The rotation, of length 1. */
	public static function hermite(from:Quaternion, fromTangent:Quaternion, to:Quaternion, toTangent:Quaternion, amount:Float, ?out:Quaternion):Quaternion {
		var x = Interpolate.hermite(from.x, fromTangent.x, to.x, toTangent.x, amount),
			y = Interpolate.hermite(from.y, fromTangent.y, to.y, toTangent.y, amount),
			z = Interpolate.hermite(from.z, fromTangent.z, to.z, toTangent.z, amount),
			w = Interpolate.hermite(from.w, fromTangent.w, to.w, toTangent.w, amount);
		if (out == null)
			out = new Quaternion();
		return out.set(x, y, z, w).normalize(out);
	}

	/** Returns one rotation followed by another.

		@param first  The rotation applied first.
		@param second  The rotation applied after it.
		@param out  Optional. The rotation to populate; a new one when omitted. It may be first or second.
		@return  The rotation. */
	public static function compose(first:Quaternion, second:Quaternion, ?out:Quaternion):Quaternion {
		// The Hamilton product second first: turning by it turns by first, then by second.
		var ax = real(second.x),
			ay = real(second.y),
			az = real(second.z),
			aw = real(second.w);
		var bx = real(first.x),
			by = real(first.y),
			bz = real(first.z),
			bw = real(first.w);
		return result(out, ax * bw
			+ aw * bx
			+ ay * bz
			- az * by, ay * bw
			+ aw * by
			+ az * bx
			- ax * bz, az * bw
			+ aw * bz
			+ ax * by
			- ay * bx,
			aw * bw
			- ax * bx
			- ay * by
			- az * bz);
	}

	/** Sets the quaternion's four numbers, as they are; `normalize` converts them to a rotation if they aren't one.

		@param x  The x.
		@param y  The y.
		@param z  The z.
		@param w  The w.
		@return  This rotation. */
	public function set(x:Float, y:Float, z:Float, w:Float):Quaternion {
		this.x = real(x);
		this.y = real(y);
		this.z = real(z);
		this.w = real(w);
		return this;
	}

	/** Sets this rotation to another's.

		@param other  The rotation to copy.
		@return  This rotation. */
	public function copyFrom(other:Quaternion):Quaternion {
		return set(other.x, other.y, other.z, other.w);
	}

	/** Returns a separate rotation with this one's quaternion.

		@param out  Optional. The rotation to populate; a new one when omitted.
		@return  The copy. */
	public function copy(?out:Quaternion):Quaternion {
		return result(out, x, y, z, w);
	}

	/** Sets this to the rotation that doesn't turn anything.

		@return  This rotation. */
	public function makeIdentity():Quaternion {
		return set(0, 0, 0, 1);
	}

	/** Returns this rotation followed by another.

		@param other  The rotation applied after this one.
		@param out  Optional. The rotation to populate; a new one when omitted. It may be this rotation or the other.
		@return  The rotation. */
	public function append(other:Quaternion, ?out:Quaternion):Quaternion {
		return compose(this, other, out);
	}

	/** Returns another rotation followed by this one.

		@param other  The rotation applied before this one.
		@param out  Optional. The rotation to populate; a new one when omitted. It may be this rotation or the other.
		@return  The rotation. */
	public function prepend(other:Quaternion, ?out:Quaternion):Quaternion {
		return compose(other, this, out);
	}

	/** Returns the rotation that undoes this one.

		@param out  Optional. The rotation to populate; a new one when omitted. It may be this rotation.
		@return  The inverse. */
	public function invert(?out:Quaternion):Quaternion {
		return result(out, -x, -y, -z, w);
	}

	/** Returns the quaternion scaled to length 1, so it is a rotation again after numbers set by hand or many compositions.

		A quaternion of length 0 produces the identity.
		@param out  Optional. The rotation to populate; a new one when omitted. It may be this rotation.
		@return  The rotation. */
	public function normalize(?out:Quaternion):Quaternion {
		var x = real(this.x),
			y = real(this.y),
			z = real(this.z),
			w = real(this.w);
		var length = Math.sqrt(x * x + y * y + z * z + w * w);
		return length == 0 ? result(out, 0, 0, 0, 1) : result(out, x / length, y / length, z / length, w / length);
	}

	/** Returns a point turned by this rotation.

		@param x  The point's x.
		@param y  The point's y.
		@param z  The point's z.
		@param out  Optional. The vector to populate; a new one when omitted.
		@return  The turned point. */
	public function transformPoint(x:Float, y:Float, z:Float, ?out:Vector3):Vector3 {
		var px = real(x), py = real(y), pz = real(z);
		var qx = this.x, qy = this.y, qz = this.z, qw = this.w;
		// p + 2w (q x p) + 2 q x (q x p), the quaternion's x, y and z as the vector q.
		var tx = 2 * (qy * pz - qz * py),
			ty = 2 * (qz * px - qx * pz),
			tz = 2 * (qx * py - qy * px);
		var rx = px + qw * tx + qy * tz - qz * ty,
			ry = py + qw * ty + qz * tx - qx * tz,
			rz = pz + qw * tz + qx * ty - qy * tx;
		return out == null ? new Vector3(rx, ry, rz) : out.set(rx, ry, rz);
	}

	/** Returns the turns around x, y and z that `fromEuler` would create this rotation from, in an order.

		The turn applied second is from -pi / 2 to pi / 2, and the other two are from -pi to pi. Where the second turn is a quarter turn
		either way, the first and the last turn around the same axis: the last is 0 and the first contains the whole turn.
		@param order  Optional. The order the turns are applied in; defaults to `ZYX`: around x, then y, then z.
		@param out  Optional. The vector to write into: pitch in x, yaw in y, roll in z, in radians; a new one when omitted.
		@return  The angles. */
	public function toEuler(order = EulerOrder.ZYX, ?out:Vector3):Vector3 {
		var x = this.x, y = this.y, z = this.z, w = this.w;
		// The rotation's matrix, row then column.
		var m00 = 1 - 2 * (y * y + z * z),
			m01 = 2 * (x * y - w * z),
			m02 = 2 * (x * z + w * y),
			m10 = 2 * (x * y + w * z),
			m11 = 1 - 2 * (x * x + z * z),
			m12 = 2 * (y * z - w * x),
			m20 = 2 * (x * z - w * y),
			m21 = 2 * (y * z + w * x),
			m22 = 1 - 2 * (x * x + y * y);
		// The matrix is the product of a last turn around axis i, a second around j and a first around k: the seven parts the angles are
		// read from, named by their row and column among i, j and k, and whether i, j, k proceeds as x, y, z does (1) or against (-1).
		var ik, jk, kk, ij, ii, ji, jj, sign;
		switch order {
			case ZYX:
				ik = m20;
				jk = m10;
				kk = m00;
				ij = m21;
				ii = m22;
				ji = m12;
				jj = m11;
				sign = -1.;
			case XYZ:
				ik = m02;
				jk = m12;
				kk = m22;
				ij = m01;
				ii = m00;
				ji = m10;
				jj = m11;
				sign = 1.;
			case YXZ:
				ik = m12;
				jk = m02;
				kk = m22;
				ij = m10;
				ii = m11;
				ji = m01;
				jj = m00;
				sign = -1.;
			case ZXY:
				ik = m21;
				jk = m01;
				kk = m11;
				ij = m20;
				ii = m22;
				ji = m02;
				jj = m00;
				sign = 1.;
			case YZX:
				ik = m10;
				jk = m20;
				kk = m00;
				ij = m12;
				ii = m11;
				ji = m21;
				jj = m22;
				sign = 1.;
			case XZY:
				ik = m01;
				jk = m21;
				kk = m11;
				ij = m02;
				ii = m00;
				ji = m20;
				jj = m22;
				sign = -1.;
		}
		var cosSecond = Math.sqrt(kk * kk + jk * jk);
		var second = Trig.atan2(sign * ik, cosSecond), first, last;
		if (cosSecond < 1e-9) {
			// The second a quarter turn either way: the first and the last turn around one axis, so the first contains the whole turn.
			first = Trig.atan2(sign * ji, jj);
			last = 0.;
		} else {
			first = Trig.atan2(-sign * ij, ii);
			last = Trig.atan2(-sign * jk, kk);
		}
		var pitch, yaw, roll;
		switch order {
			case ZYX:
				pitch = first;
				yaw = second;
				roll = last;
			case XYZ:
				roll = first;
				yaw = second;
				pitch = last;
			case YXZ:
				roll = first;
				pitch = second;
				yaw = last;
			case ZXY:
				yaw = first;
				pitch = second;
				roll = last;
			case YZX:
				pitch = first;
				roll = second;
				yaw = last;
			case XZY:
				yaw = first;
				roll = second;
				pitch = last;
		}
		return out == null ? new Vector3(pitch, yaw, roll) : out.set(pitch, yaw, roll);
	}

	/** Gets the angle this rotation turns by, around whatever axis, in radians, 0 to pi. */
	public var angle(get, never):Float;

	function get_angle():Float {
		return 2 * Trig.atan2(Math.sqrt(x * x + y * y + z * z), Math.abs(w));
	}

	/** Returns the axis this rotation turns around. `angle` is the angle of the turn around the axis.

		@param out  Optional. The vector to populate; a new one when omitted.
		@return  The axis, of length 1; the x axis for a rotation that doesn't turn anything. */
	public function getAxis(?out:Vector3):Vector3 {
		var x = real(this.x), y = real(this.y), z = real(this.z);
		var length = Math.sqrt(x * x + y * y + z * z);
		if (length < 1e-9)
			return out == null ? new Vector3(1, 0, 0) : out.set(1, 0, 0);
		// q and -q are the same rotation; the one with w over 0 turns by `angle`, at most half a turn.
		if (w < 0)
			length = -length;
		return out == null ? new Vector3(x / length, y / length, z / length) : out.set(x / length, y / length, z / length);
	}

	/** Gets this quaternion's length, 1 for a rotation. */
	public var length(get, never):Float;

	function get_length():Float {
		var x = real(this.x),
			y = real(this.y),
			z = real(this.z),
			w = real(this.w);
		return Math.sqrt(x * x + y * y + z * z + w * w);
	}

	/** Returns whether this rotation and another turn the same way, within a tolerance on each of the quaternion's four numbers.

		A quaternion and its negative are the same rotation.
		@param other  The other rotation.
		@param tolerance  Optional. The most each number may differ by, multiplied by the larger number's size when that size is over 1;
			defaults to 0, exactly equal.
		@return  True when they are the same rotation. */
	public function equals(other:Quaternion, tolerance = 0.):Bool {
		return (MathTools.equals(x, other.x, tolerance)
			&& MathTools.equals(y, other.y, tolerance)
			&& MathTools.equals(z, other.z, tolerance)
			&& MathTools.equals(w, other.w, tolerance))
			|| (MathTools.equals(x, -other.x, tolerance)
				&& MathTools.equals(y, -other.y, tolerance)
				&& MathTools.equals(z, -other.z, tolerance)
				&& MathTools.equals(w, -other.w, tolerance));
	}

	/** Returns this quaternion's dot product with another: 1 or -1 for the same rotation, 0 for rotations half a turn apart.

		@param other  The other rotation.
		@return  The dot product. */
	public function dot(other:Quaternion):Float {
		return real(x) * other.x + real(y) * other.y + real(z) * other.z + real(w) * other.w;
	}

	/** Returns the angle between this rotation and another, in radians: how far one turns to become the other, the short way round.

		@param other  The other rotation.
		@return  The angle, 0 to pi. */
	public function angleTo(other:Quaternion):Float {
		var ax = real(x), ay = real(y), az = real(z), aw = real(w);
		var bx = real(other.x),
			by = real(other.y),
			bz = real(other.z),
			bw = real(other.w);
		// q and -q are the same rotation; the one nearer this one is the shorter way.
		if (ax * bx + ay * by + az * bz + aw * bw < 0) {
			bx = -bx;
			by = -by;
			bz = -bz;
			bw = -bw;
		}
		// The difference's length over the sum's is the tangent of a quarter of the angle, exact for the smallest angles where an
		// arccosine of the dot product loses them.
		var dx = ax - bx, dy = ay - by, dz = az - bz, dw = aw - bw;
		var sx = ax + bx, sy = ay + by, sz = az + bz, sw = aw + bw;
		return 4 * Trig.atan2(Math.sqrt(dx * dx + dy * dy + dz * dz + dw * dw), Math.sqrt(sx * sx + sy * sy + sz * sz + sw * sw));
	}

	/** Returns this rotation turned toward a target by at most a step, the short way round.

		The rotation reaches the target exactly. With a step of 0 or less, the rotation remains as it is.
		```haxe
		turret.rotation.rotateToward(aim, turnSpeed * dt, turret.rotation);
		```

		@param target  The rotation to turn toward.
		@param step  The most to turn by, in radians.
		@param out  Optional. The rotation to populate; a new one when omitted. It may be this rotation or the target.
		@return  The turned rotation. */
	public function rotateToward(target:Quaternion, step:Float, ?out:Quaternion):Quaternion {
		if (!(step > 0))
			return result(out, x, y, z, w);
		var angle = angleTo(target);
		if (angle <= step)
			return result(out, target.x, target.y, target.z, target.w);
		return slerp(this, target, step / angle, out);
	}

	/** Returns the rotation as a matrix.

		@param out  Optional. The matrix to write into; a new one when omitted.
		@return  The matrix. */
	public function toMatrix(?out:Matrix4):Matrix4 {
		return Matrix4.fromQuaternion(x, y, z, w, out);
	}

	// The rotation whose own x, y and z axes are these, each of length 1 and square to the others: raymath's QuaternionFromMatrix,
	// from the largest of the four parts, so every part is found without dividing by a small one.

	@:allow(helix.math)
	static function fromBasis(xx:Float, xy:Float, xz:Float, yx:Float, yy:Float, yz:Float, zx:Float, zy:Float, zz:Float, ?out:Quaternion):Quaternion {
		var w4 = xx + yy + zz,
			x4 = xx - yy - zz,
			y4 = yy - xx - zz,
			z4 = zz - xx - yy;
		var largest = w4, index = 0;
		if (x4 > largest) {
			largest = x4;
			index = 1;
		}
		if (y4 > largest) {
			largest = y4;
			index = 2;
		}
		if (z4 > largest) {
			largest = z4;
			index = 3;
		}
		var value = Math.sqrt(largest + 1) / 2, mult = .25 / value;
		return switch index {
			case 0: result(out, (yz - zy) * mult, (zx - xz) * mult, (xy - yx) * mult, value);
			case 1: result(out, value, (xy + yx) * mult, (zx + xz) * mult, (yz - zy) * mult);
			case 2: result(out, (xy + yx) * mult, value, (yz + zy) * mult, (zx - xz) * mult);
			case _: result(out, (zx + xz) * mult, (yz + zy) * mult, value, (xy - yx) * mult);
		}
	}

	// The out populated with a result its inputs were read for first: a new rotation when there isn't one.
	static inline function result(out:Null<Quaternion>, x:Float, y:Float, z:Float, w:Float):Quaternion
		return out == null ? new Quaternion(x, y, z, w) : out.set(x, y, z, w);

	// The interpreter retains an Int passed for a Float as an Int and multiplies two such as Ints, overflowing; dividing converts it to
	// a Float.
	static inline function real(value:Float):Float {
		#if eval
		return value / 1;
		#else
		return value;
		#end
	}
}
