import haxe.io.Bytes;
import helix.geometry.Aabb3d;
import helix.geometry.Frustum;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.gyre.DirectionalLight3d;
import helix.gyre.Model3d;
import helix.gyre.ModelSkeleton;
import helix.gyre.PointLight3d;
import helix.gyre.ResourceHandle;
import helix.gyre.renderer.BonePalette;
import helix.gyre.renderer.GpuMeshes.MeshCopy;
import helix.gyre.renderer.ModelPass;
import helix.math.Matrix4;
import helix.services.assets.FileSystemSource;
import helix.services.models.ModelData;

/** Checks how Gyre's renderer places a posed model's parts (`BonePalette`), over the platform's fakes and a stand-in GPU that records its
	draws, with the robot of Gyre's skinning example: its 19 parts read as 15 rigid (each following one joint) and 4 blended; the skin
	matrices composed as affine matrices; the rigid parts drawn as parts that aren't skinned and the blended ones through the bone
	palette, its range of joints alone, three texels a bone, uploaded once a frame and grown past its texture; each model posed
	once for each pass that draws it, its skins computed once a frame; the positions and normals the vertex stages produce, computed here
	from the draws' buffers, records and palette as the shaders compute them, matching the model's pose skinned on the CPU, for a model
	placed plainly, mirrored, scaled unevenly and both; and a sweep of the camera and of the robots across the frustum's planes, the
	parts drawn compared with those each part's box as skinned would have drawn: each part drawn is one the skinned boxes draw, and each
	one the skinned boxes draw is drawn unless every vertex is outside the frustum; a model out of view left unposed, its bones the same once read; a part's own box read by the lights only while one has a place; and a box placed by a matrix the same as its eight
	corners placed, to the bit. The stand-in GPU doesn't rasterize triangles, so the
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
		model.animator.base.play(model.animations.animationNames[0], 0);
		model.animator.base.time = time;
		model.tint = tint;
		return model;
	}

	static function pass():ModelPass
		return app.renderer.installedModelPass;

	static function copyOf(model:Model3d, index:Int):MeshCopy
		return app.renderer.useMeshes().copyOf(model.meshes[index].meshHandle);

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
		for (index in 0...model.meshes.length) {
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
		check(model.meshes.length == 19 && rigid == 15 && blended == 4, 'the robot has 15 rigid parts of 19 ($read)');
		check(read == "UpperArm.L, UpperArm.R, Foot.L, Foot.R, blended 10 to 21, blended 10 to 21, blended 24 to 34, blended 24 to 35, Head, Head, Head, "
			+ "UpperLeg.L, UpperLeg.R, LowerLeg.L, LowerLeg.R, Shoulder.L, Shoulder.R, Hips, Hips",
			'each rigid part\'s joint, and the blended parts\' joints ($read)');
		check(skeleton.paletteLeast[0] == 10 && skeleton.paletteMost[0] == 35, "the palette is written from joint 10 to 35, 26 of the skin's 43 bones");
		// The skin matrices, composed as affine matrices, are Matrix4.compose's to the bit: the robot's inverse binds and bones' places
		// have a last row of 0, 0, 0, 1.
		for (j in 0...skin.boneIndices.length) {
			var composed = Matrix4.compose(skin.inverseBinds[j], skeleton.boneWorld(skin.boneIndices[j])).toArray();
			var computed = skeleton.skinnings[0][j].toArray();
			for (e in 0...16)
				check(computed[e] == composed[e], 'joint $j\'s skin matrix number $e is compose\'s (${computed[e]}, ${composed[e]})');
		}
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
		var mesh = new helix.geometry.MeshData();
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
			var paletteWidth = 0, paletteHeight = 0;
			if (skinned) {
				var program = pass().skinnedPrograms[lit ? 0 : 1];
				var texture = d.textures[program.paletteSlot];
				palette = graphics.textureData.get(texture);
				paletteWidth = graphics.textures.get(texture).width;
				paletteHeight = graphics.textures.get(texture).height;
				check(paletteWidth == 64 * 3, 'the palette is 64 bones of three texels a row ($paletteWidth)');
				check(palette.length == paletteWidth * paletteHeight * 16, 'the palette is uploaded whole (${palette.length} bytes)');
			}
			var records:Bytes = d.instances;
			for (i in 0...d.instanceCount) {
				var at = d.bufferOffsets[1] + (d.firstInstance + i) * 72;
				var rows = [for (k in 0...12) records.getFloat(at + k * 4)];
				var tint = records.getInt32(at + 48);
				var bone = Std.int(records.getFloat(at + 52) + .5);
				var places = [], normals = [];
				for (v in 0...count) {
					var p = [for (k in 0...3) vertices.getFloat(v * 36 + k * 4) * 1.],
						n = [for (k in 0...3) vertices.getFloat(v * 36 + 12 + k * 4) * 1.];
					if (skinned) {
						// The skin matrix's three rows added by the weights, each row a texel at the shader's address, then the matrix
						// rebuilt by its columns with a last row of 0, 0, 0, 1.
						var m = [for (_ in 0...16) 0.];
						for (k in 0...4) {
							var joint = skin.getUInt16(v * 16 + k * 2),
								weight = skin.getUInt16(v * 16 + 8 + k * 2) / 65535;
							var read = bone + joint;
							var x = read % 64 * 3, y = Std.int(read / 64);
							check(y < paletteHeight, 'bone $read is inside the palette\'s $paletteHeight rows');
							if (read > highestBoneRead)
								highestBoneRead = read;
							for (r in 0...3) {
								var o = (y * paletteWidth + x + r) * 16;
								for (c in 0...4)
									m[c * 4 + r] += palette.getFloat(o + c * 4) * weight;
							}
						}
						m[15] = 1;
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
		var rigidDraws = compareStages([plain, mirrored, uneven, both], [false, true, false, true]);
		check(rigidDraws == 60, 'the four robots\' 15 rigid parts each are drawn without the skin ($rigidDraws)');
		checkUpload();
	}

	// The highest palette bone a frame's skinned draws read (vertexStages).
	static var highestBoneRead = -1;

	// Each model's parts' vertex stages compared with the pose skinned on the CPU: drawn, through the palette or not as the part is
	// rigid, wound as its model (mirroring, by model), each vertex's place and normal within 1e-4. Returns the parts drawn without the
	// skin.
	static function compareStages(models:Array<Model3d>, mirroring:Array<Bool>):Int {
		highestBoneRead = -1;
		var stages = vertexStages();
		var worst = 0., worstNormal = 0.;
		var rigidDraws = 0;
		for (m in 0...models.length) {
			var model = models[m];
			for (index in 0...model.meshes.length) {
				var copy = copyOf(model, index);
				var tint = model.tint;
				var recorded = (tint >>> 24) << 24 | (tint & 0xff) << 16 | (tint & 0xff00) | ((tint >> 16) & 0xff);
				var drawn = stages.get(recorded + ":" + copy.vertexBuffer);
				check(drawn != null, 'model $m\'s part $index is drawn');
				check(drawn.skinned == (copy.rigidJoint < 0),
					'model $m\'s part $index is drawn ${copy.rigidJoint < 0 ? "through the palette" : "as a part that isn\'t skinned"}');
				if (!drawn.skinned)
					rigidDraws++;
				check(drawn.clockwise == mirroring[m], 'model $m\'s part $index is wound as its model is (${drawn.clockwise})');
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
		check(worst < 1e-4, 'each vertex is placed as the skinned path places it, within a float\'s rounding ($worst)');
		check(worstNormal < 1e-4, 'each normal is turned as the skinned path turns it ($worstNormal)');
		return rigidDraws;
	}

	// The palette's uploads in the frame since graphics.forget: one, of the whole texture (the platform rewrites a data texture whole),
	// at 48 bytes a bone (three texels), whose rows contain every bone the frame's draws read (compareStages) and every bone written,
	// and the fewest rows a doubling from one reaches past the bones written.
	static function checkUpload():Void {
		var palette:BonePalette = cast pass().bones;
		var texture = pass().paletteTexture;
		var uploads = 0, bytes = 0;
		for (line in graphics.log) {
			var words = line.split(" ");
			if (words[0] == "update" && Std.parseInt(words[1]) == texture) {
				uploads++;
				bytes += Std.parseInt(words[4]) * Std.parseInt(words[5]) * 16;
				check(words[2] == "0" && words[3] == "0", 'the palette is uploaded from its first texel ($line)');
			}
		}
		var size = graphics.textures.get(texture);
		var rows = 1;
		while (rows * 64 < palette.used)
			rows *= 2;
		check(uploads == 1, 'the palette is uploaded once a frame ($uploads)');
		check(size.width == 192 && size.height == rows, 'the palette is ${rows} rows of 64 bones of three texels (${size.width} by ${size.height})');
		check(bytes == rows * 64 * 48, 'the frame uploads ${rows * 64 * 48} bytes, 48 a bone ($bytes)');
		check(highestBoneRead >= 0 && highestBoneRead < palette.used, 'each bone read ($highestBoneRead) is one written (${palette.used})');
	}

	// The palette grown past its texture: one robot's bones in one row, then 24 robots' in 16 rows, then 9 robots' in the 16 rows of the
	// texture created at the growth. Every robot's vertex stages match its pose skinned on the CPU at each step.
	static function growing():Void {
		var scene = started();
		var models = [dancer(scene, 0, -1, -14, 0, 0xff000100)];
		frame();
		graphics.forget();
		frame();
		compareStages(models, [false]);
		checkUpload();
		var first = pass().paletteTexture;
		for (i in 1...24) {
			var model = dancer(scene, (i % 6) * 2.4 - 6, -1, -14 - Std.int(i / 6) * 4, i * .23, 0xff000100 + i);
			if (i % 5 == 0)
				model.transform.scale.set(-1.2, .8, 1);
			models.push(model);
		}
		graphics.forget();
		frame();
		var grown = pass().paletteTexture;
		check(grown != first, "the palette's texture is created again as the palette grows");
		check((cast pass().bones : BonePalette).used == 10 + 24 * 26, 'the frame\'s palette contains 24 robots\' bones');
		compareStages(models, [for (i in 0...24) i % 5 == 0 && i > 0]);
		checkUpload();
		for (model in models.splice(9, 15))
			model.dispose();
		graphics.forget();
		frame();
		check(pass().paletteTexture == grown, "the grown texture is retained when fewer bones are written");
		compareStages(models, [for (i in 0...9) i % 5 == 0 && i > 0]);
		var size = graphics.textures.get(grown);
		check(size.height == 16, 'the grown texture retains its 16 rows (${size.height})');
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
				for (index in 0...model.meshes.length) {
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

	// A model out of view isn't posed until its bones are read, which are then those of one in view that plays the same, whatever is played,
	// weighed or moved in time between; and the box it is known to be outside by (ModelSkeleton.reachBox) contains its pose at every
	// time, also as it blends from one animation to another, or to the rest pose.
	static function unseen():Void {
		var scene = started();
		scene.world.root.add(new DirectionalLight3d()).castsShadows = true;
		var shown = dancer(scene, 0, -1, -12, .3, 0xffffffff),
			hidden = dancer(scene, 0, -1, 200, .3, 0xffffffff);
		var a = skeletonOf(shown), b = skeletonOf(hidden);
		var names = shown.animations.animationNames;
		var random = new helix.math.Random(5);
		var whole = 0, blended = 0, unposed = 0, reads = 0;
		var known = new Aabb3d();
		function same(step:Int):Void
			for (bone in 0...a.boneCount()) {
				var m = a.boneWorld(bone), n = b.boneWorld(bone);
				if (m.m0 != n.m0 || m.m1 != n.m1 || m.m2 != n.m2 || m.m4 != n.m4 || m.m5 != n.m5 || m.m6 != n.m6 || m.m8 != n.m8 || m.m9 != n.m9
					|| m.m10 != n.m10 || m.m12 != n.m12 || m.m13 != n.m13 || m.m14 != n.m14)
					throw 'step $step: bone $bone of a model out of view is where one in view has it';
			}
		for (step in 0...1200) {
			if (random.nextInt(12) == 0) {
				var name = names[random.nextInt(names.length)],
					blend = random.nextBool() ? 0 : random.nextFloat() * .6,
					loops = random.nextBool();
				var change = random.nextInt(8), at = random.nextFloat();
				for (model in [shown, hidden]) {
					var base = model.animator.base;
					switch change {
						case 0:
							base.time = at;
						case 1:
							base.weight = .5 + at / 2;
						case 2:
							base.stop(blend);
						default:
							base.weight = 1;
							base.play(name, blend, loops);
					}
				}
				// Before the next frame, the bones are where the last one left them.
				same(step);
			}
			frame(1 / 40);
			check(!a.stale, "a model in view is posed");
			if (b.stale)
				unposed++;
			// Half the time it is left as it is, unread.
			var box = random.nextBool() ? b.reachBox() : null;
			if (box != null) {
				known.copyFrom(box);
				if (b.soleLayer().replacesPose())
					whole++;
				else
					blended++;
				b.poseSkins(-2 - step);
				var pose = BonePalette.coarseOf(b, -2 - step);
				check(known.minX <= pose.minX && known.minY <= pose.minY && known.minZ <= pose.minZ && known.maxX >= pose.maxX && known.maxY >= pose.maxY
					&& known.maxZ >= pose.maxZ,
					'step $step: the box contains the pose');
			}
			if (box != null || random.nextInt(9) == 0) {
				reads++;
				same(step);
			}
		}
		check(whole > 200 && blended > 100 && unposed > 500 && reads > 300,
			'the model out of view played whole, blended, was left unposed and was read ($whole, $blended, $unposed, $reads)');
	}

	// The box the lights are chosen by: a drawn part's own box while the scene has a light with a place, and the model's box, which
	// contains it, with a directional light alone.
	static function lit():Void {
		var scene = started();
		scene.world.root.add(new DirectionalLight3d());
		var model = dancer(scene, 0, -1, -20, .4, 0xffffffff);
		// Each drawn part's box, by whether it is the part's own; a part's box is contained in every box it is drawn with.
		function own():Int {
			frame();
			var pass = pass(), world = model.computeWorld(), count = 0, drawn = 0;
			for (k in 0...pass.partCount)
				for (index in 0...model.meshes.length)
					if (copyOf(model, index) == pass.copies[k] && BonePalette.BLENDED == skeletonOf(model).fittedJoints[index]) {
						var box = skinnedBox(model, index, world), b = pass.partBoxes, o = k * 6;
						drawn++;
						check(b[o] <= box.minX + 1e-9 && b[o + 1] <= box.minY + 1e-9 && b[o + 2] <= box.minZ + 1e-9 && b[o + 3] >= box.maxX - 1e-9
							&& b[o + 4] >= box.maxY - 1e-9 && b[o + 5] >= box.maxZ - 1e-9,
							"a drawn part's box contains its own");
						if (b[o] == box.minX && b[o + 1] == box.minY && b[o + 2] == box.minZ && b[o + 3] == box.maxX && b[o + 4] == box.maxY
							&& b[o + 5] == box.maxZ)
							count++;
					}
			check(drawn == 4, 'the 4 blended parts are drawn ($drawn)');
			return count;
		}
		var first = own();
		check(pass().coarse == ModelPass.COARSE_INSIDE, "the model is inside the view");
		check(first == 0, 'the parts are lit by the model\'s box with a directional light alone ($first)');
		var lamp = scene.world.root.add(new PointLight3d());
		check(own() == 4, "the parts are lit by their own boxes with a point light");
		lamp.visible = false;
		check(own() == 0, "and by the model's again once it is hidden");
	}

	// A box placed by a matrix (Model3d.addBox) is the box around its eight corners placed one at a time, to the bit, for turned,
	// mirrored, flattened and uneven matrices, and a box added to grows it alone.
	static function corners():Void {
		var random = new helix.math.Random(11);
		function pick(scale:Float):Float
			return (random.nextFloat() - .5) * scale;
		for (i in 0...2000) {
			var local = new Aabb3d().makeEmpty();
			local.expand(pick(4), pick(4), pick(4)).expand(pick(4), pick(4), pick(4));
			var m = new Matrix4();
			m.m0 = pick(3);
			m.m1 = pick(3);
			m.m2 = pick(3);
			m.m4 = pick(3);
			m.m5 = pick(3);
			m.m6 = pick(3);
			m.m8 = i % 7 == 0 ? 0 : pick(3);
			m.m9 = i % 7 == 0 ? 0 : pick(3);
			m.m10 = i % 7 == 0 ? 0 : pick(3);
			m.m12 = pick(200);
			m.m13 = pick(200);
			m.m14 = pick(200);
			var expected = new Aabb3d().makeEmpty();
			if (i % 3 == 0)
				expected.expand(pick(200), pick(200), pick(200));
			var placed = new Aabb3d().copyFrom(expected);
			for (corner in 0...8) {
				var x = corner & 1 == 0 ? local.minX : local.maxX,
					y = corner & 2 == 0 ? local.minY : local.maxY,
					z = corner & 4 == 0 ? local.minZ : local.maxZ;
				expected.expand(m.m0 * x + m.m4 * y + m.m8 * z + m.m12, m.m1 * x + m.m5 * y + m.m9 * z + m.m13, m.m2 * x + m.m6 * y + m.m10 * z + m.m14);
			}
			Model3d.addBox(local, m, placed);
			if (placed.minX != expected.minX || placed.minY != expected.minY || placed.minZ != expected.minZ || placed.maxX != expected.maxX
				|| placed.maxY != expected.maxY || placed.maxZ != expected.maxZ)
				throw 'box $i is placed as its eight corners';
		}
		check(true, "boxes are placed as their eight corners");
		var empty = new Aabb3d().makeEmpty();
		Model3d.addBox(empty, new Matrix4(), empty);
		check(empty.isEmpty, "an empty box placed is empty");
	}

	static function main():Void {
		corners();
		classification();
		posedOnce();
		drawing();
		growing();
		culling();
		lit();
		unseen();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
