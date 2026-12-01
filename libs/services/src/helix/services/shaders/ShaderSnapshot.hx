package helix.services.shaders;

import haxe.io.Bytes;
import helix.platform.Sampling;

/** Represents a copy of values as a draw would read them now, for a batcher that records draws and submits them later.

	A draw through `IGraphics.draw` reads the values during the call, so a draw performed at once doesn't require any of this. A recorded
	draw requires it: `ShaderValues.capture` populates a snapshot with the bytes, textures and samplings as they are, and the recorded
	draw submits the snapshot's arrays. A snapshot reuses its bytes and arrays from one capture to the next, so a batcher retaining a
	pool of them doesn't allocate anything per draw once they have grown.

	A snapshot is of the layout it was captured in. Replacements apply only at a frame's start (`Shaders.prepareFrame`, then
	`ShaderPrograms.prepareFrame`), so a snapshot captured and submitted within one frame always meets the program it was captured for;
	one retained across frames is captured again. */
class ShaderSnapshot {
	/** Gets each block's bytes as captured, by slot, as `IGraphics.draw`'s `uniforms`. */
	public final uniforms:Array<Null<Bytes>> = [];

	/** Gets the textures as captured, by slot. */
	public final textures:Array<Int> = [];

	/** Gets the samplings as captured, by slot. */
	public final samplings:Array<Sampling> = [];

	/** Creates an empty snapshot. */
	public function new() {}
}
