import helix.gyre.Application;
import helix.gyre.Scene;
import helix.gyre.UiImageBatch;
import helix.services.images.ImageData;

/** Demonstrates Gyre's `UiImageBatch`: many quads of one image, each a batch's entry rather than a node, in a design of 400 by 300
	fitted to the window.

	A spiral of 240 bullets streams from the middle of the view, each turned to its heading and tinted from orange to yellow, added over
	what's behind it, and written into the batch's arrays each frame. Under them a floor of 20 tiles is drawn by a batch written once,
	which is drawn from the GPU's copy at every frame after its first, each tile one of two regions of the image. The image is created in code, a light and a dark square side by side, so the example
	doesn't ship an asset. The `quit_after_frame` option (`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits after
	that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: bullets", designWidth: 400, designHeight: 300}).run(new BulletScene());
	}
}

/** The scene: a floor of tiles written once, and a spiral of bullets moved each frame. */
class BulletScene extends Scene {
	static inline final BULLET_COUNT = 240;
	static inline final TILE_COUNT = 20;

	var bullets:UiImageBatch;
	// The frames updated.
	var frames = 0;

	/** Creates the scene, its background dark blue. */
	public function new() {
		super();
		background = 0xff101820;
	}

	override public function enter():Void {
		// A light square at the left and a dark one at the right, each 40 by 40, drawn at their size, so a tile doesn't blend with the square beside it.
		var squares = application.resources.createImageData(ImageData.checked(80, 40, 40, 40, 0xffffffff, 0xff606060));

		// The floor: 20 tiles of 40 by 40 along the bottom, two rows of 10, written once.
		var floor = ui.add(new UiImageBatch(squares));
		floor.anchor = BottomLeft;
		floor.anchorX = floor.anchorY = 0;
		floor.quadCount = TILE_COUNT;
		var positions = floor.positions, regions = floor.regions;
		// Every tile the same blue.
		floor.tints.fill(0xff2a6f97);
		for (i in 0...TILE_COUNT) {
			var column = i % 10, row = Std.int(i / 10);
			positions[i * 2] = column * 40;
			positions[i * 2 + 1] = -80 + row * 40;
			// Each tile the light square or the dark one, alternating as a checkerboard.
			regions[i * 4] = (column + row) % 2 * 40;
			regions[i * 4 + 2] = regions[i * 4 + 3] = 40;
		}

		// The bullets, centred: each a long quad of the light square, added over the floor.
		bullets = ui.add(new UiImageBatch(squares));
		bullets.anchor = Center;
		bullets.blend = Add;
		bullets.quadCount = BULLET_COUNT;
		var sizes = bullets.sizes,
			regions = bullets.regions,
			tints = bullets.tints;
		for (i in 0...BULLET_COUNT) {
			sizes[i * 2] = 12;
			sizes[i * 2 + 1] = 4;
			regions[i * 4 + 2] = regions[i * 4 + 3] = 40;
			var green = 0x60 + Std.int(i / BULLET_COUNT * 0x9f);
			tints[i] = 0xffff0000 | green << 8 | 0x20;
		}
		trace("the bullets: a spiral of 240 bullets in one batch, over a floor of 20 tiles in a batch written once");
	}

	override public function update(delta:Float):Void {
		frames++;
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && frames >= last)
			application.quit();
		// Each bullet on its arm of the spiral, moving outward a pixel and a half a frame, and turned to its heading.
		var positions = bullets.positions, rotations = bullets.rotations;
		for (i in 0...BULLET_COUNT) {
			var angle = i * Math.PI * 2 / 24 + Std.int(i / 24) * .2;
			var distance = 10 + ((frames * 1.5 + i * 7) % 200);
			positions[i * 2] = Math.cos(angle) * distance;
			positions[i * 2 + 1] = Math.sin(angle) * distance;
			rotations[i] = angle;
		}
	}
}
