package helix.gyre;

import helix.gyre.collision.WorldShape3d;

/** Represents the geometry of a `Collider3d`, its middle at the collider's node: `SphereShape`, `BoxShape`, `CapsuleShape3d` or
	`MeshShape3d`. A `Body3d` accepts a `BodyShape3d`, which a mesh isn't.

	A shape is the geometry alone. A collider places it in the layer, with the rules of what it stops. One shape may be shared by many
	colliders, as a mesh is by many models, and a change of its size moves each of them. It is in the node's units, so the node's scale
	applies. */
abstract class ColliderShape3d {
	// Changed each time a size changes, so the colliders using the shape place it again.
	var changes = 0;

	function new() {}

	// The count of changes, read once a step by each collider using the shape.
	function revision():Int
		return changes;

	// The shape placed in the layer's units, from the collider's world matrix (Collider3d.xx to tz) and the lengths of its axes.
	abstract function place(collider:Collider3d, lx:Float, ly:Float, lz:Float):Void;

	// Writes the shapes of a collider whose box is its triangles' (WorldShape3d.MESH) that a box reaches to a list from an index, and
	// returns the list's count: the shapes of a pool, each reused at its place in the list (MeshShape3d).
	function gather(collider:Collider3d, left:Float, bottom:Float, back:Float, right:Float, top:Float, front:Float, out:Array<WorldShape3d>, count:Int,
			pool:Int):Int
		return count;

	// Writes the shapes of such a collider that a segment from x, y, z by dx, dy, dz reaches, as gather.
	function gatherAlong(collider:Collider3d, x:Float, y:Float, z:Float, dx:Float, dy:Float, dz:Float, out:Array<WorldShape3d>, count:Int, pool:Int):Int
		return count;
}
