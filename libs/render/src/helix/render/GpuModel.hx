package helix.render;

import helix.geometry.Aabb3d;
import helix.math.Color;
import helix.math.Matrix4;
import helix.services.images.ImageData;
import helix.services.models.ModelData;

/** Represents a model on the GPU: its meshes uploaded, its images converted to textures, its materials converted to
	`Material3d`s over them.

	`Renderer.createModel` creates one from helix-services' `ModelData`; `Batch3d.drawModel` draws it, skinned when its bones are provided.
	It owns its meshes and textures, and `dispose` frees them; its materials may be changed, and a mesh's material swapped through
	`meshMaterialIndices` or `materials`. Its skeleton, skins and animations are the model's (`model.skeleton`). */
class GpuModel {
	/** Gets the model it was created from. */
	public final model:ModelData;

	/** Gets the meshes, beside the model's `meshes`. */
	public final meshes:Array<GpuMesh3d>;

	/** Gets the materials, beside the model's `materials`, and one more, white, when a mesh doesn't have one in the file. */
	public final materials:Array<Material3d>;

	/** Gets the index of each mesh's material in `materials`, beside it in `meshes`. */
	public final meshMaterialIndices:Array<Int>;

	/** Gets the textures, beside the model's `images`; null for an image that is null. */
	public final textures:Array<Null<Texture2d>>;

	/** Gets the box around its meshes at rest, in the model's units. */
	public final bounds = new Aabb3d();

	@:allow(helix.render)
	function new(model:ModelData, meshes:Array<GpuMesh3d>, materials:Array<Material3d>, meshMaterialIndices:Array<Int>, textures:Array<Null<Texture2d>>) {
		this.model = model;
		this.meshes = meshes;
		this.materials = materials;
		this.meshMaterialIndices = meshMaterialIndices;
		this.textures = textures;
	}

	/** Returns the box around the model as drawn: each mesh's vertices, a skinned one's posed on the CPU by its skeleton's bones, placed
		by a transform.

		It is exact, for framing a camera and picking, and processes every vertex.
		@param transform  The model's place in the world.
		@param boneMatrices  Optional. Each bone's place in the model, as `Batch3d.drawModel` accepts them; the rest pose when omitted.
		@param out  Optional. Set to the box; a new one when omitted.
		@return  The box, in world units, or the box emptied for a model without any vertices. */
	public function computeBounds(transform:Matrix4, ?boneMatrices:Array<Matrix4>, ?out:Aabb3d):Aabb3d {
		if (out == null)
			out = new Aabb3d();
		out.makeEmpty();
		var box = new Aabb3d();
		for (i in 0...meshes.length) {
			var skinning = skinningOf(i, boneMatrices);
			meshes[i].computeBounds(transform, skinning, null, box);
			if (!box.isEmpty)
				out.union(box, out);
		}
		return out;
	}

	/** Frees its meshes and textures, after the frame being recorded when it contains a draw of them. A second call doesn't do anything.

		A texture of it an application assigned to another material is freed too. */
	public function dispose():Void {
		if (disposed)
			return;
		disposed = true;
		for (m in meshes)
			m.dispose();
		for (t in textures)
			if (t != null)
				t.dispose();
		if (renderer != null)
			renderer.forget(this);
	}

	@:allow(helix.render)
	var renderer:Null<Renderer> = null;

	@:allow(helix.render)
	var disposed = false;

	// The rest pose's bones in the model, worked out the first time a skinned mesh is drawn without bones; each skin's matrices, reused.
	var rest:Null<Array<Matrix4>> = null;
	final skinnings:Array<Array<Matrix4>> = [];

	// The skinning matrices of a mesh, posed by bones or at rest; null for a mesh without a skin.

	@:allow(helix.render)
	function skinningOf(meshIndex:Int, boneMatrices:Null<Array<Matrix4>>):Null<Array<Matrix4>> {
		var skinIndex = meshIndex < model.meshSkinIndices.length ? model.meshSkinIndices[meshIndex] : -1;
		var skeleton = model.skeleton;
		if (skinIndex < 0 || skeleton == null || !meshes[meshIndex].hasJoints)
			return null;
		var bones = boneMatrices;
		if (bones == null) {
			if (rest == null)
				rest = skeleton.computeWorld(skeleton.computeRestPose());
			bones = rest;
		}
		while (skinnings.length <= skinIndex)
			skinnings.push([]);
		return model.skins[skinIndex].computeSkinning(bones, skinnings[skinIndex]);
	}

	// A model uploaded: its textures, meshes and materials. Each image's decoded image is moved out of the model and disposed once sent: as it
	// is without mipmaps, from its pixels with them (built on the CPU).

	@:allow(helix.render)
	static function make(renderer:Renderer, model:ModelData, mipmapped:Bool, colorSpace:ColorSpace):GpuModel {
		var textures:Array<Null<Texture2d>> = [
			for (image in model.images) {
				var decoded = image == null ? null : image.takeDecoded();
				if (decoded == null) null else {
					var t = mipmapped ? renderer.createTextureMipmapped(new ImageData(image.path, decoded.width, decoded.height,
						decoded.pixels())) : renderer.createTextureFromImage(decoded);
					decoded.dispose();
					t.sampling = new helix.platform.Sampling(Linear, Repeat, Repeat, mipmapped ? Linear : None);
					t;
				}
			}
		];
		var meshes = [for (m in model.meshes) renderer.createMesh(m)];
		var obj = StringTools.endsWith(model.path.toLowerCase(), ".obj");
		var asStored = colorSpace == Srgb || colorSpace == Auto && obj;
		var materials = [];
		for (g in model.materials) {
			var m = new Material3d();
			m.shading = obj ? Phong : MetallicRoughness;
			m.colorSpace = colorSpace == Srgb ? Srgb : Linear;
			var f = g.baseColorFactor;
			m.baseColor = color(f[0], f[1], f[2], f.length > 3 ? f[3] : 1, asStored);
			m.metallic = g.metallic;
			m.roughness = g.roughness;
			var e = g.emissiveFactor;
			m.emissiveColor = color(e[0], e[1], e[2], 1, asStored);
			inline function slot(index:Int, space:ColorSpace):Null<Texture2d> {
				var t = index >= 0 && index < textures.length ? textures[index] : null;
				if (t != null)
					t.colorSpace = space;
				return t;
			}
			m.baseColorTexture = slot(g.baseColorImageIndex, Srgb);
			m.metallicRoughnessTexture = slot(g.metallicRoughnessImageIndex, Linear);
			m.normalTexture = slot(g.normalImageIndex, Linear);
			m.occlusionTexture = slot(g.occlusionImageIndex, Linear);
			m.emissiveTexture = slot(g.emissiveImageIndex, Srgb);
			materials.push(m);
		}
		var indices = [];
		var white = -1;
		for (i in 0...meshes.length) {
			var index = i < model.meshMaterialIndices.length ? model.meshMaterialIndices[i] : -1;
			if (index < 0 || index >= materials.length) {
				if (white < 0) {
					var m = new Material3d();
					m.colorSpace = colorSpace == Srgb ? Srgb : Linear;
					materials.push(m);
					white = materials.length - 1;
				}
				index = white;
			}
			indices.push(index);
		}
		var made = new GpuModel(model, meshes, materials, indices, textures);
		made.renderer = renderer;
		for (m in meshes)
			made.bounds.union(m.bounds, made.bounds);
		renderer.live.set(made, made.dispose);
		return made;
	}

	// A color from a file's factors: as stored, each times 255, or linear encoded to sRGB.
	static function color(r:Float, g:Float, b:Float, a:Float, asStored:Bool):Int {
		inline function channel(c:Float):Int {
			var v = Math.max(0, Math.min(1, c));
			if (!asStored)
				v = Color.linearToSrgb(v);
			return Math.round(v * 255);
		}
		return Math.round(Math.max(0, Math.min(1, a)) * 255) << 24 | channel(r) << 16 | channel(g) << 8 | channel(b);
	}
}
