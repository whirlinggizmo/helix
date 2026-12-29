package helix.services.models;

import helix.services.images.EncodedImageData;
import haxe.io.Bytes;
import helix.formats.gltf.GltfExtras;
import helix.formats.gltf.GltfFile;
import helix.formats.gltf.GltfMaterial;
import helix.formats.obj.MtlFile;
import helix.formats.obj.MtlMaterial;
import helix.formats.obj.ObjFile;
import helix.geometry.Animation3d;
import helix.geometry.AnimationProperty3d;
import helix.geometry.AnimationTrack3d;
import helix.geometry.Bone3d;
import helix.geometry.KeyInterpolation;
import helix.geometry.MeshData;
import helix.geometry.Skeleton3d;
import helix.geometry.Skin3d;
import helix.math.Transform3d;
import helix.log.Log;
import helix.math.Matrix4;
import helix.services.assets.Assets;
import helix.services.images.Images;

/** Provides 3D models by path: a glTF 2.0 file (.gltf or .glb) or a Wavefront OBJ file (.obj) read through the assets, with the files it
	names (a glTF file's buffers and images, an OBJ file's material libraries and their textures) included and its images decoded for
	the GPU, as one `ModelData`. `loadGltf` and `loadObj` each read one format, so an application includes only the reader it calls. An
	application that receives a name as it executes chooses between them itself.

	The file is read by helix-formats' `GltfFile`. Each node of its scene applies its transform, and its parents', to its meshes'
	positions, normals and tangents (`MeshData.transform`), so a model's meshes are drawn as they are; a skinned mesh's vertices stay as
	the file stores them, its skin's matrices placing it. Its skins become a skeleton (`ModelData.skeleton`), and its animations of that
	skeleton's bones `Animation3d`s. Only triangles are read; morph targets aren't yet.

	An OBJ file is read by helix-formats' `ObjFile`, and the .mtl files it names by `MtlFile`: a file whose corners name a position,
	texture coordinate or normal it doesn't have fails, and a library that can't be read is logged and skipped, its materials' names
	then standing for materials with every value its default. Its faces become a mesh for each object,
	group and material (`ObjFile.computeParts`), each corner that differs a vertex of its own, its texture coordinates' v turned to run
	down the image as glTF's do, and its normals normalized, or computed from the triangles where the file doesn't have one for some
	of its corners. Its materials are returned as `GltfMaterial`s (`ModelData.materials` states how), and the textures they name decoded.
	It doesn't have a skeleton or animations.

	Each image, contained in the model's file or in a file of its own, is decoded through `Images.decodeForGpu`, so in a page the
	application never stores its pixels: an `EncodedImageData` contains the decoded image for what uploads it, and the image file's bytes
	for decoding it again.

	Its results arrive as the assets and images it reads through are polled.

	```haxe
	var models = new Models(assets, images);
	models.loadGltf("trophy.glb", model -> trophy = model);
	``` */
class Models {
	final assets:Assets;
	final images:Images;

	/** Creates the models over the assets they are located in and the images that decode theirs.

		@param assets  The assets the files are read through.
		@param images  The images a model's are decoded by (`Images.decodeForGpu`). */
	public function new(assets:Assets, images:Images) {
		this.assets = assets;
		this.images = images;
	}

	/** Loads a glTF 2.0 model (.gltf or .glb), the files it names and its images.

		One of `loaded` or `failed` is called once, at a later poll, never during this call. A buffer the file names that can't be read
		fails the load; an image that can't be read or decoded is null in the model, and logged. A load that fails or is aborted disposes
		the images it decoded.
		@param path  The file, as the assets name it.
		@param loaded  Receives the model.
		@param failed  Optional. Receives why it couldn't be loaded. When omitted, the failure is logged.
		@param imageLoader  Optional. Loads each image that is in a file of its own. When omitted, `Images.loadAsEncoded` does, and the image is the
			model's alone.
		@return  A function that aborts the load; the callbacks aren't called after it, and once one was, it doesn't do anything. */
	public function loadGltf(path:String, loaded:ModelData->Void, ?failed:String->Void, ?imageLoader:ModelImageLoader):Void->Void {
		var load = imageLoader == null ? images.loadAsEncoded : imageLoader;
		var aborted = false, finished = false, aborts:Array<Void->Void> = [];
		var decoded:Array<Null<EncodedImageData>> = [];
		function fail(message:String):Void {
			if (aborted || finished)
				return;
			finished = true;
			for (abort in aborts)
				abort();
			disposeAll(decoded, imageLoader != null);
			if (failed != null)
				failed(message);
			else
				Log.warn(message, "models");
		}
		aborts.push(assets.read(path, bytes -> {
			if (aborted)
				return;
			var file = try GltfFile.read(bytes, path) catch (e:String) {
				fail('$path: $e');
				return;
			}
			// What remains to arrive: each buffer the file names, then each image once the buffers are in.
			var left = 1;
			function done():Void {
				if (--left > 0 || aborted || finished)
					return;
				var found = try contents(file, path) catch (e:String) {
					fail('$path: $e');
					return;
				}
				finished = true;
				loaded(new ModelData(path, found.meshes, found.materials, found.skins, found.bones, found.transforms, found.nodeIndices, found.nodeNames,
					found.meshNames, found.nodeExtras, found.meshExtras, found.nodes, found.skeleton, found.madeSkins, found.animations, file.materials,
					decoded));
			}
			function decode():Void {
				var list = file.images;
				decoded.resize(list.length);
				for (i in 0...list.length) {
					var image = list[i];
					left++;
					var answer = (result:Null<EncodedImageData>) -> {
						decoded[i] = result;
						done();
					}, missing = (message:String) -> {
						Log.warn(message, "models");
						done();
					};
					if (image.encoded != null)
						aborts.push(images.decodeForGpu(image.encoded, result -> answer(new EncodedImageData("", image.encoded, result)),
							message -> missing('$path: image $i: $message')));
					else if (image.path != null)
						aborts.push(load(image.path, answer, missing));
					else
						done();
				}
				done();
			}
			var buffers = file.missingBuffers;
			if (buffers.length == 0) {
				decode();
				return;
			}
			var waiting = buffers.length;
			for (buffer in buffers)
				aborts.push(assets.read(buffer.path, (bytes:Bytes) -> {
					if (aborted || finished)
						return;
					try
						file.setBuffer(buffer.bufferIndex, bytes)
					catch (e:String) {
						fail('${buffer.path}: $e');
						return;
					}
					if (--waiting == 0)
						decode();
				}, fail));
		}, fail));
		return () -> {
			// What was delivered isn't touched: an abort after the result doesn't do anything.
			if (aborted || finished)
				return;
			aborted = true;
			for (abort in aborts)
				abort();
			disposeAll(decoded, imageLoader != null);
		};
	}

	/** Loads a Wavefront OBJ model, the material libraries it names and their textures.

		The file is read first, then each library it names (one that can't be read logged and skipped), then each texture its materials
		name, decoded (one that can't be, null in the model and logged). One of `loaded` or `failed` is called once, at a later poll, never
		during this call. A load that fails or is aborted disposes the images it decoded.
		@param path  The file, as the assets name it.
		@param loaded  Receives the model.
		@param failed  Optional. Receives why it couldn't be loaded. When omitted, the failure is logged.
		@param imageLoader  Optional. Loads each image that is in a file of its own. When omitted, `Images.loadAsEncoded` does, and the image is the
			model's alone.
		@return  A function that aborts the load; the callbacks aren't called after it, and once one was, it doesn't do anything. */
	public function loadObj(path:String, loaded:ModelData->Void, ?failed:String->Void, ?imageLoader:ModelImageLoader):Void->Void {
		var load = imageLoader == null ? images.loadAsEncoded : imageLoader;
		var aborted = false, finished = false, aborts:Array<Void->Void> = [];
		var decoded:Array<Null<EncodedImageData>> = [];
		function fail(message:String):Void {
			if (aborted || finished)
				return;
			finished = true;
			for (abort in aborts)
				abort();
			disposeAll(decoded, imageLoader != null);
			if (failed != null)
				failed(message);
			else
				Log.warn(message, "models");
		}
		aborts.push(assets.read(path, bytes -> {
			if (aborted)
				return;
			var file = try ObjFile.read(bytes, path) catch (e:String) {
				fail('$path: $e');
				return;
			}
			if (file.missingIndexCount > 0) {
				fail('$path: ${file.missingIndexCount} of its corners name a position, texture coordinate or normal the file doesn\'t have');
				return;
			}
			var paths = file.materialLibraryPaths,
				libraries:Array<Null<MtlFile>> = [for (_ in paths) null],
				left = paths.length + 1;
			function textures():Void {
				var materials = file.computeMaterials(MtlFile.combine([for (l in libraries) if (l != null) l]));
				var imagePaths:Array<String> = [];
				function image(texture:Null<String>):Int {
					if (texture == null)
						return -1;
					var i = imagePaths.indexOf(texture);
					if (i < 0) {
						i = imagePaths.length;
						imagePaths.push(texture);
					}
					return i;
				}
				var made = [for (m in materials) material(m, image)];
				var waiting = imagePaths.length + 1;
				function done():Void {
					if (--waiting > 0 || aborted || finished)
						return;
					finished = true;
					var meshes = [], indices = [], nodeNames = [], meshNames = [], nodeIndices = [], nodes = [];
					var nodeOf = new Map<String, Int>();
					for (part in file.computeParts(true)) {
						meshes.push(objMesh(file, part.cornerIndices));
						indices.push(part.materialIndex);
						if (part.objectName != "" && !nodeOf.exists(part.objectName)) {
							nodeOf.set(part.objectName, nodes.length);
							nodes.push(new ModelNode(part.objectName, -1, -1, new Transform3d()));
						}
						nodeIndices.push(part.objectName == "" ? -1 : nodeOf.get(part.objectName));
						nodeNames.push(part.objectName);
						meshNames.push(part.groupName);
					}
					loaded(new ModelData(path, meshes, indices, [for (_ in meshes) -1], [for (_ in meshes) -1], [for (_ in meshes) new Matrix4()],
						nodeIndices, nodeNames, meshNames, [for (_ in meshes) GltfExtras.empty], [for (_ in meshes) GltfExtras.empty], nodes, null, [], [],
						made, decoded));
				}
				decoded.resize(imagePaths.length);
				for (i => texture in imagePaths)
					aborts.push(load(texture, image -> {
						decoded[i] = image;
						done();
					}, message -> {
						Log.warn(message, "models");
						done();
					}));
				done();
			}
			function library():Void
				if (--left == 0 && !aborted && !finished)
					textures();
			for (i => libraryPath in paths)
				aborts.push(assets.read(libraryPath, (bytes:Bytes) -> {
					libraries[i] = try MtlFile.read(bytes, libraryPath) catch (e:String) {
						Log.warn('$libraryPath: $e', "models");
						null;
					}
					library();
				}, message -> {
					Log.warn('$path: material library $message', "models");
					library();
				}));
			library();
		}, fail));
		return () -> {
			// What was delivered isn't touched: an abort after the result doesn't do anything.
			if (aborted || finished)
				return;
			aborted = true;
			for (abort in aborts)
				abort();
			disposeAll(decoded, imageLoader != null);
		};
	}

	// Frees the decoded images of a load that won't deliver them, but for those in files of their own when a loader of the caller's has
	// them.
	static function disposeAll(decoded:Array<Null<EncodedImageData>>, loaders:Bool):Void {
		for (image in decoded)
			if (image != null && !(loaders && image.path != ""))
				image.dispose();
	}

	// An MTL material as glTF's: its diffuse color and opacity the base color, its diffuse texture the base color image, its computed
	// metalness and roughness, its normal map, and its emissive color and texture (the color white when a texture is named without one).
	// The constructor is helix-formats' own; the models are where an OBJ material is converted to one.

	@:access(helix.formats.gltf.GltfMaterial)
	static function material(m:MtlMaterial, image:Null<String>->Int):GltfMaterial {
		var base = image(m.diffuseTexturePath),
			normal = image(m.computeNormalTexturePath()),
			emissive = image(m.emissionTexturePath);
		var color = m.computeEmission(), diffuse = m.computeDiffuse();
		var emission = [color[0], color[1], color[2]];
		if (emissive >= 0 && emission[0] == 0 && emission[1] == 0 && emission[2] == 0)
			emission = [1, 1, 1];
		return new GltfMaterial(m.name, true, [diffuse[0], diffuse[1], diffuse[2], m.computeOpacity()], base, m.computeMetalness(), m.computeRoughness(), -1,
			normal, 1, -1, 1, emission, 1, emissive, false, "OPAQUE", 0.5, GltfExtras.empty);
	}

	// A part's triangles as a mesh: a vertex for each corner whose position, texture coordinate and normal differ, the triangles indexing
	// them; v turned to run down the image; normals normalized, or computed when a corner doesn't have one; colors from the
	// positions'.
	static function objMesh(file:ObjFile, corners:haxe.ds.ReadOnlyArray<Int>):MeshData {
		var mesh = new MeshData();
		var positions = [], texCoords = [], normals = [], colors = [], indices = [];
		var made = new Map<String, Int>(),
			anyTexCoords = false,
			allNormals = true;
		for (c in corners) {
			var p = file.cornerPositionIndices[c],
				t = file.cornerTexCoordIndices[c],
				n = file.cornerNormalIndices[c];
			var key = '$p/$t/$n';
			var index = made.get(key);
			if (index == null) {
				index = Std.int(positions.length / 3);
				made.set(key, index);
				for (k in 0...3)
					positions.push(file.positions[p * 3 + k]);
				if (t >= 0) {
					anyTexCoords = true;
					texCoords.push(file.texCoords[t * 2]);
					texCoords.push(1 - file.texCoords[t * 2 + 1]);
				} else {
					texCoords.push(0);
					texCoords.push(0);
				}
				if (n >= 0) {
					var x = file.normals[n * 3],
						y = file.normals[n * 3 + 1],
						z = file.normals[n * 3 + 2];
					var length = Math.sqrt(x * x + y * y + z * z);
					if (length > 0) {
						x /= length;
						y /= length;
						z /= length;
					}
					normals.push(x);
					normals.push(y);
					normals.push(z);
				} else
					allNormals = false;
				if (file.colors != null) {
					for (k in 0...3)
						colors.push(file.colors[p * 3 + k]);
					colors.push(1);
				}
			}
			indices.push(index);
		}
		mesh.positions = positions;
		mesh.indices = indices;
		mesh.texCoords = anyTexCoords ? texCoords : null;
		mesh.colors = file.colors != null ? colors : null;
		mesh.normals = allNormals ? normals : mesh.computeNormals();
		return mesh;
	}

	// What a model has: the scene's meshes, each node's transform, after its parents', in its positions, normals and tangents (a
	// mirroring one turning its triangles round, as glTF has it), a skinned mesh's remaining unchanged; triangles alone; each one's
	// material, skin, bone, node's transform, node, node's and mesh's names and extras; the scene's nodes; and the skeleton, its skins and
	// its animations.
	static function contents(file:GltfFile, path:String) {
		var meshes = [], materials = [], skins = [], meshBones = [], transforms = [], nodeIndices = [], nodeNames = [], meshNames = [], nodeExtras = [],
			meshExtras = [], madeNodes = [], all = file.meshes, nodes = file.nodes;
		// The skeleton: every joint and the nodes above it, parents first, in the scene's order.
		var fileSkins = file.skins,
			wanted = new Map<Int, Bool>(),
			parents = new Map<Int, Int>();
		for (i => node in nodes)
			for (child in node.childIndices)
				parents.set(child, i);
		for (skin in fileSkins)
			for (joint in skin.jointIndices) {
				var n:Null<Int> = joint;
				while (n != null && !wanted.exists(n)) {
					wanted.set(n, true);
					n = parents.get(n);
				}
			}
		var bones = [], boneOf = new Map<Int, Int>();
		function visit(index:Int, parent:Matrix4, bone:Int, above:Int):Void {
			var node = nodes[index];
			var world = Matrix4.compose(node.transform, parent);
			if (wanted.exists(index)) {
				boneOf.set(index, bones.length);
				bones.push(new Bone3d(node.name, bone, new Transform3d().copyFrom(node.local)));
				bone = bones.length - 1;
			}
			var made = madeNodes.length;
			madeNodes.push(new ModelNode(node.name, above, boneOf.exists(index) ? bone : -1, new Transform3d().copyFrom(node.local)));
			if (node.meshIndex >= 0)
				for (primitive in all[node.meshIndex].primitives)
					if (primitive.mode == 4) {
						var mesh = new MeshData();
						mesh.positions = primitive.positions;
						mesh.normals = primitive.normals;
						mesh.tangents = primitive.tangents;
						mesh.texCoords = primitive.texCoords;
						mesh.colors = primitive.colors;
						mesh.indices = primitive.indices;
						var skinned = node.skinIndex >= 0 && node.skinIndex < fileSkins.length && primitive.jointIndices != null && primitive.weights != null;
						if (skinned) {
							mesh.jointIndices = primitive.jointIndices;
							mesh.weights = primitive.weights;
						}
						meshes.push(skinned ? mesh : mesh.transform(world));
						materials.push(primitive.materialIndex);
						skins.push(skinned ? node.skinIndex : -1);
						meshBones.push(skinned ? -1 : bone);
						transforms.push(world);
						nodeIndices.push(made);
						nodeNames.push(node.name);
						meshNames.push(all[node.meshIndex].name);
						nodeExtras.push(node.extras);
						meshExtras.push(all[node.meshIndex].extras);
					}
			for (child in node.childIndices)
				visit(child, world, bone, made);
		}
		for (root in file.sceneNodeIndices)
			visit(root, new Matrix4(), -1, -1);
		var skeleton = bones.length > 0 ? new Skeleton3d(bones) : null;
		var madeSkins = [
			for (skin in fileSkins)
				new Skin3d(skin.name, [for (joint in skin.jointIndices) boneOf.exists(joint) ? boneOf.get(joint) : 0], skin.inverseBindMatrices)
		];
		var animations = [];
		if (skeleton != null)
			for (animation in file.animations) {
				var tracks = [];
				for (channel in animation.channels) {
					var property:Null<AnimationProperty3d> = switch channel.path {
						case "translation": Translation;
						case "rotation": Rotation;
						case "scale": Scale;
						case _: null;
					}
					if (property == null
						|| !boneOf.exists(channel.nodeIndex)
						|| channel.samplerIndex < 0
						|| channel.samplerIndex >= animation.samplers.length)
						continue;
					var sampler = animation.samplers[channel.samplerIndex];
					var interpolation:KeyInterpolation = switch sampler.interpolation {
						case "STEP": Step;
						case "CUBICSPLINE": CubicSpline;
						case _: Linear;
					}
					tracks.push(new AnimationTrack3d(boneOf.get(channel.nodeIndex), property, interpolation, sampler.input, sampler.output));
				}
				animations.push(new Animation3d(animation.name, tracks));
			}
		return {
			meshes: meshes,
			materials: materials,
			skins: skins,
			bones: meshBones,
			transforms: transforms,
			nodeIndices: nodeIndices,
			nodeNames: nodeNames,
			meshNames: meshNames,
			nodeExtras: nodeExtras,
			meshExtras: meshExtras,
			nodes: madeNodes,
			skeleton: skeleton,
			madeSkins: madeSkins,
			animations: animations
		};
	}
}
