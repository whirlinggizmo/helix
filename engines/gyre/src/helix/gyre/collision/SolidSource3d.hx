package helix.gyre.collision;

/** What else than colliders is solid in a 3D layer, installed by what it is, so an application without it doesn't include it: the seam
	a level's triangles are added through. Each of its solids is a shape (`WorldShape3d`) whose owner is null, gathered around a moving
	body and met by its sweeps, by a ray and by a query, as a collider's shape is. It meets every collider whose mask includes group 1,
	and it doesn't move a body standing on it: it doesn't move with a step. */
@:noCompletion
@:allow(helix.gyre)
class SolidSource3d {
	// Half the side of the smallest part, in the layer's units, or infinite without one: how far a move is tested at once.
	var smallest = Math.POSITIVE_INFINITY;

	// The part of a ray that may meet something, written by clip.
	var clipStart = 0.;
	var clipEnd = 0.;

	function new() {}

	// Reads where the solids are.
	function place():Void {}

	// Adds the shapes that a box reaches to the motion's (Motion3d.add).
	function gather(layer:Layer3d, left:Float, bottom:Float, back:Float, right:Float, top:Float, front:Float):Void {}

	// Writes the part of a ray that may meet something, or false without one.
	function clip(layer:Layer3d, x:Float, y:Float, z:Float, dx:Float, dy:Float, dz:Float):Bool
		return false;
}
