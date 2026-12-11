package helix.gyre.collision;

/** What else than colliders is solid in a layer, installed by what it is (`SolidTiles2d`, by the first solid tile layer), so an
	application without it doesn't include it. */
@:noCompletion
@:allow(helix.gyre)
class SolidSource2d {
	// Half the side of the smallest part, in the layer's units, or infinite without one: how far a move is tested at once.
	var smallest = Math.POSITIVE_INFINITY;

	// The part of a ray that may meet something, written by clip.
	var clipStart = 0.;
	var clipEnd = 0.;

	function new() {}

	// Reads where the solids are.
	function place():Void {}

	// Adds the shapes that a box reaches to the motion's (Motion2d.add).
	function gather(layer:Layer2d, left:Float, top:Float, right:Float, bottom:Float):Void {}

	// Writes the part of a ray that may meet something, or false without one.
	function clip(layer:Layer2d, x:Float, y:Float, dx:Float, dy:Float):Bool
		return false;
}
