import haxe.io.Bytes;
import helix.services.assets.Assets;
import helix.services.assets.FileSystemSource;
import helix.services.images.Images;
import helix.services.models.ModelData;
import helix.services.models.Models;

/** Checks Models over fakes: a .gltf whose buffer and image are files of their own (named URI-encoded, beside it in a folder) and whose
	second image is contained in it, read with what it names; its nodes' transforms applied to its mesh's positions and normals; a lines
	primitive omitted; the images decoded for the GPU by index, each with its file's bytes and path, its decoded image returned once, one
	that won't decode null, a load aborted disposing what it decoded; a rig's skeleton (its joints and the node above them), skin,
	skinned mesh unplaced beside its node's transform, and animation of its bones alone; a missing buffer failing the load by
	name; and OBJ files: their libraries (a missing and a broken one skipped) and textures (a missing one null), a mesh for each group
	and material, vertices constructed from corners, v flipped, normals normalized or computed, MTL materials as glTF's, positions'
	colors, an .OBJ, and a file that can't be read failing by its line. */
class ModelsTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float):Bool
		return Math.abs(a - b) < 1e-6;

	// A rig contained in one .gltf: an armature node above a hip and a knee, a skinned triangle on a node of its own, and an animation
	// turning the knee, moving an unrelated node and morph weights.
	static function rig():String {
		var b = new haxe.io.BytesOutput();
		for (v in [0., 0, 0, 1, 0, 0, 0, 1, 0])
			b.writeFloat(v);
		for (j in [0, 1, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0])
			b.writeByte(j);
		for (w in [.5, .5, 0, 0, 1, 0, 0, 0, .25, .75, 0, 0])
			b.writeFloat(w);
		for (t in [0., 2])
			b.writeFloat(t);
		for (r in [0., 0, 0, 1, 0, 0, 1, 0])
			b.writeFloat(r);
		for (v in [0., 0, 0, 1, 1, 1])
			b.writeFloat(v);
		var buffer = haxe.crypto.Base64.encode(b.getBytes());
		var document:Dynamic = {
			asset: {version: "2.0"},
			scene: 0,
			scenes: [{nodes: [0, 4]}],
			nodes: ([
				{name: "armature", translation: [0, 0, 5], children: [1, 3]},
				{name: "hip", translation: [0, 1, 0], children: [2]},
				{name: "knee", translation: [0, 1, 0], children: [5]},
				{
					name: "body",
					extras: {speed: 3},
					mesh: 0,
					skin: 0,
					translation: [7, 0, 0]
				},
				{name: "lamp"},
				{name: "socket", translation: [0, 0, 2]}
			] : Array<Dynamic>),
			skins: [{joints: [2, 1]}],
			meshes: [
				{name: "bodyMesh", extras: {navmesh: true}, primitives: [({attributes: {POSITION: 0, JOINTS_0: 1, WEIGHTS_0: 2}} : Dynamic)]}
			],
			animations: [
				{
					name: "Kick",
					channels: ([
						{sampler: 0, target: {node: 2, path: "rotation"}},
						{sampler: 1, target: {node: 4, path: "translation"}},
						{sampler: 1, target: {node: 1, path: "weights"}}
					] : Array<Dynamic>),
					samplers: [{input: 3, output: 4}, {input: 3, output: 5}]
				}
			],
			buffers: [{byteLength: 160, uri: "data:application/octet-stream;base64," + buffer}],
			bufferViews: ([
				{buffer: 0, byteOffset: 0, byteLength: 36},
				{buffer: 0, byteOffset: 36, byteLength: 12},
				{buffer: 0, byteOffset: 48, byteLength: 48},
				{buffer: 0, byteOffset: 96, byteLength: 8},
				{buffer: 0, byteOffset: 104, byteLength: 32},
				{buffer: 0, byteOffset: 136, byteLength: 24}
			] : Array<Dynamic>),
			accessors: ([
				{
					bufferView: 0,
					componentType: 5126,
					count: 3,
					type: "VEC3"
				},
				{
					bufferView: 1,
					componentType: 5121,
					count: 3,
					type: "VEC4"
				},
				{
					bufferView: 2,
					componentType: 5126,
					count: 3,
					type: "VEC4"
				},
				{
					bufferView: 3,
					componentType: 5126,
					count: 2,
					type: "SCALAR"
				},
				{
					bufferView: 4,
					componentType: 5126,
					count: 2,
					type: "VEC4"
				},
				{
					bufferView: 5,
					componentType: 5126,
					count: 2,
					type: "VEC3"
				}
			] : Array<Dynamic>)
		};
		return haxe.Json.stringify(document);
	}

	// OBJ files: a house naming three libraries (one missing, one broken) whose materials name textures (one missing), its faces before
	// any usemtl, in two groups, a material that isn't defined in any library; a colored triangle; a file that can't be read, and one
	// naming positions it doesn't have.
	static function obj(files:FakeFileSystem, models:Models, pump:Void->Void):Void {
		files.files.set("objs/house.obj",
			Bytes.ofString("mtllib house.mtl missing.mtl broken.mtl\n"
				+ "v 0 0 0\nv 1 0 0\nv 1 1 0\nv 0 1 0\nvt 0 0\nvt 1 0\nvt 1 0.25\nvt 0 1\nvn 0 0 2\n"
				+ "f 1 2 3\n" // before any usemtl
				+ "g a\nusemtl wall\nf 1/1/1 2/2/1 3/3/1 4/4/1\n" // a quad, its corners' normals provided
				+ "g b\nusemtl roof\nf 1/1 2/2 3/3\n" // without normals
				+ "usemtl nowhere\nf 1 3 4\n"));
		files.files.set("objs/house.mtl",
			Bytes.ofString("newmtl wall\nKd 0.5 0.25 1\nd 0.5\nNs 250\nmap_Kd tex/wall.png\nbump gone.png\n"
				+ "map_Ke glow.png\nnewmtl roof\nPr 0.2\nPm 1\nKe 0.5 0.5 0.5\nmap_Kd tex/wall.png\nnorm roof.png\n"));
		files.files.set("objs/broken.mtl", Bytes.ofString("newmtl\n"));
		files.files.set("objs/tex/wall.png", Bytes.ofString("2x2"));
		files.files.set("objs/glow.png", Bytes.ofString("1x1"));
		files.files.set("objs/roof.png", Bytes.ofString("3x3"));
		var house:ModelData = null;
		models.loadObj("objs/house.obj", m -> house = m, e -> throw e);
		pump();
		check(house != null && house.path == "objs/house.obj", "an OBJ file loaded, a missing and a broken library skipped");
		check(house.meshes.length == 4
			&& house.meshMaterialIndices.join(",") == "-1,0,1,2", "a mesh for each group and material, -1 before usemtl");
		check(house.skeleton == null
			&& house.skins.length == 0
			&& house.animations.length == 0
			&& house.meshSkinIndices.join(",") == "-1,-1,-1,-1"
			&& house.meshBoneIndices.join(",") == "-1,-1,-1,-1"
			&& house.meshTransforms[0].m12 == 0
			&& house.meshTransforms[0].m0 == 1,
			"without a skeleton; identity transforms");
		check(house.meshNodeNames.join(",") == ",,," && house.meshNames.join(",") == ",a,b,b",
			'each mesh\'s object\'s and group\'s names: ${house.meshNodeNames}, ${house.meshNames}');
		check(house.nodes.length == 0
			&& house.meshNodeIndices.join(",") == "-1,-1,-1,-1", "an OBJ file without objects doesn't have nodes");
		files.files.set("objs/two.obj", Bytes.ofString("v 0 0 0\nv 1 0 0\nv 0 1 0\nf 1 2 3\no box\ng a\nf 1 2 3\ng b\nf 1 2 3\no lid\nf 1 2 3\n"));
		var two:ModelData = null;
		models.loadObj("objs/two.obj", m -> two = m, e -> throw e);
		pump();
		check([for (n in two.nodes) n.name].join(",") == "box,lid" && two.meshNodeIndices.join(",") == "-1,0,0,1",
			'an OBJ file\'s objects are its nodes: ${two.meshNodeIndices}');
		check(house.meshNodeExtras.length == 4 && house.meshExtras[0].names.length == 0, "an OBJ file's extras: empty");
		var quad = house.meshes[1];
		check(quad.vertexCount == 4 && quad.indices.join(",") == "0,1,2,0,2,3", "a quad: a vertex a corner, two triangles indexing them");
		check(quad.texCoords.join(",") == "0,1,1,1,1,0.75,0,0", "texture coordinates' v flipped to run down the image");
		check(near(quad.normals[2], 1) && near(quad.normals[11], 1), "normals normalized");
		var roof = house.meshes[2];
		check(roof.normals != null && near(roof.normals[2], 1), "normals computed where the file doesn't provide any");
		check(house.meshes[0].texCoords == null && house.meshes[0].colors == null, "texture coordinates and colors null where the file doesn't have any");
		check(house.materials.length == 3 && house.materials[0].name == "wall" && house.materials[2].name == "nowhere", "a material each usemtl name");
		var wall = house.materials[0];
		check(wall.hasPbrMetallicRoughness
			&& wall.baseColorFactor.join(",") == "0.5,0.25,1,0.5"
			&& wall.metallic == 0
			&& near(wall.roughness, 0.5)
			&& wall.metallicRoughnessImageIndex == -1
			&& wall.occlusionImageIndex == -1,
			"Kd and d the base color; metalness and roughness computed");
		check(wall.baseColorImageIndex == 0
			&& wall.normalImageIndex == 1
			&& wall.emissiveImageIndex == 2
			&& wall.emissiveFactor.join(",") == "1,1,1",
			"its textures by index; the emissive color white with a texture and without Ke");
		var r = house.materials[1];
		check(r.baseColorImageIndex == 0
			&& r.metallic == 1
			&& r.roughness == 0.2
			&& r.normalImageIndex == 3
			&& r.emissiveImageIndex == -1
			&& r.emissiveFactor.join(",") == "0.5,0.5,0.5",
			"a texture two materials name is one image; Pr, Pm, norm and Ke");
		var nowhere = house.materials[2];
		check(nowhere.baseColorFactor.join(",") == "1,1,1,1" && nowhere.baseColorImageIndex == -1 && nowhere.normalImageIndex == -1,
			"a name that isn't in any library: every default");
		check(house.images.length == 4
			&& house.images[0].path == "objs/tex/wall.png"
			&& house.images[0].width == 2
			&& house.images[0].encoded.toString() == "2x2"
			&& house.images[0].takeDecoded() != null
			&& house.images[1] == null
			&& house.images[2].width == 1
			&& house.images[3].width == 3,
			"its textures decoded for the GPU with their files' bytes, a missing one null");

		files.files.set("objs/colors.OBJ", Bytes.ofString("v 0 0 0 1 0 0\nv 1 0 0 0 1 0\nv 0 1 0 0 0 1\nf 1 2 3\n"));
		var colored:ModelData = null;
		models.loadObj("objs/colors.OBJ", m -> colored = m, e -> throw e);
		pump();
		check(colored != null
			&& colored.materials.length == 0
			&& colored.meshMaterialIndices.join(",") == "-1"
			&& colored.meshes[0].colors.join(",") == "1,0,0,1,0,1,0,1,0,0,1,1",
			"an .OBJ: positions' colors, alpha 1; without libraries or materials");

		// A Latin-1 library naming a texture whose file name has é (0xE9): located by its name's characters.
		files.files.set("objs/latin.obj", Bytes.ofString("mtllib latin.mtl\nv 0 0 0\nv 1 0 0\nv 0 1 0\nusemtl caf\u00e9\nf 1 2 3\n"));
		var mtl = Bytes.ofString("newmtl caf_\nmap_Kd caf_.png\n");
		mtl.set(10, 0xE9);
		mtl.set(22, 0xE9);
		files.files.set("objs/latin.mtl", mtl);
		files.files.set("objs/caf\u00e9.png", Bytes.ofString("2x2"));
		var latin:ModelData = null;
		models.loadObj("objs/latin.obj", m -> latin = m, e -> throw e);
		pump();
		check(latin != null
			&& latin.materials[0].name == "caf\u00e9"
			&& latin.materials[0].baseColorImageIndex == 0
			&& latin.images[0] == null,
			"a Latin-1 library's texture named with é: the name read, the file missing, as every file system refuses the name");

		files.files.set("objs/bad.obj", Bytes.ofString("v 0 0 0\nf 1 1 x\n"));
		var why = "";
		models.loadObj("objs/bad.obj", _ -> throw "loaded a bad file", message -> why = message);
		pump();
		check(why.indexOf("objs/bad.obj") >= 0 && why.indexOf("Line 2") >= 0, "a file that can't be read fails, by its path and line");
		// An MP3's first bytes named as glTF: not UTF-8, which a browser's Bytes.toString throws a RangeError for.
		files.files.set("objs/noise.gltf", Bytes.ofHex("fffb9064ffffffff"));
		why = "";
		models.loadGltf("objs/noise.gltf", _ -> throw "loaded what isn't glTF", message -> why = message);
		pump();
		check(why.indexOf("objs/noise.gltf") >= 0 && why.indexOf("Not UTF-8") >= 0, "bytes that aren't text fail as a glTF file, by path: " + why);
		files.files.set("objs/missing.obj", Bytes.ofString("v 0 0 0\nf 1 2 3\n"));
		why = "";
		models.loadObj("objs/missing.obj", _ -> throw "loaded a file naming what it lacks", message -> why = message);
		pump();
		check(why.indexOf("objs/missing.obj") >= 0
			&& why.indexOf("2 of its corners") >= 0, "a file naming positions it lacks fails: " + why);
	}

	static function main():Void {
		// One triangle's positions and normals, in a buffer of their own.
		var bin = Bytes.alloc(72);
		var values = [0., 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 1, 0, 0, 1];
		for (i in 0...values.length)
			bin.setFloat(i * 4, values[i]);
		var document:Dynamic = {
			asset: {version: "2.0"},
			scene: 0,
			scenes: [{nodes: [0]}],
			nodes: ([{translation: [10, 0, 0], children: [1]}, {scale: [2, 2, 2], mesh: 0}] : Array<Dynamic>),
			meshes: [
				{
					primitives: [
						({attributes: {POSITION: 0, NORMAL: 1}, material: 0} : Dynamic),
						({attributes: {POSITION: 0}, mode: 1} : Dynamic)
					]
				}
			],
			materials: [{pbrMetallicRoughness: {baseColorTexture: {index: 0}}}],
			textures: [{source: 0}, {source: 1}],
			images: [
				{uri: "wood%5Fgrain.png"},
				{uri: "data:image/png;base64," + haxe.crypto.Base64.encode(Bytes.ofString("junk"))},
				{uri: "data:image/png;base64," + haxe.crypto.Base64.encode(Bytes.ofString("2x2"))}
			],
			buffers: [{uri: "mesh%2Ddata.bin", byteLength: 72}],
			bufferViews: [
				{buffer: 0, byteOffset: 0, byteLength: 36},
				{buffer: 0, byteOffset: 36, byteLength: 36}
			],
			accessors: [
				{
					bufferView: 0,
					componentType: 5126,
					count: 3,
					type: "VEC3"
				},
				{
					bufferView: 1,
					componentType: 5126,
					count: 3,
					type: "VEC3"
				}
			]
		};
		var gltf = haxe.Json.stringify(document);
		var files = new FakeFileSystem();
		files.files.set("models/thing.gltf", Bytes.ofString(gltf));
		files.files.set("models/mesh-data.bin", bin);
		files.files.set("models/wood_grain.png", Bytes.ofString("4x4"));
		files.files.set("broken/thing.gltf", Bytes.ofString(gltf));
		files.files.set("models/rig.gltf", Bytes.ofString(rig()));
		var decoder = new FakeImageDecoder();
		var assets = new Assets([new FileSystemSource(files)]);
		var images = new Images(decoder, assets);
		var models = new Models(assets, images);
		function pump()
			for (_ in 0...10) {
				files.poll();
				assets.poll();
				decoder.poll();
				images.poll();
			}

		var model:ModelData = null;
		models.loadGltf("models/thing.gltf", m -> model = m);
		check(model == null, "not called back during the call");
		pump();
		check(model != null && model.path == "models/thing.gltf", "loaded, with what it names");
		check(model.meshes.length == 1, "the lines primitive omitted");
		var mesh = model.meshes[0];
		check(near(mesh.positions[0], 10) && near(mesh.positions[3], 12) && near(mesh.positions[7], 2), "the nodes' transforms in its positions");
		check(near(mesh.normals[2], 1) && mesh.indices == null && model.meshMaterialIndices.join(",") == "0",
			"its normals retained at unit length; without indices; its material beside it");
		check(model.materials[0].baseColorImageIndex == 0 && model.images.length == 3, "materials name images by index");
		var wood = model.images[0];
		check(wood != null
			&& wood.width == 4
			&& wood.height == 4
			&& wood.path == "models/wood_grain.png"
			&& wood.encoded.toString() == "4x4",
			"the image beside it, its name decoded, decoded for the GPU with its file's bytes");
		var picture = wood.takeDecoded();
		check(picture != null && picture.width == 4 && picture.pixels().length == 64 && picture.pixels().get(0) == 7,
			"its decoded image returned: the decoder's");
		check(wood.takeDecoded() == null, "the decoded image returned once");
		picture.dispose();
		check(model.images[1] == null, "an image that won't decode: null");
		var held = model.images[2];
		check(held != null && held.path == "" && held.encoded.toString() == "2x2" && held.width == 2,
			"an image contained in the file: an empty path, its bytes");
		model.dispose();
		check(held.takeDecoded() == null, "dispose frees what wasn't returned");

		// A loader of the caller's for the images in files of their own.
		var asked:Array<String> = [], ended = 0, given:Array<helix.services.images.EncodedImageData> = [];
		var shared:Null<ModelData> = null;
		models.loadGltf("models/thing.gltf", m -> shared = m, (path, loaded, _) -> {
			asked.push(path);
			return images.loadAsEncoded(path, image -> {
				given.push(image);
				loaded(image);
			}, _ -> {});
		});
		pump();
		check(shared != null && asked[0] == "models/wood_grain.png" && shared.images[0] == given[0], "a loader provides the image in a file of its own");
		check(shared.images[2] != null && shared.images[2].path == "", "and the model's own are decoded as ever");
		shared.dispose();
		var without:Null<ModelData> = null;
		models.loadGltf("models/thing.gltf", m -> without = m, (_, loaded, _) -> {
			loaded(null);
			return () -> ended++;
		});
		pump();
		check(without != null && without.images[0] == null && ended == 0, "a loader leaves an image out, its use of it the model's");
		var stop = models.loadGltf("models/thing.gltf", _ -> throw "an aborted load called back", (path, loaded, _) -> {
			loaded(given[0]);
			return () -> ended++;
		});
		files.poll();
		files.poll();
		stop();
		stop();
		check(ended == 1, 'an aborted load ends its use of the image once ($ended)');

		// A load aborted once its contained images are decoded and delivered, while the image beside it is still to arrive: what it
		// decoded is disposed.
		var disposer = new DisposingDecoder(),
			slowImages = new Images(disposer, assets);
		var slow = new Models(assets, slowImages);
		var abort = slow.loadGltf("models/thing.gltf", _ -> throw "an aborted load called back");
		files.poll();
		files.poll();
		disposer.poll();
		slowImages.poll();
		check(disposer.made == 2 && disposer.disposed == 0, "the contained images decoded and delivered, the file's own still to arrive");
		abort();
		for (_ in 0...5) {
			files.poll();
			disposer.poll();
			slowImages.poll();
		}
		check(disposer.disposed == 2 && disposer.made == 2, 'an aborted load disposes the images it decoded: ${disposer.disposed} of ${disposer.made}');
		check(model.skeleton == null
			&& model.skins.length == 0
			&& model.animations.length == 0
			&& model.meshSkinIndices.join(",") == "-1"
			&& near(model.meshTransforms[0].m12, 10),
			"without a skin: without a skeleton or animations; its node's transform beside it");

		var rigged:ModelData = null;
		models.loadGltf("models/rig.gltf", m -> rigged = m);
		pump();
		var bones = rigged.skeleton.bones;
		check(bones.length == 3 && bones[0].name == "armature" && bones[0].parentIndex == -1 && bones[1].name == "hip" && bones[1].parentIndex == 0
			&& bones[2].name == "knee" && bones[2].parentIndex == 1,
			"the skeleton: its joints and the node above them, parents first");
		var nodes = rigged.nodes;
		check([for (n in nodes) n.name].join(",") == "armature,hip,knee,socket,body,lamp"
			&& [for (n in nodes) n.parentIndex].join(",") == "-1,0,1,2,0,-1",
			"the scene's nodes, parents first, those without a mesh too");
		check([for (n in nodes) n.boneIndex].join(",") == "0,1,2,-1,-1,-1", "each node's bone, -1 for one below a joint that isn't one");
		check(near(nodes[3].rest.position.z, 2) && near(nodes[4].rest.position.x, 7), "each node at rest relative to its parent");
		check(rigged.meshNodeIndices.join(",") == "4", "each mesh's node");
		check(near(bones[0].rest.position.z, 5) && near(bones[2].rest.position.y, 1), "each bone at rest its node's own transform");
		check(rigged.skins.length == 1
			&& rigged.skins[0].boneIndices.join(",") == "2,1", "the skin's joints as the skeleton's bones, in its order");
		var body = rigged.meshes[0];
		check(rigged.meshNodeNames.join(",") == "body" && rigged.meshNames.join(",") == "bodyMesh", "each mesh's node's and mesh's names");
		check(rigged.meshNodeExtras[0].getFloat("speed") == 3
			&& rigged.meshExtras[0].getBool("navmesh"), "each mesh's node's and mesh's extras");
		check(rigged.meshSkinIndices.join(",") == "0"
			&& rigged.meshBoneIndices.join(",") == "-1"
			&& near(body.positions[3], 1)
			&& body.jointIndices.join(",") == "0,1,0,0,1,0,0,0,0,1,0,0"
			&& near(body.weights[0], .5),
			"a skinned mesh: its vertices as the file has them, its joints and weights");
		var placed = rigged.meshTransforms[0];
		check(near(placed.m12, 7) && near(placed.m14, 5), "its node's transform retained beside it, not applied to it");
		var kick = rigged.animations[0];
		check(rigged.animations.length == 1
			&& kick.name == "Kick"
			&& kick.tracks.length == 1
			&& kick.tracks[0].boneIndex == 2
			&& kick.tracks[0].property == Rotation
			&& kick.tracks[0].interpolation == Linear
			&& near(kick.duration, 2),
			"its animation's tracks: a channel moving another node, or weights, omitted");
		check(rigged.findAnimation("Kick") == 0 && rigged.findAnimation("Nope") == -1, "an animation located by name");

		var why = "";
		models.loadGltf("broken/thing.gltf", _ -> throw "loaded without its buffer", message -> why = message);
		pump();
		check(why.indexOf("broken/mesh-data.bin") >= 0, "a missing buffer fails the load, by its path");
		obj(files, models, pump);
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}

// Decodes anything as a 1x1 image at its next poll, counting the images created and disposed.
private class DisposingDecoder implements helix.platform.IImageDecoder {
	public var made = 0;
	public var disposed = 0;

	final pending:Array<Void->Void> = [];

	public function new() {}

	public function decode(encoded:Bytes, decoded:(pixels:Bytes, width:Int, height:Int) -> Void, failed:String->Void):Void
		pending.push(() -> decoded(Bytes.alloc(4), 1, 1));

	public function decodeForGpu(encoded:Bytes, decoded:helix.platform.IDecodedImage->Void, failed:String->Void):Void
		pending.push(() -> {
			made++;
			decoded(new CountedImage(this));
		});

	public function poll():Void {
		var now = pending.copy();
		pending.resize(0);
		for (f in now)
			f();
	}

	public function dispose():Void {}
}

private class CountedImage implements helix.platform.IDecodedImage {
	final decoder:DisposingDecoder;

	public function new(decoder:DisposingDecoder)
		this.decoder = decoder;

	public var width(get, never):Int;

	function get_width():Int
		return 1;

	public var height(get, never):Int;

	function get_height():Int
		return 1;

	public var bitmapHandle(get, never):Int;

	function get_bitmapHandle():Int
		return 0;

	public function pixels():Bytes
		return Bytes.alloc(4);

	public function dispose():Void
		decoder.disposed++;
}
