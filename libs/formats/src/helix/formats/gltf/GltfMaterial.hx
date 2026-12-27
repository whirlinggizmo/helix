package helix.formats.gltf;

/** Represents one material of a glTF model: its metallic-roughness factors and the images its textures sample.

	Each texture is stored as the index of its image in `GltfFile.images`, the image its glTF texture's `source` names; a sampler, a
	texture coordinate set other than the first and a texture's transform are not read. Factors the file omits use glTF's defaults. */
class GltfMaterial {
	/** Gets the material's name: empty when the file doesn't have one. */
	public final name:String;

	/** Gets whether the material has a `pbrMetallicRoughness` block, which contains its base color, metalness and roughness: when it
		hasn't, those are glTF's defaults. */
	public final hasPbrMetallicRoughness:Bool;

	/** Gets the base color factor: red, green, blue and alpha, each 0 to 1, multiplying the base color image. Defaults to 1, 1, 1, 1. */
	public final baseColorFactor:Array<Float>;

	/** Gets the index of the base color image in `GltfFile.images`, or -1 when there isn't one. */
	public final baseColorImageIndex:Int;

	/** Gets the metalness factor, 0 to 1. Defaults to 1. */
	public final metallic:Float;

	/** Gets the roughness factor, 0 to 1. Defaults to 1. */
	public final roughness:Float;

	/** Gets the index of the metallic-roughness image in `GltfFile.images`, or -1 when there isn't one: roughness in its green channel,
		metalness in its blue. */
	public final metallicRoughnessImageIndex:Int;

	/** Gets the index of the normal map's image in `GltfFile.images`, or -1 when there isn't one. */
	public final normalImageIndex:Int;

	/** Gets how strongly the normal map bends the normals: its x and y are multiplied by it. Defaults to 1. */
	public final normalScale:Float;

	/** Gets the index of the occlusion image in `GltfFile.images`, or -1 when there isn't one: how much light reaches each point, in its
		red channel. */
	public final occlusionImageIndex:Int;

	/** Gets how much the occlusion image darkens, 0 (not at all) to 1. Defaults to 1. */
	public final occlusionStrength:Float;

	/** Gets the emissive factor: red, green and blue, each 0 to 1, multiplying the emissive image. Defaults to 0, 0, 0. */
	public final emissiveFactor:Array<Float>;

	/** Gets what the emissive factor and image are multiplied by, 0 or more, the `KHR_materials_emissive_strength` extension: a Blender
		material's emission strength. Above 1, the light may be brighter than white. Defaults to 1. */
	public final emissiveStrength:Float;

	/** Gets the index of the emissive image in `GltfFile.images`, or -1 when there isn't one. */
	public final emissiveImageIndex:Int;

	/** Gets whether the material is unlit, the `KHR_materials_unlit` extension: its base color is what it displays, and the rest is
		unused. */
	public final unlit:Bool;

	/** Gets how the base color's alpha is read, glTF's `alphaMode`: `OPAQUE` (alpha ignored), `MASK` (cut out below `alphaCutoff`) or
		`BLEND` (blended). Defaults to `OPAQUE`. */
	public final alphaMode:String;

	/** Gets the alpha below which a `MASK` material is cut out, 0 to 1. Defaults to 0.5; read only when `alphaMode` is `MASK`. */
	public final alphaCutoff:Float;

	/** Gets the material's custom properties, its `extras`: a Blender material's custom properties. Empty when it doesn't have any. */
	public final extras:GltfExtras;

	@:allow(helix.formats.gltf)
	function new(name:String, hasPbrMetallicRoughness:Bool, baseColorFactor:Array<Float>, baseColorImageIndex:Int, metallic:Float, roughness:Float,
			metallicRoughnessImageIndex:Int, normalImageIndex:Int, normalScale:Float, occlusionImageIndex:Int, occlusionStrength:Float,
			emissiveFactor:Array<Float>, emissiveStrength:Float, emissiveImageIndex:Int, unlit:Bool, alphaMode:String, alphaCutoff:Float, extras:GltfExtras) {
		this.extras = extras;
		this.name = name;
		this.unlit = unlit;
		this.alphaMode = alphaMode;
		this.alphaCutoff = alphaCutoff;
		this.hasPbrMetallicRoughness = hasPbrMetallicRoughness;
		this.baseColorFactor = baseColorFactor;
		this.baseColorImageIndex = baseColorImageIndex;
		this.metallic = metallic;
		this.roughness = roughness;
		this.metallicRoughnessImageIndex = metallicRoughnessImageIndex;
		this.normalImageIndex = normalImageIndex;
		this.normalScale = normalScale;
		this.occlusionImageIndex = occlusionImageIndex;
		this.occlusionStrength = occlusionStrength;
		this.emissiveFactor = emissiveFactor;
		this.emissiveStrength = emissiveStrength;
		this.emissiveImageIndex = emissiveImageIndex;
	}
}
