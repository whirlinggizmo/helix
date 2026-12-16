import helix.geometry.MeshData;
import helix.gyre.AnimatedSprite2d;
import helix.gyre.Application;
import helix.gyre.SceneLayer2d;
import helix.gyre.SceneLayer3d;
import helix.gyre.Model3d;
import helix.gyre.Node2d;
import helix.gyre.Scene;
import helix.gyre.Sprite2d;
import helix.gyre.SpriteBatch2d;
import helix.gyre.UiLabel;
import helix.gyre.UiPanel;
import helix.math.Random;
import helix.platform.Key;
import helix.services.images.ImageData;

/** Demonstrates Gyre's 2D layers in a design of 400 by 300 fitted to the window: a field of sprites under a camera following a runner,
	and the field behind a 3D layer with another 2D layer in front of it.

	The field is a 2D layer 1600 by 1200 units: 192 tiles of one image as the quads of one `SpriteBatch2d`, written once and drawn from
	the batch's copy on the GPU as the camera moves, and 40 trees and the runner under one node that draws its children by their `y`
	(`sortChildrenByY`), so the runner passes behind a tree's canopy and in front of its trunk. A cloud under the same node is lifted
	over them all by its `zIndex`. The runner moves in fixed steps, drawn between its last two steps, and the camera follows it with
	smoothing and a dead zone, confined to the field by its bounds. The runner is an `AnimatedSprite2d` playing a clip of a sheet of
	equal cells drawn in code (`Resources.createSpriteSheet`), mirrored as it turns back, and 12 coins on the field's left each play a tag of a
	sheet exported by Aseprite (`Resources.loadSpriteSheet`, `coin.json` beside `coin.png`), at speeds of their own.

	The field is the scene's first layer. Over it is a 3D layer with a turning teal cube, unlit, on the view's left, clear of the runner
	at the view's middle, then a 2D layer in front whose camera isn't moved, so its orange rectangle and its coin are placed as the UI
	places a node, and the UI's yellow panel over them all. The Tab key removes the 3D layer and the front layer, leaving the field alone, and adds
	them again. The `quit_after_frame` option (`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits after that
	frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: 2D sprites", designWidth: 400, designHeight: 300}).run(new FieldScene());
	}
}

/** The scene: the field and its runner, the cube's 3D layer, the front layer and the UI. */
class FieldScene extends Scene {
	// The field's size and its tiles' size, in its units.
	static inline final FIELD_WIDTH = 1600;
	static inline final FIELD_HEIGHT = 1200;
	static inline final TILE = 100;

	// The scene's layers: the field behind, the cube's 3D layer, and the front layer.
	final field = new SceneLayer2d();
	final cubes = new SceneLayer3d();
	final front = new SceneLayer2d();

	var runner:AnimatedSprite2d;
	var cloud:Sprite2d;
	var cube:Model3d;
	// The runner's way across the field, by its time.
	var runTime = 0.;
	var layered = true;
	var frames = 0;

	/** Creates the scene, its background dark green. */
	public function new() {
		super();
		background = 0xff1b3a2a;
	}

	override public function preload(resources:helix.gyre.Resources):Void
		resources.loadSpriteSheet("coin.json");

	override public function enter():Void {
		var resources = application.resources;
		addSceneLayer(field);

		// The ground: tiles of one checked image, the quads of one batch.
		var ground = field.root.add(new SpriteBatch2d(resources.createImageData(ImageData.checked(TILE, TILE, 50, 50, 0xff4c7a3c, 0xff588a46))));
		var columns = Std.int(FIELD_WIDTH / TILE);
		ground.anchorX = ground.anchorY = 0;
		ground.quadCount = columns * Std.int(FIELD_HEIGHT / TILE);
		for (i in 0...ground.quadCount) {
			ground.positions[i * 2] = (i % columns) * TILE;
			ground.positions[i * 2 + 1] = Std.int(i / columns) * TILE;
		}

		// The trees and the runner, drawn by their feet's y.
		var things = field.root.add(new Node2d());
		things.sortChildrenByY = true;
		var canopy = resources.createImageData(ImageData.gradientRadial(48, 48, .8, 0xff2d6a4f, 0x002d6a4f));
		var trunk = resources.createImageData(ImageData.filled(2, 2, 0xff6f4518));
		var random = new Random(7);
		for (_ in 0...40) {
			var tree = things.add(new Node2d());
			tree.transform.position.set(random.nextRange(60, FIELD_WIDTH - 60), random.nextRange(80, FIELD_HEIGHT - 20));
			var stem = tree.add(new Sprite2d(trunk));
			stem.width = 10;
			stem.height = 30;
			stem.anchorY = 1;
			var leaves = tree.add(new Sprite2d(canopy));
			leaves.anchorY = 1;
			leaves.transform.position.y = -22;
		}
		// The runner: four cells of 24 by 24 in a row, a body bobbing over feet that swap, its clip at 8 frames a second.
		var strides = ImageData.filled(96, 24, 0x00000000);
		for (cell in 0...4) {
			var lift = cell % 2, reach = cell < 2 ? 3 : -3;
			strides.drawCircle(cell * 24 + 12 - reach, 20, 3, 0xff6d3b1f);
			strides.drawCircle(cell * 24 + 12 + reach, 20, 3, 0xff6d3b1f);
			strides.drawCircle(cell * 24 + 12, 10 - lift, 8, 0xfff4a261);
		}
		var stridesSheet = resources.createSpriteSheet(resources.createImageData(strides), 24, 24);
		stridesSheet.resource.addClip("run", [0, 1, 2, 3], 8);
		runner = things.add(new AnimatedSprite2d(stridesSheet));
		runner.play("run");
		runner.anchorY = .9;
		runner.transform.position.set(FIELD_WIDTH / 2, FIELD_HEIGHT / 2);
		cloud = things.add(new Sprite2d(resources.createImageData(ImageData.gradientRadial(64, 64, .5, 0xc0ffffff, 0x00ffffff))));
		cloud.width = 160;
		cloud.height = 80;
		cloud.zIndex = 1;
		cloud.transform.position.set(FIELD_WIDTH / 2, FIELD_HEIGHT / 2 - 60);

		// The coins, on the field's left: each turns through the Aseprite sheet's ping-pong tag, at a speed of its own.
		var coins = resources.loadSpriteSheet("coin.json");
		for (i in 0...12) {
			var coin = things.add(new AnimatedSprite2d(coins));
			coin.transform.position.set(random.nextRange(100, 600), random.nextRange(100, FIELD_HEIGHT - 100));
			coin.speed = .6 + i * .1;
			coin.play("spin");
		}

		field.camera.follow(runner, 0, 0);
		field.camera.followSmoothing = .25;
		field.camera.setDeadZone(40, 30);
		field.camera.setBounds(0, 0, FIELD_WIDTH, FIELD_HEIGHT);

		// The cube's 3D layer, its camera 6 units in front of the cube and 1.5 to its right, so the cube is on the view's left.
		var teal = resources.createMaterial3d();
		teal.resource.lit = false;
		teal.resource.color = 0xff2a9d8f;
		cube = cubes.root.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(2, 2, 2)), teal));
		cubes.camera.transform.position.set(1.5, 0, 6);

		// The front layer: its camera isn't moved, so its units are the window's design pixels from the top left.
		var banner = front.root.add(new Sprite2d());
		banner.tint = 0xffe76f51;
		banner.width = 100;
		banner.height = 60;
		banner.anchorX = banner.anchorY = 0;
		banner.transform.position.set(110, 180);
		var frontCoin = front.root.add(new AnimatedSprite2d(coins));
		frontCoin.width = frontCoin.height = 32;
		frontCoin.transform.position.set(60, 60);
		frontCoin.play("spin");

		var panel = ui.add(new UiPanel());
		panel.setRectangle(140, 195, 80, 30);
		panel.color = 0xffe9c46a;
		var hint = ui.add(new UiLabel("Tab: the 3D and front layers"));
		hint.setRectangle(10, 270, 0, 0);

		application.actions.bind("layers", Keyboard(Key.Tab));
		showLayers(true);
		trace("the 2D sprites: a field followed by its camera, behind a 3D cube and a front layer, under the UI");
	}

	override public function fixedUpdate(step:Float):Void {
		runTime += step;
		// A slow figure of eight across the field, the runner mirrored while it runs to the left.
		runner.transform.position.set(FIELD_WIDTH / 2 + Math.sin(runTime * .3) * 600, FIELD_HEIGHT / 2 + Math.sin(runTime * .6) * 400);
		runner.flipX = Math.cos(runTime * .3) < 0;
		cloud.transform.position.x += step * 20;
		if (cloud.transform.position.x > FIELD_WIDTH + 100)
			cloud.transform.position.x = -100;
	}

	override public function update(delta:Float):Void {
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
		if (application.actions.isPressed("layers"))
			showLayers(!layered);
		cube.transform.yaw(delta * .8);
	}

	// The 3D layer and the front layer added over the field, or removed.
	function showLayers(shown:Bool):Void {
		layered = shown;
		if (shown) {
			addSceneLayer(cubes);
			addSceneLayer(front);
		} else {
			removeSceneLayer(cubes);
			removeSceneLayer(front);
		}
	}
}
