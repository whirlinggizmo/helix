package helix.gyre;

/** Represents where a ray meets something solid (`SceneLayer2d.castRay`): a collider or a tile, the place, the surface's normal there and how
	far along the ray. */
class ColliderHit2d {
	/** Creates a hit at the origin. */
	public function new() {}

	/** Gets or sets the collider, or null for a tile. */
	public var collider:Null<Collider2d> = null;

	/** Gets or sets the tile's layer, or null for a collider. */
	public var tileLayer:Null<TileLayer2d> = null;

	/** Gets or sets the tile's column in its layer, as `TileLayer2d.getCell` accepts it. 0 for a collider. */
	public var column:Int = 0;

	/** Gets or sets the tile's row in its layer. 0 for a collider. */
	public var row:Int = 0;

	/** Gets or sets the place's x, in the layer's units. */
	public var x:Float = 0;

	/** Gets or sets the place's y, in the layer's units. */
	public var y:Float = 0;

	/** Gets or sets the x of the surface's normal, which points out of the surface and has a length of 1. */
	public var normalX:Float = 0;

	/** Gets or sets the y of the surface's normal. -1 is a floor's. */
	public var normalY:Float = 0;

	/** Gets or sets the distance from the ray's start, in the layer's units. */
	public var distance:Float = 0;
}
