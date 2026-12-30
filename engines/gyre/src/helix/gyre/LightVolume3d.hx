package helix.gyre;

import helix.gyre.renderer.LightBake;
import helix.gyre.renderer.LightVolumes;
import helix.math.Vector3;

/** Lights a box of its layer with lights baked into it, so that many of them cost what one does: a hall's torches, a street's lamps.

	The box is divided into cells. `bake` computes the light that arrives in each from the lights whose `Light3d.baked` is true, and
	each surface and lit particle inside is then lit by the cells around it.

	```haxe
	for (torch in torches)
		torch.baked = true;
	var volume = root.add(new LightVolume3d(42, 6, 34));
	volume.transform.position.y = 2.5;
	volume.bake(() -> cover.visible = false);
	```

	The light is as it was at the bake: a light moved, dimmed or hidden since lights the box as before until the next one. Leave a light
	that moves or flickers live. A baked light doesn't have reflections inside the box, and the shadows it is baked with are soft, about a
	cell wide. Some light passes through a wall thinner than a cell.

	Create the box large enough for all that is in the place it lights, its walls and its floor too. While something drawn is partly
	outside, the baked lights are computed for it as if they were live.

	The box is along the world's axes, around the node: a rotation or a scale doesn't change it. While the volume isn't visible, or once
	it is disposed, its lights are live again. */
class LightVolume3d extends Node3d {
	/** Creates a volume of a size, in world units, divided into cells of a size at most.

		Cells half as wide require 8 times the memory and the time to bake. Each uses 16 bytes on the GPU.

		@param width  The size along x, above 0.
		@param height  The size along y, above 0.
		@param depth  The size along z, above 0.
		@param cellSize  Optional. The most a side of a cell is: 0.5 by default.
		@throws String  A size that isn't above 0, or more than 256 cells along a side or 4 million in all. */
	public function new(width:Float, height:Float, depth:Float, cellSize:Float = .5) {
		super();
		if (!(width > 0 && height > 0 && depth > 0 && cellSize > 0))
			throw 'light volume: its size and its cells must be above 0, not $width by $height by $depth in cells of $cellSize';
		this.cellSize = cellSize;
		across = Math.ceil(width / cellSize - 1e-6);
		up = Math.ceil(height / cellSize - 1e-6);
		deep = Math.ceil(depth / cellSize - 1e-6);
		if (across > MOST_CELLS || up > MOST_CELLS || deep > MOST_CELLS || across * up * deep > MOST_IN_ALL)
			throw 'light volume: $across by $up by $deep cells are more than $MOST_CELLS along a side or $MOST_IN_ALL in all';
	}

	/** Computes the light in every cell, over several frames, from the layer's lights that are `baked`, as they are now. The models that cast
		shadows block it.

		While a model of the layer is loading, the bake waits for it. A model that follows a skeleton, a surface that isn't opaque and one whose
		`Model3d.castShadowType` isn't `Mesh` don't block it. Until it is done the lights are live, or the volume's last bake lights the box.
		Called again before then, it starts again, and the earlier call's completed isn't called.

		@param completed  Optional. Called once the box is lit by the bake.
		@throws String  The volume isn't in a layer of a scene. */
	public function bake(?completed:Void->Void):Void {
		if (!refused("bake"))
			LightVolumes.bake(this, completed);
	}

	static inline final MOST_CELLS = 256;
	static inline final MOST_IN_ALL = 4194304;

	// The most a cell's side is, which every cell's is, and how many cells are along each axis.
	@:allow(helix.gyre)
	final cellSize:Float;
	@:allow(helix.gyre)
	final across:Int;
	@:allow(helix.gyre)
	final up:Int;
	@:allow(helix.gyre)
	final deep:Int;

	// The bake computed now, or null; and the last one done, with its texture's bytes, its texture, 0 until it is drawn, and the lights in it.
	@:allow(helix.gyre)
	var baking:Null<LightBake> = null;
	@:allow(helix.gyre)
	var done:Null<LightBake> = null;
	@:allow(helix.gyre)
	var texture = 0;
	// The walk the volume was last found in (LightVolumes), which its lights are left out of.
	@:allow(helix.gyre)
	var walk = 0;

	override function disposeTree():Void {
		LightVolumes.forget(this);
		super.disposeTree();
	}

	override function countNeeds(need:helix.gyre.renderer.LayerNeeds, shown:Bool):Void
		need.hasVolumes = true;
}
