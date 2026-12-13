package helix.gyre;

/** Represents the geometry of a `Collider2d` or a `Body2d`, its middle at the collider's node: `CircleShape` or `RectangleShape`.

	A shape is the geometry alone. A collider places it in the layer, with the rules of what it stops. One shape may be shared by many
	colliders, as a mesh is by many models, and a change of its size moves each of them. It is in the node's units, so the node's scale
	applies. */
abstract class ColliderShape2d {
	// Changed each time a size changes, so the colliders using the shape place it again.
	var changes = 0;

	function new() {}

	// The shape placed in the layer's units, from the collider's world matrix (Collider2d.a to ty).
	abstract function place(collider:Collider2d):Void;
}
