package helix.geometry;

/** Represents an axis-aligned box in 2 dimensions: its least and greatest coordinate on each axis.

	A new box is empty (its least coordinates past its greatest), so expanding it by a first point sets it to that point. `set`,
	`copyFrom`, `makeEmpty` and `expand` change this box and return it. `union` and `intersection` write their result into an optional
	out, the last argument, and return it: a new box when it is omitted, this one remaining unchanged; the out may be this box or the
	other. Its space is its maker's. */
class Aabb2D {
	/** Gets or sets the least x coordinate; infinity while empty. */
	public var minX:Float = Math.POSITIVE_INFINITY;

	/** Gets or sets the greatest x coordinate; minus infinity while empty. */
	public var maxX:Float = Math.NEGATIVE_INFINITY;

	/** Gets or sets the least y coordinate; infinity while empty. */
	public var minY:Float = Math.POSITIVE_INFINITY;

	/** Gets or sets the greatest y coordinate; minus infinity while empty. */
	public var maxY:Float = Math.NEGATIVE_INFINITY;

	/** Creates an empty box. */
	public function new() {}

	/** Sets the box's coordinates.

		@param minX  The least x coordinate.
		@param minY  The least y coordinate.
		@param maxX  The greatest x coordinate.
		@param maxY  The greatest y coordinate.
		@return  This box. */
	public function set(minX:Float, minY:Float, maxX:Float, maxY:Float):Aabb2D {
		this.minX = minX;
		this.maxX = maxX;
		this.minY = minY;
		this.maxY = maxY;
		return this;
	}

	/** Sets the box to empty: it doesn't contain any point.

		@return  This box. */
	public function makeEmpty():Aabb2D {
		minX = Math.POSITIVE_INFINITY;
		maxX = Math.NEGATIVE_INFINITY;
		minY = Math.POSITIVE_INFINITY;
		maxY = Math.NEGATIVE_INFINITY;
		return this;
	}

	/** Sets the box's coordinates to another box's.

		@param other  The box to copy.
		@return  This box. */
	public function copyFrom(other:Aabb2D):Aabb2D {
		minX = other.minX;
		maxX = other.maxX;
		minY = other.minY;
		maxY = other.maxY;
		return this;
	}

	/** Gets a value indicating whether the box doesn't contain anything: its least coordinate is past its greatest on an axis, as when
		created or emptied (`makeEmpty`). */
	public var isEmpty(get, never):Bool;

	function get_isEmpty():Bool
		return !(minX <= maxX) || !(minY <= maxY);

	/** Gets the width, maxX - minX; 0 while empty. */
	public var width(get, never):Float;

	function get_width():Float
		return isEmpty ? 0 : maxX - minX;

	/** Gets the height, maxY - minY; 0 while empty. */
	public var height(get, never):Float;

	function get_height():Float
		return isEmpty ? 0 : maxY - minY;

	/** Gets the center's x coordinate; NaN while empty. */
	public var centerX(get, never):Float;

	function get_centerX():Float
		return isEmpty ? Math.NaN : (minX + maxX) / 2;

	/** Gets the center's y coordinate; NaN while empty. */
	public var centerY(get, never):Float;

	function get_centerY():Float
		return isEmpty ? Math.NaN : (minY + maxY) / 2;

	/** Grows the box to contain a point.

		@param x  The point's x coordinate.
		@param y  The point's y coordinate.
		@return  This box. */
	public function expand(x:Float, y:Float):Aabb2D {
		if (x < minX)
			minX = x;
		if (x > maxX)
			maxX = x;
		if (y < minY)
			minY = y;
		if (y > maxY)
			maxY = y;
		return this;
	}

	/** Returns the smallest box containing this box and another.

		An empty box doesn't add anything: the union with one is the other box.
		@param other  The other box.
		@param out  Optional. The box to populate; a new one when omitted. It may be this box or the other.
		@return  The union. */
	public function union(other:Aabb2D, ?out:Aabb2D):Aabb2D {
		if (out == null)
			out = new Aabb2D();
		if (other.isEmpty)
			return out.copyFrom(this);
		return out.set(minX < other.minX ? minX : other.minX, minY < other.minY ? minY : other.minY, maxX > other.maxX ? maxX : other.maxX,
			maxY > other.maxY ? maxY : other.maxY);
	}

	/** Returns whether a point is in the box, its edges included.

		@param x  The point's x coordinate.
		@param y  The point's y coordinate.
		@return  True when the point is in the box; false for an empty box. */
	public function contains(x:Float, y:Float):Bool
		return x >= minX && x <= maxX && y >= minY && y <= maxY;

	/** Returns where this box and another overlap: a box without width or height where they only touch, an empty one where they don't.

		@param other  The other box.
		@param out  Optional. The box to populate; a new one when omitted. It may be this box or the other.
		@return  The overlap. */
	public function intersection(other:Aabb2D, ?out:Aabb2D):Aabb2D {
		if (out == null)
			out = new Aabb2D();
		if (!intersects(other))
			return out.makeEmpty();
		return out.set(minX > other.minX ? minX : other.minX, minY > other.minY ? minY : other.minY, maxX < other.maxX ? maxX : other.maxX,
			maxY < other.maxY ? maxY : other.maxY);
	}

	/** Returns whether the box and another overlap, touching edges included.

		@param other  The other box.
		@return  True when they overlap; false when either is empty. */
	public function intersects(other:Aabb2D):Bool
		return !isEmpty && !other.isEmpty && minX <= other.maxX && other.minX <= maxX && minY <= other.maxY && other.minY <= maxY;
}
