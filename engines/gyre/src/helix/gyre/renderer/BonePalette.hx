package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.geometry.Aabb3d;
import helix.gyre.renderer.GpuMeshes.MeshCopy;
import helix.math.Matrix4;
import helix.services.shaders.Shader;

/** The skinning's part of the models' pass: the frame's bone palette, a data texture of four texels a bone (each bone's skin matrix,
	its columns), 64 bones a row, into which each posed model's skins are written once a frame at their first draw and which is uploaded
	once before the passes; and the parts of a posed model placed. A skinned part's instance record contains its model's first bone in
	the palette, so the models of one mesh and one material in many poses are still one instanced draw. It is culled by its bones'
	boxes in their pose: each bone's box around the vertices it moves, computed once for each mesh, moved by the bone. A part its file
	places under a bone is drawn at that bone's posed place. Its programs are the lit, unlit and failed programs' skinned twins
	(`lit_skinned.vert`, `unlit_skinned.vert`, through `skinning.glsl`), each part's bones and weights a third buffer of its mesh's. A
	skinned surface whose texture failed is drawn magenta in its bind pose, by the failed program.

	Installed by the first read of a model's skeleton (`ModelSkeleton.install`), so an application whose models aren't posed doesn't
	link it, and draws its skinned models in their bind pose. Cribbed from helix-raylib's `Skinning` (the palette's layout) and
	helix-render's `GpuMesh3d` (a box for each bone). */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.ModelSkeleton)
class BonePalette {
	// A bone's bytes in the palette: 16 floats, and a row's bones.
	static inline final BONE_BYTES = 64;
	static inline final ROW_BONES = 64;
	// The palette's frames, counted over every palette, so a skin written in one palette's frame isn't read as written in another's.
	static var frames = 0;
	// A posed part's box in the model's space, shared.
	static final posedBounds = new Aabb3d();

	// Installs the skinning's hooks in the models' pass.
	static function install():Void {
		if (ModelPass.posePart == null) {
			ModelPass.posePart = posePart;
			ModelPass.uploadBones = upload;
			ModelPass.skinnedShader = shader;
		}
	}

	// A program's skinned twin's shader, by program: lit or unlit. A skinned surface whose texture failed is drawn by the failed program
	// in its bind pose.
	static function shader(program:Int):Shader
		return program == ModelPass.LIT ? Shader.compile("shaders/lit_skinned.vert",
			"shaders/lit.frag") : Shader.compile("shaders/unlit_skinned.vert", "shaders/unlit.frag");

	// A part of a posed model placed: a skinned part's skin written into the palette, its first bone (poseBone) and its box from its
	// bones'; a part under a bone at the bone's place (poseWorld). Returns its box in the world, or null for a part under a bone while
	// its file is read again for it.
	static function posePart(pass:ModelPass, model:Model3d, copy:MeshCopy, world:Matrix4):Null<Aabb3d> {
		var index = pass.hookPart;
		var skeleton:ModelSkeleton = cast model.posing;
		pass.poseBone = -1;
		pass.poseWorld = world;
		skeleton.refresh();
		if (skeleton.skeleton == null)
			return pass.placeBox(copy.bounds, world);
		var skin = skeleton.skinOf(index), mesh = copy.mesh;
		if (skin >= 0 && mesh.jointIndices != null && mesh.weights != null) {
			var palette = use(pass);
			pass.poseBone = palette.write(skeleton, skin);
			if (copy.skinBuffer == 0)
				uploadSkin(pass, copy);
			if (copy.jointBoxes == null)
				copy.jointBoxes = ModelSkeleton.computeJointBoxes(mesh);
			var local = posedBounds.makeEmpty();
			if (!ModelSkeleton.addSkinnedBox(copy.jointBoxes, skeleton.skinnings[skin], local))
				local.copyFrom(copy.bounds);
			return pass.placeBox(local, world);
		}
		if (!skeleton.bonesKnown())
			return null;
		var placed = skeleton.placePart(index, world);
		if (placed != null)
			pass.poseWorld = placed;
		return pass.placeBox(copy.bounds, pass.poseWorld);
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
	// to 1, each an unsigned 16-bit integer.
	static function uploadSkin(pass:ModelPass, copy:MeshCopy):Void {
		var mesh = copy.mesh;
		var count = mesh.vertexCount;
		var joints = mesh.jointIndices, weights = mesh.weights;
		var bytes = Bytes.alloc(count * GpuMeshes.SKIN_BYTES);
		for (v in 0...count) {
			var at = v * GpuMeshes.SKIN_BYTES;
			var sum = 0.;
			for (k in 0...4)
				sum += weights[v * 4 + k];
			for (k in 0...4) {
				var joint = joints[v * 4 + k];
				bytes.setUInt16(at + k * 2, joint < 0 ? 0 : joint > 65535 ? 65535 : joint);
				var weight = sum > 0 ? weights[v * 4 + k] / sum : 0;
				bytes.setUInt16(at + 8 + k * 2, Math.round((weight < 0 ? 0 : weight > 1 ? 1 : weight) * 65535));
			}
		}
		copy.skinBuffer = pass.graphics.createStaticBuffer(bytes, bytes.length, false);
	}

	final pass:ModelPass;
	// The palette's bytes, a whole number of rows, and its rows; the bones written this frame; the frame's number.
	var bytes = Bytes.alloc(BONE_BYTES * ROW_BONES);
	var rows = 1;
	var used = 0;
	var frame = 0;
	// The bones uploaded this frame: the shadows' casters' palette is uploaded before their passes, and again before the screen's only
	// when the models drawn there wrote more.
	var uploaded = 0;
	// The data texture, its rows, 0 until the first upload and after a lost context, and the smaller ones it replaced this frame,
	// disposed at the next frame's start: the palette may grow before the shadow passes and again before the screen's.
	var texture = 0;
	var textureRows = 0;
	final retired:Array<Int> = [];

	function new(pass:ModelPass) {
		this.pass = pass;
		frame = ++frames;
		pass.renderer.starts.push(startFrame);
		pass.renderer.restores.push(restored);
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

	// After a lost context: the platform has disposed the textures, and the palette's is created again at the next upload.
	function restored():Void {
		texture = textureRows = 0;
		retired.resize(0);
	}

	// A model's skin written into the palette, once a frame; returns its first bone there.
	function write(skeleton:ModelSkeleton, skin:Int):Int {
		var frames = skeleton.paletteFrames, offsets = skeleton.paletteOffsets;
		while (frames.length <= skin) {
			frames.push(0);
			offsets.push(0);
		}
		if (frames[skin] == frame)
			return offsets[skin];
		var matrices = skeleton.computeSkin(skin);
		var count = matrices.length;
		var needed = used + count;
		if (needed > rows * ROW_BONES) {
			var grown = rows;
			while (needed > grown * ROW_BONES)
				grown *= 2;
			var larger = Bytes.alloc(grown * ROW_BONES * BONE_BYTES);
			larger.blit(0, bytes, 0, used * BONE_BYTES);
			bytes = larger;
			rows = grown;
		}
		var at = used * BONE_BYTES;
		for (j in 0...count) {
			var m = matrices[j], b = bytes, o = at + j * BONE_BYTES;
			b.setFloat(o, m.m0);
			b.setFloat(o + 4, m.m1);
			b.setFloat(o + 8, m.m2);
			b.setFloat(o + 12, m.m3);
			b.setFloat(o + 16, m.m4);
			b.setFloat(o + 20, m.m5);
			b.setFloat(o + 24, m.m6);
			b.setFloat(o + 28, m.m7);
			b.setFloat(o + 32, m.m8);
			b.setFloat(o + 36, m.m9);
			b.setFloat(o + 40, m.m10);
			b.setFloat(o + 44, m.m11);
			b.setFloat(o + 48, m.m12);
			b.setFloat(o + 52, m.m13);
			b.setFloat(o + 56, m.m14);
			b.setFloat(o + 60, m.m15);
		}
		frames[skin] = frame;
		offsets[skin] = used;
		used = needed;
		return offsets[skin];
	}

	// The palette uploaded when this frame wrote to it since its last upload, into a texture of its rows, created again when it grew.
	function uploadFrame():Void {
		if (used == uploaded)
			return;
		uploaded = used;
		var graphics = pass.graphics;
		if (texture == 0 || textureRows != rows) {
			if (texture != 0)
				retired.push(texture);
			texture = graphics.createDataTexture(ROW_BONES * 4, rows);
			textureRows = rows;
		}
		graphics.updateTexture(texture, 0, 0, ROW_BONES * 4, rows, bytes);
		pass.paletteTexture = texture;
	}
}
