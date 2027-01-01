package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.geometry.Aabb3d;
import helix.geometry.Frustum;
import helix.gyre.renderer.GpuMeshes.MeshCopy;
import helix.math.Matrix4;
import helix.services.shaders.Shader;

/** The skinning's part of the models' pass: each posed model's parts placed once for each pass that draws it, the frame's bone palette,
	and the model's box around its skinned parts.

	A skinned mesh is read once, at its first pose: it is rigid when every vertex follows one joint at a weight of 1 (within half a step
	of an 8-bit weight, its other weights within half a step of 0), and blended otherwise. A rigid part is drawn as a part that isn't
	skinned, its world matrix its joint's skin matrix then its model's, through the plain programs, culled by its mesh's box placed by
	that matrix. A blended part is drawn through the bone palette, a data texture of three texels a bone (the three rows of each bone's
	affine skin matrix, its last row 0, 0, 0, 1), 64 bones a row, into which each posed model's skins are written once a frame, from the
	least to the most joint its blended parts are moved by, and which is uploaded once before the passes. A blended part's instance record contains its model's first bone in
	the palette, so the models of one mesh and one material in many poses are still one instanced draw. It is culled by its bones' boxes
	in their pose: each bone's box around the vertices it moves, computed once for each mesh, moved by the bone. A part whose material
	has a surface shader is drawn through the palette, as the shader's vertex function reads the skinned vertex in the model's space.

	A posed model's skins are computed once a frame, and its skinned parts are covered by one box, its joints' boxes moved by their skin
	matrices: a model whose box is outside the camera's frustum doesn't draw any of them, and one whose box is inside every plane draws
	each without a test of its own. A part its file places under a bone is drawn at that bone's posed place. Its programs are the lit,
	unlit and failed programs' skinned twins (`lit_skinned.vert`, `unlit_skinned.vert`, through `skinning.glsl`), each blended part's
	bones and weights a third buffer of its mesh's. A skinned surface whose texture failed is drawn magenta in its bind pose, by the
	failed program.

	Installed by the first read of a model's skeleton (`ModelSkeleton.install`), so an application whose models aren't posed doesn't
	link it, and draws its skinned models in their bind pose. Cribbed from helix-raylib's `Skinning` (the palette's layout) and
	helix-render's `GpuMesh` (a box for each bone). */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.ModelSkeleton)
class BonePalette {
	// A bone's texels in the palette (its skin matrix's three rows) and its bytes, 16 a texel; and a row's bones.
	static inline final BONE_TEXELS = 3;
	static inline final BONE_BYTES = 48;
	static inline final ROW_BONES = 64;
	// How far a weight may be from 1, or the other weights' sum from 0, for its vertex to follow one joint: half a step of an 8-bit
	// weight.
	static inline final RIGID_TOLERANCE = .5 / 255;
	// A part's joint as fitted (fitParts), when it isn't a rigid part's: a skinned part blending its joints, a skinned part without a
	// bone's box in its skin (drawn through the palette, culled by its own box alone), and a part that isn't skinned.
	static inline final BLENDED = -1;
	static inline final UNCOVERED = -2;
	static inline final UNSKINNED = -3;
	// The palette's frames, counted over every palette, so a skin written in one palette's frame isn't read as written in another's.
	static var frames = 0;
	// The box boxPart computed last.
	static final partBox = new Aabb3d();

	// Installs the skinning's hooks in the models' pass.
	static function install():Void {
		if (ModelPass.poseModel == null) {
			ModelPass.poseModel = poseModel;
			ModelPass.boxPart = boxPart;
			ModelPass.uploadBones = upload;
			ModelPass.skinnedShader = shader;
			ModelPass.blendsPart = blendsPart;
		}
	}

	// A program's skinned twin's shader, by program: lit, lit and mapped (ModelPass.MAPPED), or unlit. A skinned surface whose texture failed is drawn by the failed program
	// in its bind pose.
	static function shader(program:Int):Shader
		return program == ModelPass.MAPPED ? Shader.compile("shaders/lit_skinned.vert",
			"shaders/lit_mapped.frag") : program == ModelPass.LIT ? Shader.compile("shaders/lit_skinned.vert",
			"shaders/lit.frag") : Shader.compile("shaders/unlit_skinned.vert", "shaders/unlit.frag");

	// A posed model's parts placed into the pass's pose arrays: each visible part's mesh copy, kind, world matrix and first bone;
	// and the model's box around its covered parts in the world, and where it lies in the frustum (pass.coarse), inside without one. The skins are computed once a frame, the parts fitted again when one changed, and the blended parts' skins written
	// into the palette, except when the model's box is outside the frustum. A blended part's box is computed when it is read (boxPart).
	static function poseModel(pass:ModelPass, model:Model3d, world:Matrix4, frustum:Null<Frustum>):Void {
		var skeleton:ModelSkeleton = cast model.posing;
		var parts = model.meshes;
		var count = parts.length;
		pass.fitPose(count);
		pass.coarse = ModelPass.COARSE_PARTS;
		var meshes = pass.renderer.useMeshes();
		var copies = pass.poseCopies,
			kinds = pass.poseKinds,
			worlds = pass.poseWorlds,
			bones = pass.poseBones;
		for (index in 0...count) {
			copies[index] = meshes.copyOf(parts[index].meshHandle);
			kinds[index] = ModelPass.PLACED_MODEL;
			worlds[index] = world;
			bones[index] = -1;
			if (model.placer != null) {
				var placed = model.placer.place(index, world, true);
				if (placed == null)
					copies[index] = null;
				else if (placed != world) {
					kinds[index] = ModelPass.PLACED_BONE;
					worlds[index] = placed;
				}
			}
		}
		skeleton.refresh();
		if (skeleton.skeleton == null)
			return;
		var palette = use(pass);
		fitParts(pass, skeleton, model);
		if (skeleton.allCovered) {
			// Outside by where its animation reaches at any time, it isn't posed.
			var reach = skeleton.reachBox();
			if (reach != null && pass.misses(frustum, pass.placeBox(reach, world, pass.coarseBox))) {
				pass.coarse = ModelPass.COARSE_OUTSIDE;
				for (index in 0...count)
					kinds[index] = ModelPass.PLACED_BLENDED + ModelPass.COVERED;
				return;
			}
		}
		skeleton.poseSkins(palette.frame);
		var local = coarseOf(skeleton, palette.frame);
		if (!local.isEmpty) {
			var box = pass.placeBox(local, world, pass.coarseBox);
			pass.coarse = pass.misses(frustum,
				box) ? ModelPass.COARSE_OUTSIDE : frustum == null
				|| inside(frustum, box) ? ModelPass.COARSE_INSIDE : ModelPass.COARSE_PARTS;
		}
		var outside = pass.coarse == ModelPass.COARSE_OUTSIDE;
		var joints = skeleton.fittedJoints;
		for (index in 0...count) {
			var copy = copies[index];
			if (copy == null || !parts[index].visible)
				continue;
			var joint = joints[index];
			if (joint == UNSKINNED) {
				// Placed by its file's node already.
				if (kinds[index] == ModelPass.PLACED_BONE)
					continue;
				var placed = skeleton.placePart(index, world);
				if (placed != null) {
					kinds[index] = ModelPass.PLACED_BONE;
					worlds[index] = placed;
				}
				continue;
			}
			var skin = skeleton.skinOf(index);
			var matrices = skeleton.skinnings[skin];
			if (joint >= 0) {
				kinds[index] = ModelPass.PLACED_RIGID + ModelPass.COVERED;
				if (!outside)
					worlds[index] = Matrix4.compose(matrices[joint], world, skeleton.partWorld(index));
				continue;
			}
			var covered = joint == BLENDED;
			kinds[index] = ModelPass.PLACED_BLENDED + (covered ? ModelPass.COVERED : 0);
			if (outside && covered)
				continue;
			if (copy.skinBuffer == 0)
				uploadSkin(pass, copy);
			bones[index] = palette.write(skeleton, skin);
		}
	}

	// A blended part's box as posed, in the model's space: its bones' boxes moved by their skin matrices, or its mesh's without any. The
	// part is at the pass's hookPart, of the model the pass posed last. The box is shared.
	static function boxPart(pass:ModelPass, model:Model3d):Aabb3d {
		var skeleton:ModelSkeleton = cast model.posing;
		var copy = pass.poseCopies[pass.hookPart];
		var box = partBox.makeEmpty();
		if (!ModelSkeleton.addSkinnedBox(copy.jointBoxes, skeleton.skinnings[skeleton.skinOf(pass.hookPart)], box))
			box.copyFrom(copy.bounds);
		return box;
	}

	// Whether a posed model's part blends its joints, as fitParts determines, before it is drawn.
	static function blendsPart(pass:ModelPass, model:Model3d, index:Int):Bool {
		if (model.posing == null)
			return false;
		var skeleton:ModelSkeleton = cast model.posing;
		skeleton.refresh();
		if (skeleton.skeleton == null)
			return false;
		var copy = pass.renderer.useMeshes().copyOf(model.meshes[index].meshHandle),
			skin = skeleton.skinOf(index);
		if (copy == null || skin < 0 || copy.mesh.jointIndices == null || copy.mesh.weights == null)
			return false;
		if (!copy.classified)
			classify(copy);
		var length = skeleton.data.skins[skin].boneIndices.length;
		return copy.leastJoint < 0 || copy.leastJoint >= length || copy.rigidJoint < 0 || copy.rigidJoint >= length || surfaced(model, model.meshes[index]);
	}

	// The model's parts fitted: each one's joint (its rigid joint, BLENDED, UNCOVERED or UNSKINNED) read, and when a part's mesh or joint
	// differs from what was fitted, the box around the covered parts' joints and each skin's range of blended joints built again. A
	// skinned mesh is read at its first pose (classify). A rigid mesh whose joint isn't in its skin, or whose material has a surface
	// shader, is drawn as a blended one.
	static function fitParts(pass:ModelPass, skeleton:ModelSkeleton, model:Model3d):Void {
		var parts = model.meshes;
		var copies = pass.poseCopies;
		var meshes = skeleton.fittedMeshes, joints = skeleton.fittedJoints;
		var same = meshes.length == parts.length;
		if (!same) {
			meshes.resize(parts.length);
			joints.resize(parts.length);
		}
		for (index in 0...parts.length) {
			var copy = copies[index];
			var joint = UNSKINNED;
			var skin = skeleton.skinOf(index);
			if (copy != null && skin >= 0 && copy.mesh.jointIndices != null && copy.mesh.weights != null) {
				if (!copy.classified)
					classify(copy);
				var length = skeleton.data.skins[skin].boneIndices.length;
				if (copy.leastJoint < 0 || copy.leastJoint >= length)
					joint = UNCOVERED;
				else if (copy.rigidJoint >= 0 && copy.rigidJoint < length && !surfaced(model, parts[index]))
					joint = copy.rigidJoint;
				else
					joint = BLENDED;
			}
			var mesh = copy != null ? copy.mesh : null;
			if (meshes[index] != mesh || joints[index] != joint) {
				meshes[index] = mesh;
				joints[index] = joint;
				same = false;
			}
		}
		var caster = casterOf(skeleton);
		if (!same || skeleton.casterFits != (caster == null ? -1 : caster.coarseFits))
			fitCoarse(pass, skeleton);
		skeleton.coarseVersion = skeleton.version;
	}

	// The skeleton of the model that casts a skeleton's shadow, when it has the same matrices and its boxes are fitted, so one box
	// around both is computed; or null.
	static function casterOf(skeleton:ModelSkeleton):Null<ModelSkeleton> {
		var caster = skeleton.caster;
		return caster != null
			&& !caster.disposed
			&& !caster.model.disposed
			&& caster.owner == skeleton
			&& caster.ownerVersion == skeleton.version
			&& caster.coarseVersion == caster.version
			&& caster.borrows() ? caster : null;
	}

	// Whether a part's material, or the model's in its place, has a surface shader.
	static function surfaced(model:Model3d, part:Mesh3d):Bool {
		var shared = model.materialHandle;
		var material = (shared != ResourceHandle.none ? shared : part.materialHandle).resource;
		return ModelPass.surfaceProgram != null && material != null && material.shaderHandle != ResourceHandle.none;
	}

	// The box around the covered parts' joints built again from the fitted parts, each joint's box the union of its covered parts'
	// (a rigid part's mesh box, a blended part's bones' boxes), and each skin's least and most joint its blended and uncovered parts are
	// moved by.
	static function fitCoarse(pass:ModelPass, skeleton:ModelSkeleton):Void {
		var boxes = skeleton.coarseBoxes, joints = skeleton.fittedJoints;
		var least = skeleton.paletteLeast, most = skeleton.paletteMost;
		boxes.resize(0);
		var skinCount = skeleton.data.skins.length;
		least.resize(skinCount);
		most.resize(skinCount);
		for (skin in 0...skinCount)
			least[skin] = most[skin] = -1;
		// Each joint's entry in boxes, by its skin and its index in the skin.
		var at = new Map<Int, Int>();
		function add(skin:Int, joint:Int, minX:Float, minY:Float, minZ:Float, maxX:Float, maxY:Float, maxZ:Float):Void {
			var key = skin * 65536 + joint;
			var b:Null<Int> = at.get(key);
			if (b == null) {
				at.set(key, boxes.length);
				for (value in [skin, joint, minX, minY, minZ, maxX, maxY, maxZ])
					boxes.push(value);
				return;
			}
			var o:Int = b;
			boxes[o + 2] = Math.min(boxes[o + 2], minX);
			boxes[o + 3] = Math.min(boxes[o + 3], minY);
			boxes[o + 4] = Math.min(boxes[o + 4], minZ);
			boxes[o + 5] = Math.max(boxes[o + 5], maxX);
			boxes[o + 6] = Math.max(boxes[o + 6], maxY);
			boxes[o + 7] = Math.max(boxes[o + 7], maxZ);
		}
		for (index in 0...joints.length) {
			var joint = joints[index];
			if (joint == UNSKINNED)
				continue;
			var copy = pass.poseCopies[index];
			var skin = skeleton.skinOf(index);
			if (joint < 0) {
				if (least[skin] < 0 || copy.leastJoint < least[skin])
					least[skin] = copy.leastJoint;
				if (copy.mostJoint > most[skin])
					most[skin] = copy.mostJoint;
			}
			if (joint >= 0) {
				var bounds = copy.bounds;
				add(skin, joint, bounds.minX, bounds.minY, bounds.minZ, bounds.maxX, bounds.maxY, bounds.maxZ);
			} else if (joint == BLENDED) {
				var length = skeleton.data.skins[skin].boneIndices.length;
				var jointBoxes = copy.jointBoxes;
				var b = 0;
				while (b < jointBoxes.length) {
					var j = Std.int(jointBoxes[b]);
					if (j < length)
						add(skin, j, jointBoxes[b + 1], jointBoxes[b + 2], jointBoxes[b + 3], jointBoxes[b + 4], jointBoxes[b + 5], jointBoxes[b + 6]);
					b += 7;
				}
			}
		}
		skeleton.coarseFrame = -1;
		skeleton.coarseFits++;
		// The boxes of the model that casts its shadow, at the same joints.
		var caster = casterOf(skeleton);
		skeleton.casterFits = caster == null ? -1 : caster.coarseFits;
		if (caster != null) {
			var others = caster.coarseBoxes, b = 0;
			while (b < others.length) {
				var skin = Std.int(others[b]);
				add(caster.lentSkins[skin], caster.lentJoints[skin][Std.int(others[b + 1])], others[b + 2], others[b + 3], others[b + 4], others[b + 5],
					others[b + 6], others[b + 7]);
				b += 8;
			}
		}
		skeleton.allCovered = joints.length > 0;
		for (joint in joints)
			if (joint == UNSKINNED || joint == UNCOVERED)
				skeleton.allCovered = false;
		// Each box's furthest corner from its joint, in the joint's bone's space, where its inverse bind places the mesh's.
		var furthest = 0.;
		var b = 0;
		while (b < boxes.length) {
			var m = skeleton.data.skins[Std.int(boxes[b])].inverseBinds[Std.int(boxes[b + 1])];
			var box = boneBox.makeEmpty();
			Model3d.addCorners(boxes[b + 2], boxes[b + 3], boxes[b + 4], boxes[b + 5], boxes[b + 6], boxes[b + 7], m, box);
			var x = Math.max(-box.minX, box.maxX),
				y = Math.max(-box.minY, box.maxY),
				z = Math.max(-box.minZ, box.maxZ);
			furthest = Math.max(furthest, x * x + y * y + z * z);
			b += 8;
		}
		skeleton.coarseReach = Math.sqrt(furthest);
	}

	static final boneBox = new Aabb3d();

	// The covered parts' box in the model's space, computed once a frame: each joint's box (fitCoarse) moved by its skin matrix. The model
	// that casts another's shadow has the other's box, which contains its parts (casterOf).
	static function coarseOf(skeleton:ModelSkeleton, frame:Int):Aabb3d {
		var owner = skeleton.owner;
		if (owner != null
			&& owner.caster == skeleton
			&& owner.casterFits == skeleton.coarseFits
			&& owner.coarseVersion == owner.version
			&& casterOf(owner) == skeleton)
			return coarseOf(owner, frame);
		var local = skeleton.coarseLocal;
		if (skeleton.coarseFrame == frame)
			return local;
		skeleton.coarseFrame = frame;
		local.makeEmpty();
		var boxes = skeleton.coarseBoxes;
		var b = 0;
		while (b < boxes.length) {
			Model3d.addCorners(boxes[b + 2], boxes[b + 3], boxes[b + 4], boxes[b + 5], boxes[b + 6], boxes[b + 7],
				skeleton.skinnings[Std.int(boxes[b])][Std.int(boxes[b + 1])], local);
			b += 8;
		}
		return local;
	}

	// Whether a box is inside each of a frustum's planes: its corner nearest each plane's outside is in front of it. A box inside is
	// inside every box it contains, so a part inside the model's box passes Frustum.intersectsBounds.
	static function inside(frustum:Frustum, box:Aabb3d):Bool {
		var p = frustum.planes;
		for (plane in 0...6) {
			var i = plane * 4, a = p[i], b = p[i + 1], c = p[i + 2];
			if (a * (a >= 0 ? box.minX : box.maxX)
				+ b * (b >= 0 ? box.minY : box.maxY)
				+ c * (c >= 0 ? box.minZ : box.maxZ)
				+ p[i + 3] < 0)
				return false;
		}
		return true;
	}

	// A skinned mesh's joints read, and its bones' boxes computed: the joint every vertex follows (rigidJoint, -1 when a vertex blends joints or doesn't have a weight),
	// and the least and the most joint a vertex is moved by at a weight above 0. A vertex follows a joint when the joint's weights, over
	// their sum, are within RIGID_TOLERANCE of 1.
	static function classify(copy:MeshCopy):Void {
		var mesh = copy.mesh;
		if (copy.jointBoxes == null)
			copy.jointBoxes = ModelSkeleton.computeJointBoxes(mesh);
		var joints = mesh.jointIndices, weights = mesh.weights;
		var rigid = -1, blends = false;
		var least = -1, most = -1;
		for (v in 0...mesh.vertexCount) {
			var sum = 0.;
			for (k in 0...4)
				sum += weights[v * 4 + k];
			var heaviest = -1, heaviestWeight = 0.;
			for (k in 0...4) {
				var weight = weights[v * 4 + k];
				if (weight <= 0)
					continue;
				var joint = joints[v * 4 + k];
				if (least < 0 || joint < least)
					least = joint;
				if (joint > most)
					most = joint;
				if (weight > heaviestWeight) {
					heaviestWeight = weight;
					heaviest = joint;
				}
			}
			if (blends)
				continue;
			if (heaviest < 0) {
				blends = true;
				continue;
			}
			var follows = 0.;
			for (k in 0...4)
				if (joints[v * 4 + k] == heaviest && weights[v * 4 + k] > 0)
					follows += weights[v * 4 + k];
			if (follows / sum < 1 - RIGID_TOLERANCE || rigid >= 0 && heaviest != rigid)
				blends = true;
			else
				rigid = heaviest;
		}
		copy.rigidJoint = blends ? -1 : rigid;
		copy.leastJoint = least;
		copy.mostJoint = most;
		copy.classified = true;
	}

	// The palette uploaded before the passes, once a frame that wrote to it.
	static function upload(pass:ModelPass):Void {
		var palette:Null<BonePalette> = cast pass.bones;
		if (palette != null)
			palette.uploadFrame();
	}

	// The pass's palette, created at its first use.
	static function use(pass:ModelPass):BonePalette {
		if (pass.bones == null)
			pass.bones = new BonePalette(pass);
		return cast pass.bones;
	}

	// A skinned mesh's bones and weights uploaded as its third buffer: each vertex's four bones and four weights, the weights adding up
	// to 1, each an unsigned 16-bit integer. A bone of weight 0 is written as the vertex's heaviest bone (the mesh's least without
	// one), so every bone read is one the palette contains.
	static function uploadSkin(pass:ModelPass, copy:MeshCopy):Void {
		var mesh = copy.mesh;
		var count = mesh.vertexCount;
		var joints = mesh.jointIndices, weights = mesh.weights;
		var bytes = Bytes.alloc(count * GpuMeshes.SKIN_BYTES);
		#if js
		// Written through a view, as Bytes.setUInt16 writes a byte at a time.
		var shorts = new js.lib.Uint16Array(bytes.getData());
		#end
		inline function write(at:Int, value:Int):Void #if js shorts[at >> 1] = value #else bytes.setUInt16(at, value) #end;
		for (v in 0...count) {
			var at = v * GpuMeshes.SKIN_BYTES;
			var sum = 0.;
			var heaviest = copy.leastJoint < 0 ? 0 : copy.leastJoint,
				heaviestWeight = 0.;
			for (k in 0...4) {
				var weight = weights[v * 4 + k];
				sum += weight;
				if (weight > heaviestWeight) {
					heaviestWeight = weight;
					heaviest = joints[v * 4 + k];
				}
			}
			for (k in 0...4) {
				var joint = weights[v * 4 + k] > 0 ? joints[v * 4 + k] : heaviest;
				write(at + k * 2, joint < 0 ? 0 : joint > 65535 ? 65535 : joint);
				var weight = sum > 0 ? weights[v * 4 + k] / sum : 0;
				write(at + 8 + k * 2, Math.round((weight < 0 ? 0 : weight > 1 ? 1 : weight) * 65535));
			}
		}
		copy.skinBuffer = pass.graphics.createStaticBuffer(bytes, bytes.length, false);
	}

	final pass:ModelPass;
	// The palette's bytes, a whole number of rows, and its rows; the bones written this frame; the frame's number.
	var bytes = Bytes.alloc(BONE_BYTES * ROW_BONES);
	#if js
	// The palette's bytes as floats, written through rather than Bytes.setFloat's DataView; created again as the palette grows.
	var floats:js.lib.Float32Array;
	#end
	var rows = 1;
	var used = 0;
	var frame = 0;
	// The bones uploaded this frame: the shadows' casters' palette is uploaded before their passes, and again before the screen's only
	// when the models drawn there wrote more.
	var uploaded = 0;
	// The data texture, its rows, 0 until the first upload, and the smaller ones it replaced this frame, disposed at the next frame's
	// start: the palette may grow before the shadow passes and again before the screen's. A lost context's restoration recreates a
	// data texture under its handle, and the palette is uploaded again each frame that writes to it, so the texture is retained.
	var texture = 0;
	var textureRows = 0;
	final retired:Array<Int> = [];

	function new(pass:ModelPass) {
		this.pass = pass;
		#if js
		floats = new js.lib.Float32Array(bytes.getData());
		#end
		frame = ++frames;
		pass.renderer.starts.push(startFrame);
	}

	// A frame started: the bones written last frame forgotten, and the replaced textures disposed.
	function startFrame():Void {
		frame = ++frames;
		used = uploaded = 0;
		if (retired.length > 0) {
			for (old in retired)
				pass.graphics.disposeTexture(old);
			retired.resize(0);
		}
	}

	// A model's skin written into the palette once a frame, from the least to the most joint its blended parts are moved by (fitCoarse),
	// at a bone of the palette at or past the least; returns the skin's first bone there, the bone its joint 0 would be at.
	function write(skeleton:ModelSkeleton, skin:Int):Int {
		var frames = skeleton.paletteFrames, offsets = skeleton.paletteOffsets;
		while (frames.length <= skin) {
			frames.push(0);
			offsets.push(0);
		}
		if (frames[skin] == frame)
			return offsets[skin];
		var matrices = skeleton.skinnings[skin];
		var least = skeleton.paletteLeast[skin],
			most = skeleton.paletteMost[skin];
		if (most >= matrices.length)
			most = matrices.length - 1;
		frames[skin] = frame;
		if (least < 0 || most < least) {
			offsets[skin] = 0;
			return 0;
		}
		var count = most - least + 1;
		var start = used < least ? least : used;
		var needed = start + count;
		if (needed > rows * ROW_BONES) {
			var grown = rows;
			while (needed > grown * ROW_BONES)
				grown *= 2;
			var larger = Bytes.alloc(grown * ROW_BONES * BONE_BYTES);
			larger.blit(0, bytes, 0, used * BONE_BYTES);
			bytes = larger;
			#if js
			floats = new js.lib.Float32Array(bytes.getData());
			#end
			rows = grown;
		}
		// Each bone's three rows, a texel each: its matrix's x, y and z rows, each its three columns then its translation.
		var at = start * BONE_BYTES;
		for (j in 0...count) {
			var m = matrices[least + j], o = at + j * BONE_BYTES;
			put(o, m.m0);
			put(o + 4, m.m4);
			put(o + 8, m.m8);
			put(o + 12, m.m12);
			put(o + 16, m.m1);
			put(o + 20, m.m5);
			put(o + 24, m.m9);
			put(o + 28, m.m13);
			put(o + 32, m.m2);
			put(o + 36, m.m6);
			put(o + 40, m.m10);
			put(o + 44, m.m14);
		}
		offsets[skin] = start - least;
		used = needed;
		return offsets[skin];
	}

	// Writes a float into the palette's bytes where write has room for it: natively without Bytes.setFloat's bounds check and call, in
	// a page through the bytes' float view, as QuadBatch writes its records.
	inline function put(at:Int, value:Float):Void {
		#if cpp
		untyped __global__.__hxcpp_memory_set_float(bytes.getData(), at, value);
		#elseif js
		floats[at >> 2] = value;
		#else
		bytes.setFloat(at, value);
		#end
	}

	// The palette uploaded when this frame wrote to it since its last upload, into a texture of its rows, created again when it grew.
	// The platform rewrites a data texture whole, so every row is uploaded, those past the bones written too.
	function uploadFrame():Void {
		if (used == uploaded)
			return;
		uploaded = used;
		var graphics = pass.graphics;
		if (texture == 0 || textureRows != rows) {
			if (texture != 0)
				retired.push(texture);
			texture = graphics.createDataTexture(ROW_BONES * BONE_TEXELS, rows);
			textureRows = rows;
		}
		graphics.updateTexture(texture, 0, 0, ROW_BONES * BONE_TEXELS, rows, bytes);
		pass.paletteTexture = texture;
	}
}
