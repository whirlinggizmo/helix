import haxe.io.Bytes;
import helix.gyre.AnimationData;
import helix.gyre.AnimationLayer3d;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.Model3d;
import helix.gyre.ModelSkeleton;
import helix.gyre.Node3d;
import helix.gyre.ResourceHandle;
import helix.gyre.ResourceTable;
import helix.gyre.Scene;
import helix.gyre.renderer.ModelPass;
import helix.math.Matrix4;
import helix.services.assets.FileSystemSource;
import helix.services.models.ModelData;

/** Checks Gyre's skinning and animation (RENDERER.md step 7) over the platform's fakes and a stand-in GPU that records its draws: the
	skinning installed by the first read of a skeleton; a model's base layer and layers created on a bone; its animations, its data's and
	those added from another file, matched by bone name; play, loop, an animation that doesn't loop completing, the time, speed and
	weight clamped, pause and resume (a paused layer's blends and mask standing still), the scene's pause and a model running Always; the blend from the pose before, and a play during a blend blended from the pose as blended then; a layer over the
	base, its weight, its stop and its bone changed; bindSkeleton, a binding ended by its owner's disposal, a node following a bone, computeBoneWorld; the skinned parts drawn
	through the skinned programs, their records' first bones, the bone palette written once a frame, models of one mesh in two poses one
	instanced draw; a mesh placed under a bone drawn at its posed place; a skinned part's bounds in its pose; data of the same skeleton
	retaining the layers, and of another discarding them; and a model's animations, its data's and those added, sampled as `SamplingTests`' reference samples them. The files are `SkinnedFiles`'. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(SamplingTests)
class SkinningTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-4):Bool
		return Math.abs(a - b) <= tolerance;

	static var system:FakeSystem;
	static var graphics:RecordingGraphics;
	static var files:FakeFileSystem;
	static var app:Application;

	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new RecordingGraphics();
		files = new FakeFileSystem();
		files.files.set("warden.gltf", Bytes.ofString(SkinnedFiles.model()));
		files.files.set("outfit.gltf", Bytes.ofString(SkinnedFiles.model(false, false, false)));
		files.files.set("moves.gltf", Bytes.ofString(SkinnedFiles.model(false, true, true, false)));
		files.files.set("other.gltf", Bytes.ofString(SkinnedFiles.model(false, true, false)));
		files.files.set("plain.gltf", Bytes.ofString(SkinnedFiles.model(false)));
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

	// Frames over seconds, each at most a tenth of a second (a frame's time is capped at a quarter), or one frame of 0 seconds.
	static function frame(seconds = 1 / 60):Void {
		do {
			var step = seconds > .1 ? .1 : seconds;
			system.now += step;
			app.frame();
			seconds -= step;
		} while (seconds > 1e-9);
	}

	// An application with a scene entered, the warden's, the outfit's and the moves' data loaded in its preload, its camera at the origin
	// facing -z.
	static function started():LayeredScene {
		var scene = new LoadingScene(["warden.gltf", "outfit.gltf", "other.gltf", "plain.gltf"]);
		Application.createPlatform = fakes;
		app = new Application({title: "Skinning", designWidth: 100, designHeight: 75});
		app.start(scene);
		for (_ in 0...6)
			frame();
		check(app.scene == scene, "the scene is entered");
		scene.world.camera.transform.position.set(0, 0, 0);
		return scene;
	}

	static function data(path:String):ResourceHandle<ModelData>
		return app.resources.loadModelData(path);

	// The warden placed 5 units in front of the camera.
	static function warden(scene:LayeredScene):Model3d {
		var model = scene.world.root.add(new Model3d(data("warden.gltf")));
		model.transform.position.set(0, 0, -5);
		return model;
	}

	// The draws of the next frame through the models' pipelines.
	static function drawn(seconds = 1 / 60):Array<Dynamic> {
		graphics.forget();
		frame(seconds);
		return [for (d in graphics.draws) if (d.pipeline.depthTest == LessEqual) d];
	}

	// A float of an instance's record in a draw.
	static function record(draw:Dynamic, instance:Int, float:Int):Float {
		var bytes:Bytes = draw.instances;
		var offset:Int = draw.bufferOffsets[1], first:Int = draw.firstInstance;
		return bytes.getFloat(offset + (first + instance) * 56 + float * 4);
	}

	static function skinned(draw:Dynamic):Bool
		return draw.pipeline.buffers.length == 3;

	static function installation():Void {
		var scene = started();
		var model = warden(scene);
		frame();
		check(Application.advanceSkeletons == null && ModelPass.poseModel == null, "a model doesn't install the skinning");
		var draws = drawn();
		check(draws.length == 2 && !skinned(draws[0]) && !skinned(draws[1]), "a skinned model whose skeleton isn't read is drawn in its bind pose");
		check(model.base != null, "a model with a skeleton has a base layer");
		check(Application.advanceSkeletons != null && ModelPass.poseModel != null, "reading a skeleton installs the skinning");
		check(Model3d.fromMesh(app.resources.createMesh3d(helix.geometry.Mesh3d.fromBox(1, 1, 1))).base == null,
			"a model without a skeleton doesn't have a base layer");
	}

	static function playing():Void {
		var scene = started();
		var model = warden(scene);
		var base = model.base;
		check(base.state == Stopped && base.animationName == null && base.bone == null, "the base layer is stopped and poses every bone");
		check(model.animationNames.join(",") == "Wave,Lift", 'the data\'s animations are listed (${model.animationNames})');
		check(!base.play("Dance") && base.state == Stopped, "an animation the model doesn't have isn't played");
		check(base.play("Wave", 0) && base.state == Playing && base.animationName == "Wave", "an animation is played");
		frame(.5);
		var arm = model.computeBoneWorld("Arm");
		check(near(arm.m0, Math.sqrt(.5), 1e-3) && near(arm.m1, Math.sqrt(.5), 1e-3),
			'half a second of Wave turns Arm an eighth of a turn (${arm.m0}, ${arm.m1})');
		check(near(arm.m12, 0) && near(arm.m13, 1) && near(arm.m14, -5), "a bone's world place includes the model's");
		check(model.computeBoneWorld("Nope") == null, "a bone the skeleton doesn't have");
		frame(.75);
		check(near(base.time, .25, 1e-3), 'a looping animation wraps (${base.time})');
		base.time = 5;
		check(base.time == 1, "the time is clamped to the animation's length");
		base.speed = -2;
		base.weight = 3;
		check(base.speed == 0 && base.weight == 1, "the speed and the weight are clamped");
		base.speed = 1;
		var completed:Array<String> = [];
		base.onComplete = name -> completed.push(name);
		base.play("Lift", 0, false);
		frame(.5);
		base.pause();
		frame(.5);
		check(base.state == Paused && near(base.time, .5, 1e-3), "a paused layer stays where it is");
		base.resume();
		frame(.75);
		check(base.state == Complete && base.time == 1 && completed.join(",") == "Lift", "an animation that doesn't loop completes, once");
		var root = model.computeBoneWorld("Root");
		check(near(root.m13, 2), 'a completed animation remains at its last pose (${root.m13})');
		// The scene's pause, and a model running Always.
		base.play("Wave", 0);
		scene.paused = true;
		frame(.5);
		check(base.time == 0 && base.state == Playing, "the scene's pause stops a pausable model's layers, its state Playing");
		model.processMode = Always;
		frame(.5);
		check(near(base.time, .5, 1e-3), "a model running Always plays while the scene is paused");
		scene.paused = false;
		model.processMode = Inherit;
		// The frame after a paused one is discarded.
		frame(0);
		// The blend from the pose before: Wave's Root at rest, Lift's rising.
		base.play("Lift", .5);
		frame(.25);
		root = model.computeBoneWorld("Root");
		check(near(root.m13, .25, 1e-3), 'half way through the blend, Root is half way between the poses (${root.m13})');
		frame(.5);
		root = model.computeBoneWorld("Root");
		check(near(root.m13, 1.5, 1e-3), 'after the blend, Lift alone (${root.m13})');
		base.stop(0);
		frame();
		check(base.state == Stopped
			&& base.animationName == null
			&& near(model.computeBoneWorld("Root").m13, 0), "a stopped layer is blended out");
	}

	static function layers():Void {
		var scene = started();
		var model = warden(scene);
		check(model.createLayer("Nope") == null, "a layer on a bone the skeleton doesn't have");
		var upper = model.createLayer("Arm");
		check(upper != null && upper.bone == "Arm" && model.layers.length == 1 && model.layers[0] == upper, "a layer is created on a bone");
		model.base.play("Lift", 0);
		upper.play("Wave", 0);
		frame(.5);
		var root = model.computeBoneWorld("Root"),
			arm = model.computeBoneWorld("Arm");
		check(near(root.m13, 1, 1e-3) && near(arm.m0, Math.sqrt(.5), 1e-3), "the base moves Root and the layer turns Arm");
		upper.weight = .5;
		frame(0);
		arm = model.computeBoneWorld("Arm");
		var eighth = Math.PI / 8;
		check(near(arm.m0, Math.cos(eighth / 1), 2e-2) || near(arm.m0, Math.cos(Math.PI / 8), 2e-2),
			'a layer at half weight turns Arm half as far (${arm.m0})');
		upper.weight = 1;
		check(upper.setBone("Root", 0) && upper.bone == "Root", "a layer's bone is changed");
		frame(0);
		root = model.computeBoneWorld("Root");
		check(near(root.m13, 0, 1e-3), 'the layer now poses Root, at Wave\'s rest (${root.m13})');
		check(!upper.setBone("Nope") && upper.bone == "Root", "a bone the skeleton doesn't have is refused");
		upper.setBone("Arm", 0);
		upper.stop(0);
		frame(0);
		arm = model.computeBoneWorld("Arm");
		check(near(arm.m0, 1, 1e-3) && near(model.computeBoneWorld("Root").m13, 1, 1e-3), "a stopped layer leaves the base's pose");
	}

	// A third play during a cross-fade: Lift half played (Root at 1), then Wave over 0.4 seconds, then 0.1 seconds later Lift again over
	// 0.4: the fade starts from the pose as blended then (Root at 0.9), not from Wave's.
	static function thirdPlay():Void {
		var scene = started();
		var model = warden(scene);
		var base = model.base;
		base.play("Lift", 0);
		frame(.5);
		base.play("Wave", .4);
		frame(.1);
		var blended = model.computeBoneWorld("Root").m13;
		check(near(blended, .9, 1e-3), 'a quarter through the fade from Lift at 0.6 seconds, Root is at 0.9 ($blended)');
		base.play("Lift", .4);
		frame(.01);
		var root = model.computeBoneWorld("Root").m13;
		// The fade from 0.9 toward Lift at 0.01 seconds (Root at 0.02), 0.025 of the way.
		check(near(root, .9 + (.02 - .9) * .025, 1e-3), 'the third play fades from the pose as blended, without a jump ($root)');
		frame(.39);
		root = model.computeBoneWorld("Root").m13;
		check(near(root, .8, 1e-3), 'after the fade, Lift alone (${root})');
		// A fourth play during the fade from the third's.
		base.play("Wave", .4);
		frame(.1);
		base.play("Lift", .4);
		frame(.01);
		// The fade from Lift at 0.5 seconds (Root at 1) a quarter through toward Wave (Root at 0.75), then toward Lift at 0.01.
		root = model.computeBoneWorld("Root").m13;
		check(near(root, .75 + (.02 - .75) * .025, 1e-3), 'a fourth play fades from its blend too ($root)');
	}

	// A layer paused during a blend: its pose stands still, the blend from the animation before, the layer's presence and its mask
	// included, until it is resumed.
	static function pausedStill():Void {
		var scene = started();
		var model = warden(scene);
		var base = model.base;
		base.play("Lift", 0);
		frame(.5);
		base.play("Wave", .4);
		frame(.1);
		base.pause();
		var root = model.computeBoneWorld("Root").m13;
		frame(.2);
		check(near(model.computeBoneWorld("Root").m13, root, 1e-6),
			'a layer paused in a blend stands still ($root, then ${model.computeBoneWorld("Root").m13})');
		base.resume();
		frame(.1);
		check(model.computeBoneWorld("Root").m13 < root - .1, "resumed, the blend continues");
		var upper = model.createLayer("Arm");
		upper.play("Lift", .5);
		frame(.1);
		upper.setBone("Root", .5);
		frame(.1);
		upper.pause();
		var presence = upper.presence,
			mask = upper.mask.copy(),
			fade = upper.fade;
		frame(.2);
		check(upper.presence == presence && upper.mask.join(",") == mask.join(",") && upper.fade == fade,
			'a paused layer\'s presence and mask stand still (${upper.presence}, ${upper.mask})');
		upper.resume();
		frame(.1);
		check(upper.presence > presence, "resumed, the layer's presence continues");
	}

	// A model bound to an owner that is then disposed: the binding ends, and the model is posed by its own layers again.
	static function ownerDisposed():Void {
		var scene = started();
		var owner = warden(scene);
		var outfit = scene.world.root.add(new Model3d(data("plain.gltf")));
		outfit.transform.position.set(0, 0, -5);
		check(outfit.bindSkeleton(owner), "a model of the same skeleton is bound");
		owner.base.play("Wave", 0);
		outfit.base.play("Lift", 0);
		frame(.5);
		check(near(outfit.computeBoneWorld("Arm").m0, Math.sqrt(.5), 1e-3), "the bound model follows its owner's Wave");
		owner.dispose();
		frame(.25);
		var skeleton:helix.gyre.ModelSkeleton = cast outfit.posing;
		check(skeleton.owner == null, "a disposed owner ends the binding");
		check(near(outfit.computeBoneWorld("Arm").m0, 1, 1e-3) && outfit.computeBoneWorld("Root").m13 > .1,
			'the model is posed by its own layers again: Lift, which doesn\'t turn Arm (${outfit.computeBoneWorld("Arm").m0})');
	}

	// A model's listed animations sampled through its skeleton as the reference samples them, to the bit, across their lengths: each
	// prepared for the skeleton the model has now.
	static function sampledAsBefore(model:Model3d, label:String):Void {
		var skeleton:ModelSkeleton = cast model.posing;
		var count = skeleton.boneCount();
		var sampled = [for (_ in 0...count) new helix.math.Transform3d()],
			expected = [for (_ in 0...count) new helix.math.Transform3d()];
		check(skeleton.animations.length > 0, '$label: the model lists animations');
		for (animation in skeleton.animations)
			for (i in 0...150) {
				var time = animation.duration * (i - 10) / 128;
				skeleton.sample(animation, time, sampled);
				SamplingTests.reference(skeleton.skeleton, animation, time, expected);
				var mismatch = SamplingTests.mismatchOf(sampled, expected,
					SamplingTests.tolerancesOf(skeleton.skeleton, animation, skeleton.samplerOf(animation)), count);
				check(mismatch == null, '$label: ${animation.name} at $time is sampled as before ($mismatch)');
			}
	}

	static function addedAnimations():Void {
		var scene = started();
		var model = warden(scene);
		var moves:ResourceHandle<AnimationData> = app.resources.loadAnimationData("moves.gltf");
		model.addAnimations(moves);
		check(model.animationNames.length == 2, "animations added are listed once they are ready");
		var entry = ResourceTable.entryOf(moves.toInt());
		check(entry.uses == 1, "a model retains the animations added");
		for (_ in 0...3)
			frame();
		check(moves.ready && model.animationNames.length == 2 && model.animationNames.join(",") == "Wave,Lift",
			"an animation of the same name replaces the model's own");
		check(model.base.play("Wave", 0), "an added animation is played");
		frame(.5);
		var arm = model.computeBoneWorld("Arm");
		check(near(arm.m0, Math.sqrt(.5), 1e-3), "its tracks are matched to the model's bones by name, past the other file's extra bone");
		sampledAsBefore(model, "animations added");
		model.dispose();
		frame();
		check(entry.uses == 0, "a disposed model's added animations' uses end");
	}

	static function drawing():Void {
		var scene = started();
		var a = warden(scene), b = warden(scene);
		b.transform.position.set(2, 0, -5);
		a.base.play("Wave", 0);
		b.base.play("Lift", 0);
		frame(.5);
		var draws = drawn(0);
		var bodies = [for (d in draws) if (skinned(d)) d];
		check(bodies.length == 1 && bodies[0].instanceCount == 2, 'two models of one skinned mesh in two poses are one instanced draw (${bodies.length})');
		var body = bodies[0];
		var bones = [record(body, 0, 13), record(body, 1, 13)];
		check(bones.indexOf(0) >= 0 && bones.indexOf(2) >= 0, 'each record contains its model\'s first bone (${bones})');
		var updates = [for (line in graphics.log) if (StringTools.startsWith(line, "update")) line];
		check(updates.length == 1 && StringTools.endsWith(updates[0], " 0 0 192 1"), 'the palette is uploaded once a frame ($updates)');
		var palette = graphics.textureData.get(body.textures[app.renderer.installedModelPass.skinnedPrograms[0].paletteSlot]);
		var first = bones[0] == 0 ? 0 : 1;
		// The first model's Arm (the second bone of its skin): Wave's turn of an eighth, about Arm's place, the first number of its first
		// row, at 48 bytes a bone (three texels).
		var at = (first == 0 ? 1 : 3) * 48;
		check(palette != null && near(palette.getFloat(at), Math.sqrt(.5), 1e-3), "the palette contains each skin's matrices");
		check(body.pipeline.buffers[2].stride == 16 && body.pipeline.buffers[1].attributes.length == 5,
			"a skinned draw reads the bones' buffer and the record's bone");
		// The sword under Arm, at Arm's posed place: Arm at (0, 1) turned an eighth, the sword half a unit along its x.
		var swords = [for (d in draws) if (!skinned(d) && d.count == 3) d];
		check(swords.length == 1 && swords[0].instanceCount == 2, 'the swords are drawn (${swords.length})');
		// The sword's place in its file, (0.5, 1, 0), through each record's matrix: the first model's at Arm's turned place.
		var placed = [
			for (i in 0...2) [
				record(swords[0], i, 0) * .5 + record(swords[0], i, 1) + record(swords[0], i, 3),
				record(swords[0], i, 4) * .5 + record(swords[0], i, 5) + record(swords[0], i, 7)
			]
		];
		var turned = near(placed[0][0], .5 * Math.sqrt(.5), 1e-3) ? placed[0] : placed[1];
		var lifted = turned == placed[0] ? placed[1] : placed[0];
		check(near(turned[0], .5 * Math.sqrt(.5), 1e-3) && near(turned[1], 1 + .5 * Math.sqrt(.5), 1e-3),
			'a mesh under a bone is drawn at the bone\'s posed place (${placed})');
		check(near(lifted[0], 2.5, 1e-3) && near(lifted[1], 2, 1e-3), 'and the other model\'s at its lifted place (${lifted})');
		// Bounds in the pose.
		var bounds = b.computeBounds();
		check(bounds != null && near(bounds.maxY, 3, 1e-3) && near(bounds.minY, 1, 1e-3),
			'a skinned model\'s bounds follow its pose (${bounds.minY}, ${bounds.maxY})');
		// Below the view at rest (its top 2 above its place), in view as posed (3 above): the view's half height at 5 units is
		// 5 tan(fov / 2).
		var half = 5 * Math.tan(scene.world.camera.fieldOfView / 2);
		b.transform.position.set(0, -half - 2.5, -5);
		draws = drawn(0);
		check([for (d in draws) if (skinned(d)) d][0].instanceCount == 2, "a model is culled by its posed bounds, not its rest bounds");
	}

	// The hemisphere lights' sum is written into every lit program a frame draws through, the skinned one's too.
	static function hemisphere():Void {
		var scene = started();
		warden(scene).base.play("Wave");
		scene.world.root.add(Model3d.fromMesh(app.resources.createMesh3d(helix.geometry.Mesh3d.fromBox(1, 1, 1)))).transform.position.set(2, 0, -5);
		var sky = scene.world.root.add(new helix.gyre.HemisphereLight());
		sky.skyColor = 0xffffffff;
		sky.intensity = 1;
		var draws = drawn();
		var pass = app.renderer.installedModelPass;
		var lit = [
			for (d in draws)
				if (!skinned(d) && d.pipeline.buffers[0].attributes.length == 4) d
		];
		var body = [for (d in draws) if (skinned(d)) d];
		check(lit.length >= 1 && body.length == 1, "a lit box and a skinned body are drawn");
		check(near(skyOf(lit[0], pass.litProgram), 1) && near(skyOf(body[0], pass.skinnedPrograms[0]), 1),
			'the hemisphere\'s sky is written into the lit and the skinned lit programs (${skyOf(lit[0], pass.litProgram)}, ${skyOf(body[0], pass.skinnedPrograms[0])})');
	}

	// The red of a draw's skyLight, through its program's uniform place.
	static function skyOf(draw:Dynamic, program:helix.gyre.renderer.Program):Float {
		var place = program.shader.findUniformPlace(program.shader.getUniform("skyLight"));
		var block:haxe.io.Bytes = draw.uniforms[place.blockSlot] != null ? draw.uniforms[place.blockSlot] : draw.uniforms[4 + place.blockSlot];
		return block.getFloat(place.offset);
	}

	static function binding():Void {
		var scene = started();
		var owner = warden(scene);
		var outfit = owner.add(new Model3d(data("outfit.gltf")));
		check(outfit.bindSkeleton(owner), "a model of the same skeleton is bound");
		owner.base.play("Wave", 0);
		outfit.base.play("Lift", 0);
		frame(.5);
		var mine = outfit.computeBoneWorld("Arm"),
			theirs = owner.computeBoneWorld("Arm");
		check(near(mine.m0, theirs.m0) && near(mine.m13, theirs.m13) && near(mine.m0, Math.sqrt(.5), 1e-3),
			"a bound model is posed by its owner, its own layers ignored");
		var other = scene.world.root.add(new Model3d(data("other.gltf")));
		check(!other.bindSkeleton(owner), "a model whose skin names a bone the owner doesn't have isn't bound");
		check(!owner.bindSkeleton(scene.world.root.add(Model3d.fromMesh(app.resources.createMesh3d(helix.geometry.Mesh3d.fromBox(1, 1, 1))))),
			"a model without a skeleton can't be followed");
		check(outfit.bindSkeleton(null), "bound to null, a model is posed by its own layers again");
		frame(0);
		check(near(outfit.computeBoneWorld("Arm").m0, 1, 1e-3), "its own layers pose it: Lift, which doesn't turn Arm");
		// A node following a bone.
		var hand = owner.createBoneNode("Arm");
		check(hand != null && hand.parent == owner && owner.createBoneNode("Nope") == null, "a node follows a bone, under the model");
		var held = hand.add(new Node3d());
		held.transform.position.set(.5, 0, 0);
		frame(0);
		var place = held.computeWorldPosition();
		check(near(place.x, .5 * Math.sqrt(.5), 1e-3) && near(place.y, 1 + .5 * Math.sqrt(.5), 1e-3) && near(place.z, -5),
			'a node under a bone\'s node is placed by the bone (${place.x}, ${place.y})');
	}

	static function replacing():Void {
		var scene = started();
		var model = warden(scene);
		var upper = model.createLayer("Arm");
		upper.play("Wave", 0);
		frame(.25);
		sampledAsBefore(model, "the warden's data");
		model.modelDataHandle = data("plain.gltf");
		frame(.25);
		sampledAsBefore(model, "data of the same skeleton");
		check(model.layers[0] == upper && upper.state == Playing && upper.animationName == "Wave" && near(upper.time, .5, 1e-3),
			"data of the same skeleton with the animation retains the layer playing where it is");
		model.modelDataHandle = data("outfit.gltf");
		frame(.25);
		check(model.layers.length == 1 && model.layers[0] == upper, "data of the same skeleton retains the layers");
		check(model.animationNames.length == 0 && upper.animationName == null && upper.state == Stopped,
			"an animation the new data doesn't have stops its layer");
		model.modelDataHandle = data("other.gltf");
		frame();
		check(model.layers.length == 0 && model.base.state == Stopped, "data of another skeleton discards the layers");
	}

	static function main():Void {
		installation();
		playing();
		layers();
		thirdPlay();
		pausedStill();
		ownerDisposed();
		addedAnimations();
		drawing();
		binding();
		hemisphere();
		replacing();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}

/** A scene that loads model files in its preload. */
class LoadingScene extends LayeredScene {
	final paths:Array<String>;

	/** Creates the scene.

		@param paths  The model files' paths. */
	public function new(paths:Array<String>) {
		super();
		this.paths = paths;
	}

	override public function preload(resources:helix.gyre.Resources):Void
		for (path in paths)
			resources.loadModelData(path);
}
