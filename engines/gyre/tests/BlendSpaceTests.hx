import haxe.io.Bytes;
import helix.gyre.AnimationData;
import helix.gyre.BlendSpace;
import helix.gyre.Model3d;
import helix.gyre.ResourceHandle;
import helix.services.models.ModelData;

/** Checks Gyre's blend spaces and animation events over the platform's fakes, with `SkinnedFiles`' model (Wave turning Arm a quarter
	turn over a second, Lift moving Root up 2 units): a blend space's weights, summing to 1, at its points, within a triangle, outside its
	outline, on a line and at a single point, four points on one circle joined without overlapping triangles; a layer playing a blend
	space posed by its weights, its animations in step, the animation of the greatest weight its animationName, an animation's phase, its blend space and
	position read back, a blend space with an animation the model doesn't have refused, a play from a blend space and a stop; an
	animation's events reported to onEvent with its name, an event at the start as play starts, each loop's again, each once
	across frames, the end of an animation that doesn't loop before onComplete, an animation blended out silent, the heaviest animation's alone in
	a blend space, an added animation sharing its data's events; and an animation found by the part after the last "|" of its name, by a model and by
	an animation data (`AnimationData.findAnimation`), but not when two names end with that part. */
@:access(helix.gyre)
@:access(SkinningTests)
class BlendSpaceTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-4):Bool
		return Math.abs(a - b) <= tolerance;

	// The weights of a blend space at a position, rounded to 4 places, joined.
	static function weighed(space:BlendSpace, x:Float, y:Float):String {
		var weights = [for (_ in space.animationNames) 0.];
		space.computeWeights(x, y, weights);
		var sum = 0.;
		for (w in weights)
			sum += w;
		check(near(sum, 1, 1e-9), 'the weights at $x, $y sum to 1 ($weights)');
		return [for (w in weights) Math.round(w * 10000) / 10000].join(",");
	}

	static function weights():Void {
		var running = new BlendSpace();
		check(running.animationNames.length == 0, "a blend space starts without animations");
		running.add("Idle", 0, 0);
		check(weighed(running, 5, -3) == "1", "a single point plays its animation alone");
		running.add("Run", 0, 1);
		running.add("Back", 0, -1);
		running.add("Left", -1, 0);
		running.add("Right", 1, 0);
		check(running.animationNames.join(",") == "Idle,Run,Back,Left,Right", "the names in the order added");
		check(weighed(running, 0, 0) == "1,0,0,0,0", "at a point, its animation alone");
		check(weighed(running, 0, 1) == "0,1,0,0,0", "at another point");
		check(weighed(running, 0, .5) == "0.5,0.5,0,0,0", "halfway between two points");
		check(weighed(running, .5, .5) == "0,0.5,0,0,0.5", "within a triangle, by nearness to its corners");
		check(weighed(running, .25, .25) == "0.5,0.25,0,0,0.25", "a triangle's three corners");
		check(weighed(running, 0, 2) == "0,1,0,0,0", "outside, at the nearest place on the outline: a point");
		check(weighed(running, 2, 2) == "0,0.5,0,0,0.5", "outside, at the nearest place on the outline: an edge");
		check(weighed(running, -.5, -.5) == "0,0,0.5,0.5,0", "the opposite side");

		var line = new BlendSpace();
		line.add("Walk", 1, 0);
		line.add("Stand", 0, 0);
		line.add("Run", 3, 0);
		check(weighed(line, 2, 0) == "0.5,0,0.5", "points on a line: the two either side");
		check(weighed(line, .5, 7) == "0.5,0.5,0", "on a line, a position off it placed along it");
		check(weighed(line, -1, 0) == "0,1,0" && weighed(line, 9, 0) == "0,0,1", "past either end, the end's");

		// Four points on one circle form two pairs of triangles; one pair is retained.
		var square = new BlendSpace();
		square.add("A", -1, -1);
		square.add("B", 1, -1);
		square.add("C", 1, 1);
		square.add("D", -1, 1);
		weighed(square, 0, 0);
		square.computeWeights(0, 0, [0., 0, 0, 0]);
		check(Std.int(square.triangles.length / 3) == 2, "four points on one circle joined by two triangles");
		check(weighed(square, -1, 1) == "0,0,0,1", "a corner of the square");
	}

	static function warden(scene:LayeredScene):Model3d
		return SkinningTests.warden(scene);

	static function blending():Void {
		var scene = SkinningTests.started();
		var model = warden(scene);
		var base = model.animator.base;
		var space = new BlendSpace();
		space.add("Wave", 0, 0);
		space.add("Lift", 1, 0);
		var missing = new BlendSpace();
		missing.add("Wave", 0, 0);
		missing.add("Dance", 1, 0);
		check(!base.playBlendSpace(missing) && base.state == Stopped && base.blendSpace == null,
			"a blend space with an animation the model doesn't have isn't played");
		check(!base.playBlendSpace(new BlendSpace()), "an empty blend space isn't played");
		base.setBlendPosition(.5, 0);
		check(base.blendX == .5 && base.blendY == 0, "the blend position read back");
		check(base.playBlendSpace(space, 0) && base.state == Playing && base.blendSpace == space, "a blend space is played");
		check(base.animationName == "Wave", 'the first of two equal weights names the layer\'s animation (${base.animationName})');
		SkinningTests.frame(.5);
		check(near(base.time, .5, 1e-3), 'the time in the blend\'s length (${base.time})');
		var root = model.computeBoneWorld("Root"),
			arm = model.computeBoneWorld("Arm");
		check(near(root.m13, .5, 1e-3), 'Root half lifted: Lift at its middle, by half (${root.m13})');
		// A sixteenth of a turn: an eighth of a half turn.
		var turn = Math.PI / 8;
		check(near(arm.m0, Math.cos(turn), 1e-3) && near(arm.m1, Math.sin(turn), 1e-3),
			'Arm a sixteenth of a turn: Wave at its middle, by half (${arm.m0}, ${arm.m1})');
		base.setBlendPosition(.9, 0);
		check(base.animationName == "Lift", "the animation of the greatest weight names the layer's");
		SkinningTests.frame(.25);
		root = model.computeBoneWorld("Root");
		check(near(root.m13, .9 * 2 * .75, 1e-3), 'the weights follow the position at once, the animations in step (${root.m13})');
		base.setBlendPosition(5, 0);
		SkinningTests.frame(.35);
		check(near(model.computeBoneWorld("Root").m13, .2, 1e-3) && near(base.time, .1, 1e-3),
			'the blend loops, past the outline at Lift\'s point (${model.computeBoneWorld("Root").m13}, ${base.time})');
		check(base.play("Wave", 0) && base.blendSpace == null && base.animationName == "Wave", "a play after a blend space");
		base.playBlendSpace(space, 0);
		base.stop(0);
		check(base.blendSpace == null && base.state == Stopped && base.animationName == null, "a stop ends the blend space");
		base.playBlendSpace(space, .5);
		SkinningTests.frame(.25);
		base.play("Wave", .5);
		SkinningTests.frame(.1);
		check(base.animationName == "Wave" && base.state == Playing, "a play blended from a blend space");
		// A phase starts an animation further into its cycle: Lift a quarter ahead, then a quarter behind (a phase of -0.25 is 0.75).
		var ahead = new BlendSpace();
		ahead.add("Lift", 0, 0, .25);
		base.playBlendSpace(ahead, 0);
		SkinningTests.frame(.5);
		check(near(model.computeBoneWorld("Root").m13, 1.5, 1e-3) && near(base.time, .5, 1e-3),
			'a phase of 0.25: Lift at 0.75 when the blend is at 0.5 (${model.computeBoneWorld("Root").m13}, ${base.time})');
		var behind = new BlendSpace();
		behind.add("Lift", 0, 0, -.25);
		base.playBlendSpace(behind, 0);
		SkinningTests.frame(.5);
		check(near(model.computeBoneWorld("Root").m13, .5, 1e-3), 'a phase of -0.25 wraps: Lift at 0.25 (${model.computeBoneWorld("Root").m13})');
		base.stop(0);
	}

	static function events():Void {
		var scene = SkinningTests.started();
		var model = warden(scene);
		var base = model.animator.base;
		var handle:ResourceHandle<ModelData> = SkinningTests.data("warden.gltf");
		var data = handle.resource;
		var wave = data.animations[data.findAnimation("Wave")],
			lift = data.animations[data.findAnimation("Lift")];
		wave.addEvent(0, "start");
		wave.addEvent(.25, "a");
		wave.addEvent(.75, "b");
		lift.addEvent(.5, "up");
		lift.addEvent(1, "top");
		var heard:Array<String> = [];
		base.onEvent = (event, animation) -> heard.push('$animation:$event');
		base.play("Wave", 0);
		SkinningTests.frame(.5);
		check(heard.join(",") == "Wave:start,Wave:a", 'an event at the start as play starts, then those passed ($heard)');
		heard.resize(0);
		SkinningTests.frame(.6);
		check(heard.join(",") == "Wave:b,Wave:start", 'across the loop, each loop\'s events again ($heard)');
		heard.resize(0);
		for (_ in 0...60)
			SkinningTests.frame(1 / 60);
		check(heard.join(",") == "Wave:a,Wave:b,Wave:start", 'a second in frames, each event once ($heard)');
		heard.resize(0);
		var completed = "";
		base.onComplete = name -> completed = heard.join(",");
		base.play("Lift", 0, false);
		SkinningTests.frame(1.5);
		check(completed == "Lift:up,Lift:top" && heard.join(",") == completed,
			'the end of an animation that doesn\'t loop reported before onComplete ($heard)');
		heard.resize(0);
		base.play("Wave", 0);
		SkinningTests.frame(.1);
		heard.resize(0);
		base.play("Lift", 1);
		SkinningTests.frame(.3);
		check(heard.length == 0, 'Wave blended out doesn\'t report its events ($heard)');
		base.time = .9;
		SkinningTests.frame(.05);
		check(heard.length == 0, 'an event skipped by setting the time isn\'t reported ($heard)');
		heard.resize(0);
		var space = new BlendSpace();
		space.add("Wave", 0, 0);
		space.add("Lift", 1, 0);
		base.setBlendPosition(.25, 0);
		base.playBlendSpace(space, 0);
		SkinningTests.frame(.6);
		check(heard.join(",") == "Wave:start,Wave:a", 'in a blend space, the heaviest animation\'s events alone ($heard)');
		heard.resize(0);
		base.setBlendPosition(.75, 0);
		SkinningTests.frame(.95);
		check(heard.join(",") == "Lift:top,Lift:up", 'the heaviest changed, its events, the loop\'s end reported as it is passed ($heard)');
		heard.resize(0);
		var shifted = new BlendSpace();
		shifted.add("Lift", 0, 0, .4);
		base.playBlendSpace(shifted, 0);
		SkinningTests.frame(.2);
		check(heard.join(",") == "Lift:up", 'a phase moves the events: Lift from 0.4 to 0.6 passes up at 0.5 ($heard)');
		base.stop(0);
		base.onEvent = null;
		wave.removeEvents();
		lift.removeEvents();

		// An added animation, retargeted to the model's bones, shares its data's events.
		var moves:ResourceHandle<AnimationData> = app().resources.loadAnimationData("moves.gltf");
		SkinningTests.frame();
		var other = scene.world.root.add(new Model3d(SkinningTests.data("plain.gltf")));
		SkinningTests.frame();
		other.animations.addAnimations(moves);
		SkinningTests.frame();
		var added = moves.resource.animations;
		var turn = moves.resource.findAnimation("Wave");
		check(turn != null && turn.name == "Wave", "an animation data's animation found by its name");
		heard.resize(0);
		other.animator.base.onEvent = (event, animation) -> heard.push('$animation:$event');
		check(other.animator.base.play("Wave", 0), "the added animation plays");
		turn.addEvent(.2, "late");
		SkinningTests.frame(.3);
		check(heard.join(",") == "Wave:late", 'an event added to the data after the animation was added is reported ($heard)');
		turn.removeEvents();
	}

	static function app()
		return SkinningTests.app;

	static function shortNames():Void {
		var scene = SkinningTests.started();
		SkinningTests.files.files.set("named.gltf", Bytes.ofString(SkinnedFiles.model(false, false, true, true, "Armature|Wave", "Armature|Lift")));
		SkinningTests.files.files.set("twice.gltf", Bytes.ofString(SkinnedFiles.model(false, false, true, true, "A|Wave", "B|Wave")));
		var named = scene.world.root.add(new Model3d(SkinningTests.data("named.gltf")));
		var twice = scene.world.root.add(new Model3d(SkinningTests.data("twice.gltf")));
		for (_ in 0...4)
			SkinningTests.frame();
		check(named.animations.animationNames.join(",") == "Armature|Wave,Armature|Lift",
			'the names listed as the data has them (${named.animations.animationNames})');
		check(named.animator.base.play("Wave", 0)
			&& named.animator.base.animationName == "Wave", "an animation found by the part after its last |");
		check(named.animator.base.play("Armature|Lift", 0), "and by its whole name");
		check(!twice.animator.base.play("Wave", 0)
			&& twice.animator.base.play("A|Wave", 0), "a part two names end with doesn't locate either");
		var space = new BlendSpace();
		space.add("Wave", 0, 0);
		space.add("Lift", 1, 0);
		check(named.animator.base.playBlendSpace(space), "a blend space locates its animations by the part after the |");
		var namedClips:ResourceHandle<AnimationData> = app().resources.loadAnimationData("named.gltf"),
			twiceClips:ResourceHandle<AnimationData> = app().resources.loadAnimationData("twice.gltf");
		SkinningTests.frame();
		check(namedClips.resource.findAnimation("Wave").name == "Armature|Wave"
			&& namedClips.resource.findAnimation("Armature|Lift").name == "Armature|Lift",
			"an animation data's animation found by the part after its last | and by its whole name");
		check(twiceClips.resource.findAnimation("Wave") == null
			&& twiceClips.resource.findAnimation("B|Wave").name == "B|Wave"
			&& namedClips.resource.findAnimation("Dance") == null
			&& namedClips.resource.findAnimation("") == null,
			"an animation data's: a part two names end with, a name it doesn't have and an empty name don't locate any");
	}

	static function main():Void {
		weights();
		blending();
		events();
		shortNames();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
