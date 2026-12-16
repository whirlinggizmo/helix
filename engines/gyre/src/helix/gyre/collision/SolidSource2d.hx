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

	// The tile layers that moved in the step, and their moves, written by findMoved.
	final movedTiles:Array<TileLayer2d> = [];
	final moves:Array<SolidMove2d> = [];

	function new() {}

	// Reads where the solids are.
	function place():Void {}

	// How the solids in a scene's layers moved since the last step, once a step after place.
	function follow(scene:Scene):Void {}

	// Writes the tile layers of a layer that moved in the step, and their moves, and returns their count.
	function findMoved(layer:SceneLayer2d):Int
		return 0;

	// The move in the step of the tile layer a body stands on at a cell, or null when the layer didn't move or the cell is empty.
	function moveUnder(layer:SceneLayer2d, tiles:TileLayer2d, column:Int, row:Int):Null<SolidMove2d>
		return null;

	// Adds the shapes that a box reaches to the motion's (Motion2d.add).
	function gather(layer:SceneLayer2d, left:Float, top:Float, right:Float, bottom:Float):Void {}

	// Writes the part of a ray that may meet something, or false without one.
	function clip(layer:SceneLayer2d, x:Float, y:Float, dx:Float, dy:Float):Bool
		return false;
}
