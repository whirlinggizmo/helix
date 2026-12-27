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
	base, its weight, its stop and its bone changed; bones turned over the layers' pose (setBoneTurn); bindSkeleton, a binding ended by its owner's disposal, a node following a bone, computeBoneWorld; the skinned parts drawn
	through the skinned programs, their records' first bones, the bone palette written once a frame, models of one mesh in two poses one
	instanced draw; a mesh placed under a bone drawn at its posed place; a skinned part's bounds in its pose; data of the same skeleton
	retaining the layers, and of another discarding them; and a model's animations, its data's and those added, sampled as `SamplingTests`' reference samples them; one layer alone at full weight posed by its sample, the bones it doesn't move placed once, the same to the bit as the layers applied over the rest pose, across times, animations and the robot's, and each state that blends (a cross-fade, a frozen pose, a weight or presence below 1, a mask, a second layer, a binding) posed by the layers; and the models of one data sharing its animations' samplers. The files are `SkinnedFiles`'. */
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
		files.files.set("robot.glb", SamplingTests.robotFile());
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
		return bytes.getFloat(offset + (first + instance) * 72 + float * 4);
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
		check(model.animator.base != null, "a model with a skeleton has a base layer");
		check(Application.advanceSkeletons != null && ModelPass.poseModel != null, "reading a skeleton installs the skinning");
		check(Model3d.fromMesh(app.resources.createMeshData(helix.geometry.MeshData.fromBox(1, 1, 1))).animator.base == null,
			"a model without a skeleton doesn't have a base layer");
	}

	static function playing():Void {
		var scene = started();
		var model = warden(scene);
		var base = model.animator.base;
		check(base.state == Stopped && base.animationName == null && base.bone == null, "the base layer is stopped and poses every bone");
		check(model.animations.animationNames.join(",") == "Wave,Lift", 'the data\'s animations are listed (${model.animations.animationNames})');
		check(!base.play("Dance") && base.state == Stopped, "an animation the model doesn't have isn't played");
		check(base.play("Wave", 0) && base.state == Playing && base.animationName == "Wave", "an animation is played");
		check(model.animations.findAnimation("Lift") != null && model.animations.findAnimation("Dance") == null,
			"the library locates an animation by its name");
		check(model.skeleton != null && model.skeleton.findBone("Arm") >= 0, "the skeleton is the data's");
		check(model.animator.play("Lift", 0) && base.animationName == "Lift" && model.animator.play("Wave", 0), "the animator plays on the base layer");
		frame(.5);
		var arm = model.computeBoneWorld("Arm");
		check(near(arm.m0, Math.sqrt(.5), 1e-3) && near(arm.m1, Math.sqrt(.5), 1e-3),
			'half a second of Wave turns Arm an eighth of a turn (${arm.m0}, ${arm.m1})');
		check(near(arm.m12, 0) && near(arm.m13, 1) && near(arm.m14, -5), "a bone's world place includes the model's");
		check(model.computeBoneWorld("Nope") == null, "a bone the skeleton doesn't have");
		frame(.75);
		check(near(base.time, .25, 1e-3), 'a looping animation wraps (${base.time})');
		check(base.duration == 1, "the layer has the animation's length");
		base.time = 5.25;
		check(near(base.time, .25), 'a time past the end of a looping animation is wrapped around (${base.time})');
		base.time = -.25;
		check(near(base.time, .75), "and one before its start");
		base.time = 1;
		check(base.time == 1, "its end is as it was set");
		base.time = Math.NaN;
		check(base.time == 0, "one that isn't a number is its start");
		model.animator.play("Wave", 0, false);
		base.time = 5;
		check(base.time == 1, "the time in one that doesn't loop is clamped");
		model.animator.play("Wave", 0);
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
		check(model.animator.createAnimationLayer("Nope") == null, "a layer on a bone the skeleton doesn't have");
		var upper = model.animator.createAnimationLayer("Arm");
		check(upper != null
			&& upper.bone == "Arm"
			&& model.animator.animationLayers.length == 1
			&& model.animator.animationLayers[0] == upper,
			"a layer is created on a bone");
		model.animator.base.play("Lift", 0);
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
		var whole = model.animator.createAnimationLayer();
		check(whole != null && whole.bone == null && model.animator.animationLayers.length == 2, "a layer without a bone is created");
		whole.play("Wave", 0);
		frame(0);
		check(near(model.computeBoneWorld("Root").m13, 0, 1e-3), "a layer without a bone poses every bone, Root included");
		check(new Model3d().animator.createAnimationLayer() == null, "a model without a skeleton doesn't create a layer without a bone either");
	}

	// Bones turned over the layers' pose (Animator3d.setBoneTurn): about the model's axes, over the animation, not adding up, the bones
	// under a turned one turned with it, both turns added, removed with null, and over a blend space's pose.
	static function boneTurns():Void {
		var scene = started();
		var model = warden(scene);
		var animator = model.animator, half = Math.sqrt(.5);
		var quarter = helix.math.Quaternion.fromAxisAngle(0, 1, 0, Math.PI / 2);
		check(!animator.setBoneTurn("Nope", quarter), "a bone the skeleton doesn't have isn't turned");
		check(!new Model3d().animator.setBoneTurn("Arm", quarter), "a model without a skeleton doesn't turn a bone");
		animator.base.play("Wave", 0);
		frame(.5);
		check(fast(model), "one animation is posed on the fast path");
		check(animator.setBoneTurn("Arm", quarter), "a bone is turned");
		quarter.makeIdentity();
		for (_ in 0...3) {
			frame(0);
			// Wave at its middle turns Arm's x axis an eighth toward y; a quarter about the model's y then turns its x part to -z.
			var arm = model.computeBoneWorld("Arm");
			check(near(arm.m0, 0, 1e-3) && near(arm.m1, half, 1e-3) && near(arm.m2, -half, 1e-3),
				'the turn is over the pose, about the model\'s axes, and doesn\'t add up (${arm.m0}, ${arm.m1}, ${arm.m2})');
		}
		helix.math.Quaternion.fromAxisAngle(0, 1, 0, Math.PI / 2, quarter);
		var before = model.computeBoneWorld("Arm");
		animator.setBoneTurn("Root", quarter);
		frame(0);
		var arm = model.computeBoneWorld("Arm"),
			root = model.computeBoneWorld("Root");
		check(near(root.m0, 0, 1e-3) && near(root.m2, -1, 1e-3), 'Root is turned (${root.m0}, ${root.m2})');
		check(near(arm.m0, -half, 1e-3) && near(arm.m1, half, 1e-3) && near(arm.m2, 0, 1e-3),
			'the turns add up down the skeleton: Arm half a turn (${arm.m0}, ${arm.m1}, ${arm.m2})');
		check(near(before.m13, arm.m13, 1e-3), "a turn about y doesn't raise the bone");
		// Turned back by Arm: the bones under Root end where the animation has them.
		helix.math.Quaternion.fromAxisAngle(0, 1, 0, -Math.PI / 2, quarter);
		animator.setBoneTurn("Arm", quarter);
		frame(0);
		arm = model.computeBoneWorld("Arm");
		check(near(arm.m0, half, 1e-3) && near(arm.m1, half, 1e-3) && near(arm.m2, 0, 1e-3), "a turn back by the bone under it");
		check(animator.setBoneTurn("Root", null) && animator.setBoneTurn("Arm", null) && animator.setBoneTurn("Arm", null), "the turns are removed");
		frame(0);
		arm = model.computeBoneWorld("Arm");
		check(near(arm.m0, half, 1e-3) && near(arm.m1, half, 1e-3) && near(arm.m2, 0, 1e-3), "the animation's pose again");
		check(fast(model), "on the fast path again");
	}

	// A third play during a cross-fade: Lift half played (Root at 1), then Wave over 0.4 seconds, then 0.1 seconds later Lift again over
	// 0.4: the fade starts from the pose as blended then (Root at 0.9), not from Wave's.
	static function thirdPlay():Void {
		var scene = started();
		var model = warden(scene);
		var base = model.animator.base;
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
		var base = model.animator.base;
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
		var upper = model.animator.createAnimationLayer("Arm");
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
		owner.animator.base.play("Wave", 0);
		outfit.animator.base.play("Lift", 0);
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
		model.animations.addAnimations(moves);
		check(model.animations.animationNames.length == 2, "animations added are listed once they are ready");
		var entry = ResourceTable.entryOf(moves.toInt());
		check(entry.uses == 1, "a model retains the animations added");
		for (_ in 0...3)
			frame();
		check(moves.ready && model.animations.animationNames.length == 2 && model.animations.animationNames.join(",") == "Wave,Lift",
			"an animation of the same name replaces the model's own");
		check(model.animator.base.play("Wave", 0), "an added animation is played");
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
		a.animator.base.play("Wave", 0);
		b.animator.base.play("Lift", 0);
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
		warden(scene).animator.base.play("Wave");
		scene.world.root.add(Model3d.fromMesh(app.resources.createMeshData(helix.geometry.MeshData.fromBox(1, 1, 1)))).transform.position.set(2, 0, -5);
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
		owner.animator.base.play("Wave", 0);
		outfit.animator.base.play("Lift", 0);
		frame(.5);
		var mine = outfit.computeBoneWorld("Arm"),
			theirs = owner.computeBoneWorld("Arm");
		check(near(mine.m0, theirs.m0) && near(mine.m13, theirs.m13) && near(mine.m0, Math.sqrt(.5), 1e-3),
			"a bound model is posed by its owner, its own layers ignored");
		var other = scene.world.root.add(new Model3d(data("other.gltf")));
		check(!other.bindSkeleton(owner), "a model whose skin names a bone the owner doesn't have isn't bound");
		check(!owner.bindSkeleton(scene.world.root.add(Model3d.fromMesh(app.resources.createMeshData(helix.geometry.MeshData.fromBox(1, 1, 1))))),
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
		var upper = model.animator.createAnimationLayer("Arm");
		upper.play("Wave", 0);
		frame(.25);
		sampledAsBefore(model, "the warden's data");
		model.modelHandle = data("plain.gltf");
		frame(.25);
		sampledAsBefore(model, "data of the same skeleton");
		check(model.animator.animationLayers[0] == upper
			&& upper.state == Playing
			&& upper.animationName == "Wave"
			&& near(upper.time, .5, 1e-3),
			"data of the same skeleton with the animation retains the layer playing where it is");
		model.modelHandle = data("outfit.gltf");
		frame(.25);
		check(model.animator.animationLayers.length == 1
			&& model.animator.animationLayers[0] == upper, "data of the same skeleton retains the layers");
		check(model.animations.animationNames.length == 0 && upper.animationName == null && upper.state == Stopped,
			"an animation the new data doesn't have stops its layer");
		model.modelHandle = data("other.gltf");
		frame();
		check(model.animator.animationLayers.length == 0
			&& model.animator.base.state == Stopped, "data of another skeleton discards the layers");
	}

	// Whether two numbers are the same to the bit: equal, and 0 and -0 apart.
	static function same(a:Float, b:Float):Bool
		return a == b && (a != 0 || 1 / a == 1 / b);

	// The first bone of a model's skeleton whose pose or place differs from those the general path computes beside them (each layer
	// applied in order over the rest pose, then every bone placed), as a message; null when every bone is the same to the bit.
	static function differenceFromLayers(model:Model3d):Null<String> {
		var skeleton:ModelSkeleton = cast model.posing;
		var count = skeleton.boneCount();
		var pose = [for (_ in 0...count) new helix.math.Transform3d()],
			worlds = [for (_ in 0...count) new Matrix4()];
		skeleton.poseLayers(pose);
		skeleton.placeBones(pose, worlds);
		for (i in 0...count) {
			var a = skeleton.pose[i], b = pose[i];
			var mine = [
				a.position.x,
				a.position.y,
				a.position.z,
				a.rotation.x,
				a.rotation.y,
				a.rotation.z,
				a.rotation.w,
				a.scale.x,
				a.scale.y,
				a.scale.z
			].concat(skeleton.worlds[i].toArray());
			var theirs = [
				b.position.x,
				b.position.y,
				b.position.z,
				b.rotation.x,
				b.rotation.y,
				b.rotation.z,
				b.rotation.w,
				b.scale.x,
				b.scale.y,
				b.scale.z
			].concat(worlds[i].toArray());
			for (k in 0...mine.length)
				if (!same(mine[k], theirs[k]))
					return 'bone $i (${skeleton.skeleton.bones[i].name}), number $k: ${mine[k]}, the layers ${theirs[k]}';
		}
		return null;
	}

	// Whether a model's last pose followed the fast path: one layer's sample as the pose, the bones its animation doesn't move placed
	// before.
	static function fast(model:Model3d):Bool {
		var skeleton:ModelSkeleton = cast model.posing;
		return skeleton.placedBy != null;
	}

	// A model posed as the general path poses it, to the bit, the fast path followed or not as expected.
	static function posedAsLayers(model:Model3d, fastPath:Bool, label:String):Void {
		var difference = differenceFromLayers(model);
		check(difference == null, '$label: posed as the layers pose it ($difference)');
		check(fast(model) == fastPath, '$label: the fast path ${fastPath ? "is" : "isn't"} followed');
	}

	// Frames of a second's sixtieth, each pose checked.
	static function framesAsLayers(model:Model3d, frames:Int, fastPath:Bool, label:String):Void
		for (i in 0...frames) {
			frame();
			posedAsLayers(model, fastPath, '$label, frame $i');
		}

	// One animation alone at full weight is sampled into the pose, the bones it doesn't move placed once: the same pose and places to
	// the bit as each layer applied over the rest pose, across times and animations; every state that blends falls back to the
	// layers and matches too.
	static function fastPose():Void {
		var scene = started();
		var model = warden(scene);
		var base = model.animator.base;
		base.play("Wave", 0);
		framesAsLayers(model, 5, true, "Wave alone");
		for (i in 0...40) {
			base.time = i / 32;
			frame(0);
			posedAsLayers(model, true, 'Wave at ${base.time}');
		}
		var skeleton:ModelSkeleton = cast model.posing;
		var wave = skeleton.placedBy;
		check(wave.movedBones.join(",") == "2", 'Wave moves Arm alone (${wave.movedBones})');
		// A cross-fade from Wave to Lift, then Lift alone: Root's place changes with the animation.
		base.play("Lift", .25);
		framesAsLayers(model, 10, false, "a cross-fade from Wave to Lift");
		frame(.2);
		framesAsLayers(model, 10, true, "Lift alone after the fade");
		check(skeleton.placedBy.movedBones.join(",") == "1,2", 'Lift moves Root and Arm under it (${skeleton.placedBy.movedBones})');
		// Wave played again at once: Root's place is its rest's again, not Lift's last.
		base.play("Wave", 0);
		frame();
		posedAsLayers(model, true, "Wave played at once after Lift");
		check(near(model.computeBoneWorld("Root").m13, 0), "Root at rest under Wave, its place computed again");
		// A play during a fade, frozen: blended, then alone.
		base.play("Lift", .25);
		frame(.1);
		base.play("Wave", .25);
		framesAsLayers(model, 5, false, "a play during a fade, from the pose frozen");
		frame(.2);
		framesAsLayers(model, 20, true, "Wave alone after the frozen fade");
		check(near(model.computeBoneWorld("Root").m13, 0), "Root at rest after a fade through Lift");
		// The general path between two fast poses of the same animation: Lift moves Root through a fade, then Wave alone at once.
		base.play("Lift", .5);
		framesAsLayers(model, 10, false, "a fade toward Lift");
		base.play("Wave", 0);
		frame();
		posedAsLayers(model, true, "Wave at once after the fade toward Lift");
		check(near(model.computeBoneWorld("Root").m13, 0), "Root's place computed again after the general path");
		// The weight below 1.
		base.weight = .5;
		framesAsLayers(model, 3, false, "Wave at half weight");
		base.weight = 1;
		framesAsLayers(model, 3, true, "Wave at full weight again");
		// Paused: still the animation alone.
		base.pause();
		framesAsLayers(model, 3, true, "Wave paused");
		base.resume();
		// Stopped over a blend: the presence below 1, then every layer stopped.
		base.stop(.25);
		framesAsLayers(model, 5, false, "Wave blended out");
		frame(.5);
		posedAsLayers(model, false, "every layer stopped: the rest pose");
		// Played from stopped over a blend: the presence rising.
		base.play("Lift", .25);
		framesAsLayers(model, 5, false, "Lift blended in");
		frame(.2);
		framesAsLayers(model, 20, true, "Lift blended in, then alone");
		// A second layer.
		var upper = model.animator.createAnimationLayer("Arm");
		upper.play("Wave", 0);
		framesAsLayers(model, 5, false, "a second layer over the base");
		upper.stop(0);
		framesAsLayers(model, 3, true, "a second layer stopped: the base alone");
		// A layer created on a bone has a mask, even alone.
		base.stop(0);
		upper.play("Wave", 0);
		framesAsLayers(model, 3, false, "a layer on a bone alone, its mask");
		// A mask on the base layer.
		upper.stop(0);
		base.play("Wave", 0);
		framesAsLayers(model, 3, true, "the base alone again");
		base.setBone("Arm", 0);
		framesAsLayers(model, 3, false, "the base on a bone, its mask");
		// A model bound to another follows its pose, its layers not applied.
		var owner = warden(scene);
		var outfit = scene.world.root.add(new Model3d(data("plain.gltf")));
		outfit.animator.base.play("Lift", 0);
		framesAsLayers(outfit, 3, true, "a model of the same skeleton alone");
		check(outfit.bindSkeleton(owner), "a model of the same skeleton is bound");
		owner.animator.base.play("Wave", 0);
		framesAsLayers(outfit, 3, false, "a bound model");
		framesAsLayers(owner, 3, true, "its owner");
		outfit.bindSkeleton(null);
		framesAsLayers(outfit, 3, true, "a model unbound");
		check(near(outfit.computeBoneWorld("Root").m13, 2 * (outfit.animator.base.time), 1e-3), "a model unbound is posed by its own Lift");
		// Animations added from another file, retargeted past its extra bone.
		var added = warden(scene);
		added.animations.addAnimations(app.resources.loadAnimationData("moves.gltf"));
		for (_ in 0...3)
			frame();
		added.animator.base.play("Wave", 0);
		framesAsLayers(added, 10, true, "an animation added, retargeted");
		added.animator.base.play("Lift", 0);
		framesAsLayers(added, 10, true, "another animation added, retargeted");
		// Data of the same skeleton.
		added.modelHandle = data("plain.gltf");
		framesAsLayers(added, 5, true, "data of the same skeleton");
		// The file read again with Root raised half a unit at rest: under Wave, Root's place is still, and computed again for the new
		// data.
		var single = warden(scene);
		single.animator.base.play("Wave", 0);
		framesAsLayers(single, 3, true, "the warden before its file changes");
		var document:Dynamic = haxe.Json.parse(SkinnedFiles.model());
		var nodes:Array<Dynamic> = document.nodes;
		for (node in nodes)
			if (node.name == "Root")
				node.translation = [0, .5, 0];
		files.files.set("warden.gltf", Bytes.ofString(haxe.Json.stringify(document)));
		app.assets.notifyChanged("warden.gltf");
		for (_ in 0...4)
			frame();
		posedAsLayers(single, true, "the warden read again");
		check(near(single.computeBoneWorld("Root").m13, .5, 1e-3), 'Root\'s still place is the new data\'s (${single.computeBoneWorld("Root").m13})');
		framesAsLayers(single, 5, true, "the warden read again, playing");
		// Two models of the same data share their samplers, and those of an animation added to both.
		var first = warden(scene), second = warden(scene);
		first.animator.base.play("Wave", 0);
		second.animator.base.play("Wave", 0);
		frame();
		var firstSkeleton:ModelSkeleton = cast first.posing,
			secondSkeleton:ModelSkeleton = cast second.posing;
		check(firstSkeleton.placedBy != null
			&& firstSkeleton.placedBy == secondSkeleton.placedBy, "models of the same data share a sampler");
		check(firstSkeleton.placedBy != wave, "the data read again has samplers of its own");
		var addedSkeleton:ModelSkeleton = cast added.posing;
		var third = warden(scene);
		third.animations.addAnimations(app.resources.loadAnimationData("moves.gltf"));
		for (_ in 0...3)
			frame();
		third.animator.base.play("Lift", 0);
		added.modelHandle = data("warden.gltf");
		added.animator.base.play("Lift", 0);
		frame();
		var thirdSkeleton:ModelSkeleton = cast third.posing;
		check(thirdSkeleton.placedBy != null && thirdSkeleton.placedBy == addedSkeleton.placedBy,
			"models of the same data share the sampler of an animation added to both");
		posedAsLayers(third, true, "an animation added, beside another model's");
		posedAsLayers(added, true, "the other model's");
		// The robot of Gyre's skinning example dancing: Robot_Dance alone on each.
		var robot = data("robot.glb");
		for (_ in 0...4)
			frame();
		var robots = [
			for (i in 0...3) {
				var model = scene.world.root.add(new Model3d(robot));
				model.animator.base.play(model.animations.animationNames[0], 0);
				model.animator.base.time = i * .37;
				model;
			}
		];
		for (i in 0...90) {
			frame(i % 7 == 0 ? .1 : 1 / 60);
			for (model in robots)
				posedAsLayers(model, true, 'a robot dancing, frame $i');
		}
		var dancing:ModelSkeleton = cast robots[0].posing;
		check(dancing.placedBy != null
			&& dancing.placedBy == (cast robots[2].posing : ModelSkeleton).placedBy, "the robots share one sampler");
		check(dancing.placedBy.movedBones.length < dancing.boneCount(),
			'Robot_Dance leaves bones still (${dancing.placedBy.movedBones.length} of ${dancing.boneCount()} moved)');
		for (name in robots[0].animations.animationNames) {
			robots[0].animator.base.play(name, 0);
			framesAsLayers(robots[0], 20, true, 'a robot playing $name');
			robots[0].animator.base.play(robots[0].animations.animationNames[0], .2);
			framesAsLayers(robots[0], 6, false, 'a robot fading from $name');
		}
	}

	// Application.performance: a frame's draws as the GPU received them, its skinned models and bones, its times, and the averages.
	static function performance():Void {
		var scene = started();
		var a = warden(scene), b = warden(scene);
		b.transform.position.set(2, 0, -5);
		a.animator.base.play("Wave", 0);
		b.animator.base.play("Lift", 0);
		frame(.5);
		// Measured from the frame after the first read.
		var p = app.performance;
		check(p.drawCount == 0 && p.frameTime == 0, "the figures 0 before a frame is measured");
		graphics.forget();
		frame();
		var instances = 0, triangles = 0;
		for (d in graphics.draws) {
			instances += d.instanceCount;
			triangles += Std.int(d.count / 3) * d.instanceCount;
		}
		check(p.drawCount == graphics.draws.length && p.instanceCount == instances && p.triangleCount == triangles,
			'the draws counted as submitted: ${p.drawCount} of ${graphics.draws.length}, ${p.instanceCount} instances, ${p.triangleCount} triangles');
		check(p.skinnedModelCount == 2 && p.boneCount == 2 * a.useSkeleton().data.skins[0].boneIndices.length,
			'two skinned models\' bones: ${p.skinnedModelCount}, ${p.boneCount}');
		check(p.physicsStepCount == 1 && p.bodyCount == 0 && p.shadowDrawCount == 0, "a step without bodies, without shadows");
		check(p.frameTime >= p.drawTime && p.frameTime >= p.updateTime && p.drawTime >= 0 && p.skinningTime >= 0 && p.presentTime >= 0 && p.animationTime >= 0,
			"the times within the frame's");
		var average = p.computeAverage(4);
		check(average.drawCount == p.drawCount && average.skinnedModelCount == 2, "an average of frames alike");
		var out = new helix.gyre.Performance();
		check(p.computeAverage(1, out) == out && out.drawCount == p.drawCount && out.frameTime == p.frameTime, "an average of the last frame into out");
	}

	static function main():Void {
		installation();
		playing();
		layers();
		boneTurns();
		thirdPlay();
		pausedStill();
		ownerDisposed();
		addedAnimations();
		drawing();
		binding();
		hemisphere();
		replacing();
		fastPose();
		performance();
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
