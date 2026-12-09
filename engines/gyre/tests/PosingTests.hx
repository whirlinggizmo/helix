import haxe.io.Bytes;
import helix.geometry.Aabb3d;
import helix.geometry.Frustum;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.DirectionalLight3d;
import helix.gyre.Model3d;
import helix.gyre.ModelSkeleton;
import helix.gyre.ResourceHandle;
import helix.gyre.renderer.BonePalette;
import helix.gyre.renderer.GpuMeshes.MeshCopy;
import helix.gyre.renderer.ModelPass;
import helix.math.Matrix4;
import helix.services.assets.FileSystemSource;
import helix.services.models.ModelData;

/** Checks how Gyre's renderer places a posed model's parts (`BonePalette`), over the platform's fakes and a stand-in GPU that records its
	draws, with the robot of Gyre's skinning example: its 19 parts read as 15 rigid (each following one joint) and 4 blended; the rigid
	parts drawn as parts that aren't skinned and the blended ones through the bone palette, its range of joints alone; each model posed
	once for each pass that draws it, its skins computed once a frame; the positions and normals the vertex stages produce, computed here
	from the draws' buffers, records and palette as the shaders compute them, matching the model's pose skinned on the CPU, for a model
	placed plainly, mirrored, scaled unevenly and both; and a sweep of the camera and of the robots across the frustum's planes, the
	parts drawn compared with those each part's box as skinned would have drawn: each part drawn is one the skinned boxes draw, and each
	one the skinned boxes draw is drawn unless every vertex is outside the frustum. The stand-in GPU doesn't rasterize triangles, so the
	vertex stages are compared, which decide each pixel. */
@:access(helix.gyre)
@:access(helix.gyre.renderer)
@:access(SamplingTests)
class PosingTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static var system:FakeSystem;
	static var graphics:RecordingGraphics;
	static var app:Application;

	static function fakes(?options:helix.gyre.ApplicationOptions):ApplicationPlatform {
		system = new FakeSystem();
		graphics = new RecordingGraphics();
		var files = new FakeFileSystem();
		files.files.set("robot.glb", SamplingTests.robotFile());
		var window = new FakeWindow();
		window.logicalWidth = 160;
		window.logicalHeight = 90;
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

	static function frame(seconds = 1 / 60):Void {
		system.now += seconds;
		app.frame();
	}

	// An application with the robot's data loaded, its camera at the origin facing -z.
	static function started():LayeredScene {
		var scene = new LayeredScene();
		Application.createPlatform = fakes;
		app = new Application({title: "Posing", designWidth: 160, designHeight: 90});
		app.start(scene);
		robot = app.resources.loadModelData("robot.glb");
		for (_ in 0...6)
			frame();
		check(robot.ready, "the robot is loaded");
		scene.world.camera.transform.position.set(0, 0, 0);
		return scene;
	}

	static var robot:ResourceHandle<ModelData> = ResourceHandle.none;

	// A robot dancing from a time, at a place, its tint marking it in the draws' records.
	static function dancer(scene:LayeredScene, x:Float, y:Float, z:Float, time:Float, tint:Int):Model3d {
		var model = scene.world.root.add(new Model3d(robot));
		model.transform.position.set(x, y, z);
		model.base.play(model.animationNames[0], 0);
		model.base.time = time;
		model.tint = tint;
		return model;
	}

	static function pass():ModelPass
		return app.renderer.installedModelPass;

	static function copyOf(model:Model3d, index:Int):MeshCopy
		return app.renderer.useMeshes().copyOf(model.parts[index].meshHandle);

	static function skeletonOf(model:Model3d):ModelSkeleton
		return cast model.posing;

	// The robot's parts read: 15 rigid, each its joint, and 4 blended, the palette written from the least to the most joint they use.
	static function classification():Void {
		var scene = started();
		var model = dancer(scene, 0, -1, -6, 0, 0xffffffff);
		frame();
		var skeleton = skeletonOf(model);
		var skin = skeleton.data.skins[0];
		var names = [];
		var rigid = 0, blended = 0;
		for (index in 0...model.parts.length) {
			var copy = copyOf(model, index);
			check(copy.classified, 'part $index is read');
			if (copy.rigidJoint >= 0) {
				rigid++;
				names.push(skeleton.skeleton.bones[skin.boneIndices[copy.rigidJoint]].name);
				check(skeleton.fittedJoints[index] == copy.rigidJoint, 'rigid part $index is drawn by its joint');
			} else {
				blended++;
				names.push('blended ${copy.leastJoint} to ${copy.mostJoint}');
				check(skeleton.fittedJoints[index] == BonePalette.BLENDED, 'blended part $index is drawn through the palette');
			}
		}
		var read = names.join(", ");
		check(model.parts.length == 19 && rigid == 15 && blended == 4, 'the robot has 15 rigid parts of 19 ($read)');
		check(read == "UpperArm.L, UpperArm.R, Foot.L, Foot.R, blended 10 to 21, blended 10 to 21, blended 24 to 34, blended 24 to 35, Head, Head, Head, "
			+ "UpperLeg.L, UpperLeg.R, LowerLeg.L, LowerLeg.R, Shoulder.L, Shoulder.R, Hips, Hips",
			'each rigid part\'s joint, and the blended parts\' joints ($read)');
		check(skeleton.paletteLeast[0] == 10 && skeleton.paletteMost[0] == 35, "the palette is written from joint 10 to 35, 26 of the skin's 43 bones");
		var palette:BonePalette = cast pass().bones;
		check(palette.used == 10 + 26, 'the frame\'s palette contains one robot\'s 26 bones, after the 10 below its least (${palette.used})');
		// The classification's tolerance: a weight within half a step of an 8-bit weight of 1 follows its joint, one past it blends.
		check(classifiedRigid([1, 0, 0, 0]) == 2
			&& classifiedRigid([1 - .4 / 255, .4 / 255, 0, 0]) == 2
			&& classifiedRigid([1 - .6 / 255, .6 / 255, 0, 0]) == -1,
			"a vertex follows a joint within half a step of an 8-bit weight of 1");
		check(classifiedRigid([.5, .5, 0, 0], [2, 2, 3, 4]) == 2, "a joint's weights in two of a vertex's places are added");
		check(classifiedRigid([0, 0, 0, 0]) == -1, "a vertex without a weight isn't rigid");
	}

	// A one-vertex mesh's rigid joint, its weights and joints (2, 3, 4 and 5 unless provided) read; -1 for one that blends.
	static function classifiedRigid(weights:Array<Float>, ?joints:Array<Int>):Int {
		var mesh = new helix.geometry.Mesh3d();
		mesh.positions = [0, 0, 0];
		mesh.weights = weights;
		mesh.jointIndices = joints != null ? joints : [2, 3, 4, 5];
		var copy = new MeshCopy(mesh, new Aabb3d());
		BonePalette.classify(copy);
		return copy.rigidJoint;
	}

	// Each model posed once for each pass that draws it, through one call of the hook, its skins computed once a frame.
	static function posedOnce():Void {
		var scene = started();
		var models = [for (i in 0...5) dancer(scene, i * 3 - 6, -1, -10, i * .1, 0xffffffff)];
		frame();
		var hook = ModelPass.poseModel;
		var calls = 0;
		ModelPass.poseModel = (pass, model, world, frustum) -> {
			calls++;
			hook(pass, model, world, frustum);
		};
		frame();
		check(calls == 5, 'five models are posed once each in a frame ($calls)');
		var sun = scene.world.root.add(new DirectionalLight3d());
		sun.castsShadows = true;
		frame();
		calls = 0;
		frame();
		check(calls == 10, 'with shadows, once in the shadows\' pass and once in the screen\'s ($calls)');
		// A second pose in the same frame reads the skins computed in the first.
		var skeleton = skeletonOf(models[0]);
		var first = skeleton.skinnings[0][0];
		var m0 = first.m0;
		first.m0 = 1234;
		hook(pass(), models[0], models[0].computeWorld(), null);
		check(first.m0 == 1234, "the skins are computed once a frame");
		first.m0 = m0;
		ModelPass.poseModel = hook;
		frame();
		check(skeleton.skinnings[0][0].m0 != 1234, "and again in the next");
	}

	// The vertex stages' results for a frame's draws through the models' screen pipelines, computed from the draws' buffers, records
	// and palette as lit.vert, unlit.vert and their skinned twins compute them: by each instance's tint and its mesh's vertex buffer,
	// each vertex's place and normal (normalized) in the world, whether the draw was skinned, and its winding.
	static function vertexStages():Map<String, {
		places:Array<Float>,
		normals:Array<Float>,
		skinned:Bool,
		clockwise:Bool
	}> {
		var out = new Map();
		for (d in graphics.draws) {
			if (d.pipeline.depthTest != LessEqual || d.pipeline.depthOnly)
				continue;
			var vertices = graphics.buffers.get(d.buffers[0]);
			var count = Std.int(vertices.length / 36);
			var skinned = d.buffers.length == 3;
			var skin = skinned ? graphics.buffers.get(d.buffers[2]) : null;
			var lit = d.pipeline.buffers[0].attributes.length == 4;
			var palette:Null<Bytes> = null;
			if (skinned) {
				var program = pass().skinnedPrograms[lit ? 0 : 1];
				palette = graphics.textureData.get(d.textures[program.paletteSlot]);
			}
			var records:Bytes = d.instances;
			for (i in 0...d.instanceCount) {
				var at = d.bufferOffsets[1] + (d.firstInstance + i) * 56;
				var rows = [for (k in 0...12) records.getFloat(at + k * 4)];
				var tint = records.getInt32(at + 48);
				var bone = Std.int(records.getFloat(at + 52) + .5);
				var places = [], normals = [];
				for (v in 0...count) {
					var p = [for (k in 0...3) vertices.getFloat(v * 36 + k * 4) * 1.],
						n = [for (k in 0...3) vertices.getFloat(v * 36 + 12 + k * 4) * 1.];
					if (skinned) {
						var m = [for (_ in 0...16) 0.];
						for (k in 0...4) {
							var joint = skin.getUInt16(v * 16 + k * 2),
								weight = skin.getUInt16(v * 16 + 8 + k * 2) / 65535;
							var o = (bone + joint) * 64;
							for (e in 0...16)
								m[e] += palette.getFloat(o + e * 4) * weight;
						}
						p = [for (r in 0...3) m[r] * p[0] + m[4 + r] * p[1] + m[8 + r] * p[2] + m[12 + r]];
						n = cofactorNormal([m[0], m[1], m[2]], [m[4], m[5], m[6]], [m[8], m[9], m[10]], n);
					}
					for (r in 0...3)
						places.push(rows[r * 4] * p[0] + rows[r * 4 + 1] * p[1] + rows[r * 4 + 2] * p[2] + rows[r * 4 + 3]);
					var placed = cofactorNormal([rows[0], rows[4], rows[8]], [rows[1], rows[5], rows[9]], [rows[2], rows[6], rows[10]], n);
					for (value in normalized(placed))
						normals.push(value);
				}
				var key = tint + ":" + d.buffers[0];
				check(!out.exists(key), 'one instance of each mesh of each model ($key)');
				out.set(key, {
					places: places,
					normals: normals,
					skinned: skinned,
					clockwise: d.pipeline.clockwise
				});
			}
		}
		return out;
	}

	// A normal turned by a matrix's columns through their cofactors, negated for a mirroring matrix, as the shaders turn it.
	static function cofactorNormal(c0:Array<Float>, c1:Array<Float>, c2:Array<Float>, n:Array<Float>):Array<Float> {
		var x12 = cross(c1, c2), x20 = cross(c2, c0), x01 = cross(c0, c1);
		var turned = [for (r in 0...3) x12[r] * n[0] + x20[r] * n[1] + x01[r] * n[2]];
		var determinant = c0[0] * x12[0] + c0[1] * x12[1] + c0[2] * x12[2];
		return determinant < 0 ? [for (v in turned) -v] : turned;
	}

	static function cross(a:Array<Float>, b:Array<Float>):Array<Float>
		return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];

	static function normalized(v:Array<Float>):Array<Float> {
		var length = Math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
		return length > 0 ? [for (x in v) x / length] : v;
	}

	// A model's part skinned on the CPU, as the skinned path draws it: each vertex moved by its joints' skin matrices (each joint's
	// inverse bind then its bone's posed place) by its weights over their sum, rounded to 16 bits as the skin buffer contains them, then
	// placed by the model's world matrix; its places and its normals (normalized) in the world.
	static function skinnedOnCpu(model:Model3d, index:Int):{places:Array<Float>, normals:Array<Float>} {
		var skeleton = skeletonOf(model);
		var skin = skeleton.data.skins[skeleton.skinOf(index)];
		var matrices = [
			for (j in 0...skin.boneIndices.length)
				Matrix4.compose(skin.inverseBinds[j], skeleton.boneWorld(skin.boneIndices[j]))
		];
		var world = model.computeWorld();
		var mesh = copyOf(model, index).mesh;
		var places = [], normals = [];
		for (v in 0...mesh.vertexCount) {
			var sum = 0.;
			for (k in 0...4)
				sum += mesh.weights[v * 4 + k];
			var m = [for (_ in 0...16) 0.];
			for (k in 0...4) {
				var weight = Math.round(mesh.weights[v * 4 + k] / sum * 65535) / 65535;
				var s = matrices[mesh.jointIndices[v * 4 + k]].toArray();
				for (e in 0...16)
					m[e] += s[e] * weight;
			}
			var p = [mesh.positions[v * 3], mesh.positions[v * 3 + 1], mesh.positions[v * 3 + 2]];
			var n = [mesh.normals[v * 3], mesh.normals[v * 3 + 1], mesh.normals[v * 3 + 2]];
			var skinnedPlace = [for (r in 0...3) m[r] * p[0] + m[4 + r] * p[1] + m[8 + r] * p[2] + m[12 + r]];
			var skinnedNormal = cofactorNormal([m[0], m[1], m[2]], [m[4], m[5], m[6]], [m[8], m[9], m[10]], n);
			var w = world.toArray();
			for (r in 0...3)
				places.push(w[r] * skinnedPlace[0] + w[4 + r] * skinnedPlace[1] + w[8 + r] * skinnedPlace[2] + w[12 + r]);
			for (value in normalized(cofactorNormal([w[0], w[1], w[2]], [w[4], w[5], w[6]], [w[8], w[9], w[10]], skinnedNormal)))
				normals.push(value);
		}
		return {places: places, normals: normals};
	}

	// The robots drawn in four placings: plain, mirrored, scaled unevenly and turned, and mirrored and scaled unevenly. Each part's vertex
	// stages match the pose skinned on the CPU within a float's rounding, its winding the model's, a rigid part drawn without the skin.
	static function drawing():Void {
		var scene = started();
		var plain = dancer(scene, -4.5, -1, -9, .3, 0xff0000ff),
			mirrored = dancer(scene, -1.5, -1, -9, .7, 0xff0001ff),
			uneven = dancer(scene, 1.5, -1, -9, 1.1, 0xff0002ff),
			both = dancer(scene, 4.5, -1, -9, 1.9, 0xff0003ff);
		mirrored.transform.scale.set(-1, 1, 1);
		uneven.transform.scale.set(1.5, .6, 1);
		helix.math.Quaternion.fromAxisAngle(0, 1, 0, .7, uneven.transform.rotation);
		both.transform.scale.set(.8, 1.3, -1);
		frame();
		graphics.forget();
		frame();
		var stages = vertexStages();
		var models = [plain, mirrored, uneven, both];
		var worst = 0., worstNormal = 0.;
		var rigidDraws = 0;
		for (m in 0...models.length) {
			var model = models[m];
			var mirroring = m == 1 || m == 3;
			for (index in 0...model.parts.length) {
				var copy = copyOf(model, index);
				var tint = model.tint;
				var recorded = (tint >>> 24) << 24 | (tint & 0xff) << 16 | (tint & 0xff00) | ((tint >> 16) & 0xff);
				var drawn = stages.get(recorded + ":" + copy.vertexBuffer);
				check(drawn != null, 'model $m\'s part $index is drawn');
				check(drawn.skinned == (copy.rigidJoint < 0),
					'model $m\'s part $index is drawn ${copy.rigidJoint < 0 ? "through the palette" : "as a part that isn\'t skinned"}');
				if (!drawn.skinned)
					rigidDraws++;
				check(drawn.clockwise == mirroring, 'model $m\'s part $index is wound as its model is (${drawn.clockwise})');
				var expected = skinnedOnCpu(model, index);
				check(expected.places.length == drawn.places.length, 'model $m\'s part $index: every vertex');
				for (i in 0...expected.places.length) {
					var off = Math.abs(expected.places[i] - drawn.places[i]);
					if (off > worst)
						worst = off;
					var turned = Math.abs(expected.normals[i] - drawn.normals[i]);
					if (turned > worstNormal)
						worstNormal = turned;
				}
			}
		}
		check(rigidDraws == 60, 'the four robots\' 15 rigid parts each are drawn without the skin ($rigidDraws)');
		check(worst < 1e-4, 'each vertex is placed as the skinned path places it, within a float\'s rounding ($worst)');
		check(worstNormal < 1e-4, 'each normal is turned as the skinned path turns it ($worstNormal)');
	}

	// A part's box in the world as the skinned path culled it: its bones' boxes moved by their skin matrices, then placed by the world
	// matrix.
	static function skinnedBox(model:Model3d, index:Int, world:Matrix4):Aabb3d {
		var skeleton = skeletonOf(model);
		var copy = copyOf(model, index);
		var local = new Aabb3d().makeEmpty();
		if (!ModelSkeleton.addSkinnedBox(ModelSkeleton.computeJointBoxes(copy.mesh), skeleton.skinnings[skeleton.skinOf(index)], local))
			local.copyFrom(copy.bounds);
		return pass().placeBox(local, world, new Aabb3d());
	}

	// A sweep of the camera and of the robots across the frustum's planes, a frame at each step: the parts the pass draws are those the
	// skinned boxes draw, but for a part whose every vertex is outside the frustum (a rigid part's box is its mesh's, placed by one
	// matrix, tighter than its bone's box placed twice). The model's box is found inside, outside and partly inside.
	static function culling():Void {
		var scene = started();
		var camera = scene.world.camera;
		camera.far = 40;
		var models = [];
		for (i in 0...6)
			models.push(dancer(scene, i * 2.5 - 6, -1, -8 - i, i * .37, 0xff000000 + i));
		models[1].transform.scale.set(-1, 1, 1);
		models[2].transform.scale.set(1.4, .7, 1);
		models[4].transform.scale.set(1, 1, -1.2);
		var hook = ModelPass.poseModel;
		var seen = [0, 0, 0];
		ModelPass.poseModel = (pass, model, world, frustum) -> {
			hook(pass, model, world, frustum);
			if (frustum != null)
				seen[pass.coarse]++;
		};
		frame();
		var drawnParts = 0;
		for (step in 0...160) {
			// The camera turned and moved across the row, the robots moved toward it and away, through the near and the far planes.
			helix.math.Quaternion.fromAxisAngle(0, 1, 0, Math.sin(step * .13) * .9, camera.transform.rotation);
			camera.transform.position.set(Math.sin(step * .07) * 8, Math.cos(step * .11) * 2, Math.sin(step * .05) * 6);
			for (i in 0...models.length)
				models[i].transform.position.z = -8 - i + Math.sin(step * .09 + i) * 24;
			frame(1 / 30);
			var pass = pass();
			var frustum = camera.drawnFrustum;
			var drawn = new Map<String, Bool>();
			for (k in 0...pass.partCount) {
				var model = pass.partModels[k];
				drawn.set(models.indexOf(cast model) + ":" + pass.copies[k].vertexBuffer, true);
			}
			for (m in 0...models.length) {
				var model = models[m];
				var world = model.computeWorld();
				for (index in 0...model.parts.length) {
					var copy = copyOf(model, index);
					var key = m + ":" + copy.vertexBuffer;
					var before = frustum.intersectsBounds(skinnedBox(model, index, world));
					var now = drawn.exists(key);
					if (now)
						drawnParts++;
					check(!now || before, 'step $step: model $m\'s part $index is drawn only where the skinned boxes draw it');
					if (before && !now) {
						var places = skinnedOnCpu(model, index).places;
						var box = new Aabb3d().makeEmpty();
						for (v in 0...Std.int(places.length / 3))
							box.expand(places[v * 3], places[v * 3 + 1], places[v * 3 + 2]);
						check(!frustum.intersectsBounds(box), 'step $step: model $m\'s part $index, culled, has every vertex outside the frustum');
					}
				}
			}
		}
		ModelPass.poseModel = hook;
		check(seen[ModelPass.COARSE_INSIDE] > 50 && seen[ModelPass.COARSE_OUTSIDE] > 50 && seen[ModelPass.COARSE_PARTS] > 50,
			'the models\' boxes are found across the planes, inside and outside (${seen})');
		check(drawnParts > 1000, 'parts are drawn across the sweep ($drawnParts)');
	}

	static function main():Void {
		classification();
		posedOnce();
		drawing();
		culling();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
