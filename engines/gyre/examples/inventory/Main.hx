import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.Model3d;
import helix.gyre.ResourceHandle;
import helix.gyre.Resources;
import helix.gyre.Scene;
import helix.gyre.UiModel3d;
import helix.gyre.UiPanel;

/** Demonstrates Gyre's models in the UI: a bag of items beside the hero they belong to, in a design of 400 by 300 fitted to the window.

	Each cell of the bag displays a model, drawn once: a sword, a robot, boots and two golden balls. At the right, the hero, built from four files, is
	drawn each frame, and turns. The cell under the mouse is lighter, and its model is drawn again each frame as it turns. The `quit_after_frame`
	option (`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits after that frame, for a check that executes it unattended. */
class Main {
	static function main():Void {
		new Application({title: "Gyre: inventory", designWidth: 400, designHeight: 300}).run(new InventoryScene());
	}
}

/** The scene: the bag and the hero, in the UI alone. */
class InventoryScene extends Scene {
	static final PARTS = [
		"Adventurer_Head.glb",
		"Adventurer_Body.glb",
		"Adventurer_Legs.glb",
		"Adventurer_Feet.glb"
	];

	// A cell's column, row, width and height in the bag, and the file of the model in it, or null for one created in code.
	static final ITEMS = [
		{
			column: 0,
			row: 0,
			width: 1,
			height: 3,
			file: "Sword.glb"
		},
		{
			column: 1,
			row: 0,
			width: 2,
			height: 3,
			file: "robot.glb"
		},
		{
			column: 3,
			row: 0,
			width: 2,
			height: 2,
			file: "Adventurer_Feet.glb"
		},
		{
			column: 0,
			row: 3,
			width: 2,
			height: 2,
			file: null
		},
		{
			column: 3,
			row: 2,
			width: 1,
			height: 1,
			file: null
		}
	];
	static inline final CELL = 40;

	final cells:Array<UiPanel> = [];
	final icons:Array<UiModel3d> = [];
	var hero:UiModel3d;
	var frames = 0;

	/** Creates the scene, its background a dark blue. */
	public function new() {
		super();
		background = 0xff203040;
	}

	override public function preload(resources:Resources):Void {
		for (item in ITEMS)
			if (item.file != null)
				resources.loadModelData(item.file);
		for (part in PARTS)
			resources.loadModelData(part);
		resources.loadAnimationData("Animations.glb");
	}

	override public function enter():Void {
		var resources = application.resources;
		for (item in ITEMS) {
			var cell = ui.add(new UiPanel());
			cell.setRectangle(20 + item.column * CELL, 30 + item.row * CELL, item.width * CELL - 2, item.height * CELL - 2);
			cells.push(cell);
			var icon = cell.add(new UiModel3d(item.file != null ? resources.loadModelData(item.file) : ResourceHandle.none));
			icon.stretch = Both;
			icons.push(icon);
			// A golden ball, under a node without a model of its own.
			if (item.file == null) {
				var gold = resources.createMaterial3d();
				gold.resource.color = 0xffe0b040;
				icon.model.add(Model3d.fromMesh(resources.createMeshData(MeshData.fromSphere(.5, 32, 24)), gold));
			}
		}
		// The sword's blade is along its file's z axis: turned to point up.
		icons[0].model.transform.pitch(-Math.PI / 2);
		hero = ui.add(new UiModel3d(resources.loadModelData("Adventurer_Body.glb")));
		hero.setRectangle(240, 20, 140, 260);
		hero.live = true;
		for (part in PARTS)
			if (part != "Adventurer_Body.glb")
				hero.model.add(new Model3d(resources.loadModelData(part))).bindSkeleton(hero.model);
		hero.model.animations.addAnimations(resources.loadAnimationData("Animations.glb"));
		// Without a blend, so that the camera is placed for the pose and not for the outstretched arms before it.
		hero.model.animator.play("Idle", 0);
		trace("the inventory: a bag of five models, and the hero beside it");
	}

	override public function update(delta:Float):Void {
		for (i in 0...cells.length) {
			var hovered = cells[i].hovered;
			cells[i].color = hovered ? 0xff304458 : 0xff101820;
			icons[i].live = hovered;
			if (hovered)
				icons[i].model.transform.yaw(delta);
		}
		hero.model.transform.yaw(delta * .5);
		var last = application.config.getInt("quit_after_frame", -1);
		if (last > 0 && ++frames >= last)
			application.quit();
	}
}
