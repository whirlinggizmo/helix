import haxe.io.Bytes;
import helix.geometry.MeshData;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.DirectionalLight3d;
import helix.gyre.SceneLayer3d;
import helix.gyre.Model3d;
import helix.gyre.Node3d;
import helix.gyre.ParticleEmitter3d;
import helix.gyre.PointLight3d;
import helix.gyre.Scene;
import helix.gyre.UiPanel;
import helix.services.assets.FileSystemSource;

/** Checks a scene's layers (SCENE2D.md step 1) over the platform's fakes and a stand-in GPU that records its passes and draws: a scene
	without a layer drawing its background and its UI alone; the layers drawn first to last, a layer added again moved above the
	others; the depth cleared before each layer after the first; each layer drawn and culled through its own camera, lit by its own
	lights, its shadows cast into map layers of its own; a layer that isn't visible, which isn't walked or drawn; a layer removed, which
	isn't disposed and is drawn again once added again; the scene's layers' nodes disposed with the scene, a removed layer's not; a
	paused scene, whose layer running `Always` continues; and each layer's camera following its own target. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
class SceneLayerTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-5):Bool
		return Math.abs(a - b) <= tolerance;

	static var system:FakeSystem;
	static var graphics:RecordingGraphics;
	static var app:Application;

	// The fakes an application is constructed over: a window 100 by 75 at a pixel ratio of 1.
	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new RecordingGraphics();
		var files = new FakeFileSystem();
		var window = new FakeWindow();
		window.logicalWidth = 100;
		window.logicalHeight = 75;
		var devices = new FakeDevices();
		var saves = new FakeFileSystem();
		return {
			window: window,
			events: new FakeEvents(),
			graphics: graphics,
			system: system,
			keyboard: devices,
			mouse: devices,
			gamepads: devices,
			touch: devices,
			imageDecoder: new PaintedDecoder(),
			saveFiles: saves,
			sources: [new FileSystemSource(files)],
			polled: [files, saves]
		};
	}

	// One frame of a sixtieth of a second.
	static function frame():Void {
		system.now += 1 / 60;
		app.frame();
	}

	// An application at a design of 100 by 75, a scene without layers entered.
	static function started(?scene:Scene):Scene {
		if (scene == null)
			scene = new Scene();
		Application.createPlatform = fakes;
		app = new Application({
			title: "Layers",
			designWidth: 100,
			designHeight: 75,
			fixedStep: .1
		});
		app.start(scene);
		for (_ in 0...4)
			frame();
		check(app.scene == scene, "the scene is entered");
		return scene;
	}

	// A 3D layer added to the scene, its camera at the origin facing -z.
	static function layer(scene:Scene):SceneLayer3d {
		var added = scene.addSceneLayer(new SceneLayer3d());
		added.camera.transform.position.set(0, 0, 0);
		return added;
	}

	// A lit box of size 1 in a layer, at a place.
	static function box(layer:SceneLayer3d, x:Float, y:Float, z:Float):Model3d {
		var model = layer.root.add(Model3d.fromMesh(app.resources.createMeshData(MeshData.fromBox(1, 1, 1))));
		model.transform.position.set(x, y, z);
		return model;
	}

	// The next frame recorded: its log, its draws onto the screen in order (the models' and the depth's clears), and its draws into
	// shadow maps.
	static var log:Array<String>;
	static var screenDraws:Array<Dynamic>;
	static var casterDraws:Array<Dynamic>;

	static function drawn():Void {
		graphics.forget();
		frame();
		log = graphics.log.copy();
		screenDraws = [for (d in graphics.draws) if (!d.pipeline.depthOnly) d];
		casterDraws = [for (d in graphics.draws) if (d.pipeline.depthOnly) d];
	}

	// Whether a draw is the depth's clear: its colors masked, depth tested Always and written.
	static function isClear(draw:Dynamic):Bool
		return draw.pipeline.colorWrite == helix.platform.ColorChannels.None
			&& draw.pipeline.depthTest == helix.platform.DepthTest.Always
			&& draw.pipeline.depthWrite;

	// Whether a draw is a model's.
	static function isModel(draw:Dynamic):Bool
		return draw.pipeline.depthTest == helix.platform.DepthTest.LessEqual;

	// The frame's screen draws as letters, in order: M for a model's, C for a depth's clear.
	static function sequence():String
		return [for (d in screenDraws) isClear(d) ? "C" : isModel(d) ? "M" : "?"].join("");

	// A float of a lit draw's uniform: the component of an element.
	static function uniform(draw:Dynamic, name:String, element = 0, component = 0):Float {
		var program = app.renderer.installedModelPass.litProgram;
		var place = program.shader.findUniformPlace(program.shader.getUniform(name));
		var block:Bytes = draw.uniforms[place.blockSlot] != null ? draw.uniforms[place.blockSlot] : draw.uniforms[4 + place.blockSlot];
		return block.getFloat(place.offset + element * 16 + component * 4);
	}

	// The models' draws of the frame, in order.
	static function modelDraws():Array<Dynamic>
		return [for (d in screenDraws) if (isModel(d)) d];

	static function withoutLayers():Void {
		var scene = started();
		check(scene.sceneLayers.length == 0, "a scene starts without layers");
		drawn();
		check(log.indexOf("begin screen 100 75 clear FF202020") >= 0, 'a scene without layers clears to its background (${log})');
		check(graphics.draws.length == 0, "a scene without layers or UI doesn't draw anything");
		scene.ui.add(new UiPanel()).setRectangle(0, 0, 20, 20);
		drawn();
		check(graphics.draws.length > 0 && modelDraws().length == 0, "a scene without layers draws its UI alone");
	}

	static function order():Void {
		var scene = started();
		var back = layer(scene), front = layer(scene);
		check(scene.sceneLayers.length == 2 && scene.sceneLayers[0] == back && scene.sceneLayers[1] == front, "the layers are in the order they were added");
		box(back, 0, 0, -5);
		box(front, 0, 0, -5);
		drawn();
		check(sequence() == "MCM", 'the back layer is drawn, the depth cleared, then the front layer (${sequence()})');
		var clear = screenDraws[1];
		check(clear.pipeline.depthWrite && clear.pipeline.cull == helix.platform.CullFace.None && clear.count == 3,
			"the depth's clear is one triangle, depth written");
		// Each layer through its own camera: the back camera at the origin, the front one moved and widened.
		front.camera.transform.position.set(100, 0, 0);
		front.camera.fieldOfView = Math.PI / 2;
		front.root.children[1].transform.position.set(100, 0, -5);
		drawn();
		var models = modelDraws();
		check(models.length == 2, 'each layer\'s box is drawn through its own camera, one at x 0, one at x 100 (${models.length})');
		check(near(uniform(models[0], "viewProjection", 0, 0), back.camera.drawnViewProjection.m0)
			&& near(uniform(models[1], "viewProjection", 0, 0), front.camera.drawnViewProjection.m0)
			&& !near(back.camera.drawnViewProjection.m0, front.camera.drawnViewProjection.m0),
			"each layer's draws are written its own camera's view and projection");
		check(near(uniform(models[1], "viewProjection", 3, 0), front.camera.drawnViewProjection.m12),
			"the front layer's draw is placed through its camera's position");
		// Added again, a layer is moved above the others.
		scene.addSceneLayer(back);
		check(scene.sceneLayers.length == 2 && scene.sceneLayers[0] == front && scene.sceneLayers[1] == back, "a layer added again is moved above the others");
		drawn();
		models = modelDraws();
		check(sequence() == "MCM"
			&& near(uniform(models[0], "viewProjection", 0, 0), front.camera.drawnViewProjection.m0), "the moved layer is drawn last");
		// A layer added to another scene is removed from the first.
		var other = new Scene();
		other.addSceneLayer(back);
		check(scene.sceneLayers.length == 1 && other.sceneLayers[0] == back && back.scene == other, "a layer added to another scene leaves the first");
		drawn();
		check(sequence() == "M", "the scene draws its remaining layer, without a clear");
		scene.addSceneLayer(back);
		check(other.sceneLayers.length == 0, "and returns");
	}

	static function lights():Void {
		var scene = started();
		var lit = layer(scene), dark = layer(scene);
		box(lit, 0, 0, -5);
		box(dark, 0, 0, -5);
		var lamp = lit.root.add(new PointLight3d());
		lamp.transform.position.set(0, 1, -5);
		drawn();
		var models = modelDraws();
		check(models.length == 2, "both layers' boxes are drawn");
		check(Std.int(uniform(models[0], "lightCount")) == 1
			&& uniform(models[0], "lightDirections", 0, 3) > 0, "the layer with a lamp is lit by it");
		check(Std.int(uniform(models[1], "lightCount")) == 1
			&& near(uniform(models[1], "lightDirections", 0, 3), 0)
			&& uniform(models[1], "lightDirections", 0, 0) < 0,
			"the other layer isn't lit by the first layer's lamp: it is lit by the default sun");
		var sun = dark.root.add(new DirectionalLight3d());
		sun.transform.lookAt(0, -1, 0);
		drawn();
		models = modelDraws();
		check(Std.int(uniform(models[0], "lightCount")) == 1
			&& uniform(models[0], "lightDirections", 0, 3) > 0, "the first layer is lit by its lamp alone");
		check(Std.int(uniform(models[1], "lightCount")) == 1
			&& near(uniform(models[1], "lightDirections", 0, 3), 0)
			&& near(uniform(models[1], "lightDirections", 0, 0), 0)
			&& near(Math.abs(uniform(models[1], "lightDirections", 0, 1)), 1),
			"the second layer is lit by its sun alone, not the default sun");
	}

	static function shadows():Void {
		var scene = started();
		var back = layer(scene), front = layer(scene);
		for (each in [back, front]) {
			box(each, 0, 0, -5);
			var sun = each.root.add(new DirectionalLight3d());
			sun.transform.lookAt(1, -2, -1);
			sun.castsShadows = true;
		}
		drawn();
		var passes = [
			for (line in log)
				if (StringTools.startsWith(line, "shadow ")
					&& !StringTools.startsWith(line, "shadow map")) Std.parseInt(line.split(" ")[2])
		];
		check(passes.length == 2 && casterDraws.length == 2, 'each layer\'s sun casts into a map layer of its own (${passes})');
		check(passes.indexOf(0) >= 0 && passes.indexOf(1) >= 0, "the layers' map layers are 0 and 1");
		var screenAt = -1, lastPass = -1;
		for (i in 0...log.length) {
			if (StringTools.startsWith(log[i], "begin screen"))
				screenAt = i;
			if (log[i] == "end target")
				lastPass = i;
		}
		check(screenAt > lastPass, "both layers' shadow passes precede the screen's");
		var models = modelDraws();
		var slot = app.renderer.installedModelPass.litProgram.shadowSlot;
		check(models.length == 2
			&& models[0].textures[slot] == back.shadowMap
			&& models[1].textures[slot] == front.shadowMap
			&& front.shadowMap != 0,
			"each layer's lit draw binds the map its passes drew into, one the second layer's passes grew");
		drawn();
		models = modelDraws();
		var map = app.renderer.installedShadows.map;
		check(models[0].textures[slot] == map && models[1].textures[slot] == map, "once grown, the layers' draws bind one map");
		// The layers are walked last to first before the screen's pass: the front layer's sun casts into map layer 0.
		check(uniform(models[0], "shadowCasters", 0, 0) == 1 && uniform(models[1], "shadowCasters", 0, 0) == 0,
			"each layer's draw reads its own sun's map layer");
		check(uniform(models[0], "lightCones", 0, 2) == 1
			&& uniform(models[1], "lightCones", 0, 2) == 1, "each layer's sun is its layer's first caster");
		// A layer without a caster beside one with.
		front.root.children[1].visible = false;
		drawn();
		models = modelDraws();
		check(casterDraws.length == 1 && models.length == 1, "a hidden box doesn't cast or draw");
		check(uniform(models[0], "lightCones", 0, 2) == 1 && models[0].textures[slot] == app.renderer.installedShadows.map,
			"the back layer still reads its shadows");
	}

	static function visibility():Void {
		var scene = started();
		var back = layer(scene), front = layer(scene);
		box(back, 0, 0, -5);
		var hidden = box(front, 0, 0, -5);
		front.visible = false;
		drawn();
		check(sequence() == "M", 'a layer that isn\'t visible isn\'t drawn, and doesn\'t clear the depth (${sequence()})');
		check(hidden.drawnWorld == null, "a layer that isn't visible isn't walked");
		front.visible = true;
		drawn();
		check(sequence() == "MCM" && hidden.drawnWorld != null, "shown again, the layer is walked and drawn");
		back.visible = false;
		drawn();
		check(sequence() == "M", "the first visible layer doesn't clear the depth");
	}

	static function removal():Void {
		var scene = started();
		var back = layer(scene), front = layer(scene);
		box(back, 0, 0, -5);
		var kept = box(front, 0, 0, -5);
		scene.removeSceneLayer(front);
		check(scene.sceneLayers.length == 1 && front.scene == null, "a removed layer leaves the scene");
		check(!front.root.disposed && !kept.disposed && !front.camera.disposed, "a removed layer and its nodes aren't disposed");
		drawn();
		check(sequence() == "M", "a removed layer isn't drawn");
		scene.removeSceneLayer(front);
		scene.removeSceneLayer(null);
		check(scene.sceneLayers.length == 1, "removing a layer that isn't the scene's is ignored");
		scene.addSceneLayer(front);
		drawn();
		check(sequence() == "MCM", "added again, it is drawn again");
	}

	static function disposal():Void {
		var scene = started();
		var back = layer(scene), front = layer(scene), removed = layer(scene);
		var a = box(back, 0, 0, -5),
			b = box(front, 0, 0, -5),
			c = box(removed, 0, 0, -5);
		scene.removeSceneLayer(removed);
		app.changeScene(new Scene());
		for (_ in 0...4)
			frame();
		check(app.scene != scene, "the next scene is entered");
		check(back.root.disposed && front.root.disposed && a.disposed && b.disposed && back.camera.disposed,
			"the scene's layers' nodes are disposed with the scene");
		check(!removed.root.disposed && !c.disposed, "a layer removed before the scene's exit isn't disposed");
	}

	static function pause():Void {
		var scene = started();
		var menu = layer(scene), play = layer(scene);
		menu.processMode = Always;
		var preview = menu.root.add(new ParticleEmitter3d(100)),
			world = play.root.add(new ParticleEmitter3d(100));
		preview.transform.position.set(0, 0, -5);
		world.transform.position.set(0, 0, -5);
		var own = menu.root.add(new Node3d());
		own.processMode = Pausable;
		check(preview.effectiveProcessMode() == Always
			&& world.effectiveProcessMode() == Pausable
			&& own.effectiveProcessMode() == Pausable,
			"a node at Inherit runs as its layer, and a node's own mode applies under it");
		check(menu.root.effectiveProcessMode() == Always
			&& play.root.effectiveProcessMode() == Pausable, "a layer's root runs as its layer");
		scene.paused = true;
		frame();
		var held = world.particleCount;
		for (_ in 0...30)
			frame();
		check(preview.particleCount > 5, 'a layer running Always emits while the scene is paused (${preview.particleCount})');
		check(world.particleCount == held, 'a layer at Inherit stops while the scene is paused (${world.particleCount})');
		scene.paused = false;
		for (_ in 0...30)
			frame();
		check(world.particleCount > held, "and continues once the pause ends");
		play.processMode = Always;
		check(world.effectiveProcessMode() == Always, "a layer's mode applies to its nodes at Inherit");
	}

	static function follows():Void {
		var scene = started();
		var back = layer(scene), front = layer(scene);
		var a = box(back, 0, 0, -5), b = box(front, 20, 0, -5);
		back.camera.followSmoothing = 0;
		front.camera.followSmoothing = 0;
		back.camera.follow(a, 0, 1, 4);
		front.camera.follow(b, 0, 2, 6);
		frame();
		var at = back.camera.transform.position;
		check(near(at.x, 0) && near(at.y, 1) && near(at.z, -1), 'the back camera follows its own target (${at.x}, ${at.y}, ${at.z})');
		at = front.camera.transform.position;
		check(near(at.x, 20) && near(at.y, 2) && near(at.z, 1), 'the front camera follows its own target (${at.x}, ${at.y}, ${at.z})');
		a.transform.position.x = 3;
		b.transform.position.x = 30;
		frame();
		check(near(back.camera.transform.position.x, 3)
			&& near(front.camera.transform.position.x, 30), "each camera follows its target as it moves");
	}

	static function main():Void {
		withoutLayers();
		order();
		lights();
		shadows();
		visibility();
		removal();
		disposal();
		pause();
		follows();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
