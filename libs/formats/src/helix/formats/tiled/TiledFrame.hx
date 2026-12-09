package helix.formats.tiled;

/** Represents one frame of an animated tile: the tile shown and for how long. */
class TiledFrame {
	/** Gets the id of the tile shown, in the animated tile's tileset. */
	public final tileId:Int;

	/** Gets how long the tile is shown, in seconds. */
	public final duration:Float;

	@:allow(helix.formats.tiled)
	function new(tileId:Int, duration:Float) {
		this.tileId = tileId;
		this.duration = duration;
	}
}
