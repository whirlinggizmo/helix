package helix.gyre;

import helix.formats.gltf.GltfExtras;
import helix.geometry.MeshData;
import helix.services.models.ModelData;
import helix.services.images.EncodedImageData;

/** A model's data's meshes, images and materials, each a resource of its own retained by the data, so the models created with the data
	share them and a part's mesh or material is replaced on one model alone. Registered as the data arrives, and the data's uses end
	with it. A file's material retains its image's resource, not the data, so a material in use elsewhere retains its image after the
	data's release, without a cycle (the data retains the material). When the data is loaded again (a changed asset), the new meshes,
	images and materials replace the old ones in place, by their index, under the same handles, so the models follow; one the new
	data doesn't have any more is released unless another use retains it, and one it adds is registered. */
@:noCompletion
@:allow(helix.gyre)
class ModelParts {
	// The parts of each model's data.
	static final byData = new haxe.ds.ObjectMap<ModelData, ModelParts>();

	// The handle of each mesh, beside it in the data's meshes.
	final meshHandles:Array<ResourceHandle<MeshData>> = [];
	// The handle of each mesh's material, beside it in the data's meshes: the file's material, or the data's default material for a
	// mesh without one.
	final partMaterials:Array<ResourceHandle<Material3d>> = [];
	// The handle of each of the file's materials, by its index in the data's materials.
	final materialHandles:Array<ResourceHandle<Material3d>> = [];
	// The handle of each of the file's images, by its index in the data's images; ResourceHandle.none for an image that couldn't be read.
	final imageHandles:Array<ResourceHandle<EncodedImageData>> = [];
	// The material of the meshes without one, created when the first such mesh is registered; ResourceHandle.none until then.
	var defaultMaterial:ResourceHandle<Material3d> = ResourceHandle.none;
	// Changed each time the data's parts change, so a model created with the data creates its parts again.
	var version = 0;
	// The name of each mesh's node in the file, and of the file's mesh, beside it in the data's meshes (ModelData.meshNodeNames and
	// meshNames).
	final nodeNames:Array<String> = [];
	final meshNames:Array<String> = [];
	// The custom properties of each mesh's node and of the file's mesh, beside it in the data's meshes (ModelData.meshNodeExtras and
	// meshExtras).
	final nodeExtras:Array<GltfExtras> = [];
	final meshExtras:Array<GltfExtras> = [];

	// The shape of each mesh, by its index, shared by the mesh colliders of every model of the data (MeshColliders): created by the first
	// such call. Typed Any, so an application that doesn't create mesh colliders doesn't link them.
	var meshShapes:Null<Array<Any>>;

	function new() {}

	// The parts of a model's data, or null for data that isn't registered.
	static function of(data:Null<ModelData>):Null<ModelParts>
		return data == null ? null : byData.get(data);

	// Registers a model's data's meshes, images and materials as it arrives.
	static function register(resources:Resources, data:ModelData):Void {
		var parts = new ModelParts();
		byData.set(data, parts);
		parts.readNames(data);
		for (image in data.images)
			parts.imageHandles.push(handleFor(resources, image));
		for (i in 0...data.materials.length)
			parts.materialHandles.push(new ResourceHandle(resources.createOwned(parts.material(data, i, null), release)));
		for (i in 0...data.meshes.length) {
			parts.meshHandles.push(new ResourceHandle(resources.createOwned(data.meshes[i], _ -> {})));
			parts.partMaterials.push(parts.materialFor(resources, data, i));
		}
	}

	// Registers the data of a merged model (ModelMerge), with a material of its own for each mesh.
	static function registerMerged(resources:Resources, data:ModelData, materials:Array<Material3d>):Void {
		var parts = new ModelParts();
		byData.set(data, parts);
		parts.readNames(data);
		for (i in 0...data.meshes.length) {
			parts.meshHandles.push(new ResourceHandle(resources.createOwned(data.meshes[i], _ -> {})));
			var handle:ResourceHandle<Material3d> = new ResourceHandle(resources.createOwned(materials[i], release));
			parts.materialHandles.push(handle);
			parts.partMaterials.push(handle);
		}
	}

	// The data's parts released, as the data is: the data's use of each mesh, image and material ends. False for data that isn't
	// registered, which disposes its images itself.
	static function unregister(resources:Resources, data:ModelData):Bool {
		var parts = byData.get(data);
		if (parts == null)
			return false;
		byData.remove(data);
		parts.endUses(resources);
		return true;
	}

	// The new data loaded for a handle replaces the old data's parts in place: each mesh, image and material by index under its
	// handle, the replace listeners called. Called before the old data is released.
	static function replace(resources:Resources, old:Null<ModelData>, data:ModelData):Void {
		var parts = old != null ? byData.get(old) : null;
		if (parts == null) {
			register(resources, data);
			return;
		}
		byData.remove(old);
		byData.set(data, parts);
		// The images: each replaced under its handle, before the materials refer to them.
		for (i in 0...data.images.length) {
			var image = data.images[i];
			var handle:ResourceHandle<EncodedImageData> = i < parts.imageHandles.length ? parts.imageHandles[i] : ResourceHandle.none;
			// An image of the file's own replaces another. A shared one is another resource, or the same with one more use, which the data had.
			if (handle != ResourceHandle.none && handle.resource.path == "" && image != null && image.path == "")
				resources.replaceCreated(handle.toInt(), image);
			else {
				var next = handleFor(resources, image);
				if (i < parts.imageHandles.length)
					parts.imageHandles[i] = next;
				else
					parts.imageHandles.push(next);
				resources.endUse(handle);
			}
		}
		while (parts.imageHandles.length > data.images.length)
			resources.endUse(parts.imageHandles.pop());
		// The file's materials: changed in place, so a material's handle and the models using it remain.
		for (i in 0...data.materials.length)
			if (i < parts.materialHandles.length)
				parts.material(data, i, parts.materialHandles[i].resource);
			else
				parts.materialHandles.push(new ResourceHandle(resources.createOwned(parts.material(data, i, null), release)));
		while (parts.materialHandles.length > data.materials.length)
			resources.endUse(parts.materialHandles.pop());
		// The meshes: each replaced under its handle.
		for (i in 0...data.meshes.length)
			if (i < parts.meshHandles.length)
				resources.replaceCreated(parts.meshHandles[i].toInt(), data.meshes[i]);
			else
				parts.meshHandles.push(new ResourceHandle(resources.createOwned(data.meshes[i], _ -> {})));
		while (parts.meshHandles.length > data.meshes.length)
			resources.endUse(parts.meshHandles.pop());
		parts.readNames(data);
		parts.partMaterials.resize(0);
		for (i in 0...data.meshes.length)
			parts.partMaterials.push(parts.materialFor(resources, data, i));
		parts.version++;
	}

	// The names and custom properties of the data's meshes.
	function readNames(data:ModelData):Void {
		nodeNames.resize(0);
		meshNames.resize(0);
		nodeExtras.resize(0);
		meshExtras.resize(0);
		for (i in 0...data.meshes.length) {
			nodeNames.push(data.meshNodeNames[i]);
			meshNames.push(data.meshNames[i]);
			nodeExtras.push(data.meshNodeExtras[i]);
			meshExtras.push(data.meshExtras[i]);
		}
	}

	// The name of a part, by its index: its node's, or its mesh's when its node doesn't have one.
	function partName(index:Int):String
		return index >= nodeNames.length ? "" : nodeNames[index] != "" ? nodeNames[index] : meshNames[index];

	// The custom properties of a part, by its index: its node's, or its mesh's when its node doesn't have any.
	function partExtras(index:Int):GltfExtras
		return index >= nodeExtras.length ? GltfExtras.empty : nodeExtras[index].names.length > 0 ? nodeExtras[index] : meshExtras[index];

	// Whether a part is marked by a name's ending or a property (Model3d's marks): an ending on its node's or mesh's name, or a property
	// of its node's, or of its mesh's when its node doesn't have the property, of the value it marks with.
	static function isMarked(nodeName:String, meshName:String, node:GltfExtras, mesh:GltfExtras, suffix:String, property:String, value:Bool):Bool {
		if (StringTools.endsWith(nodeName, suffix) || StringTools.endsWith(meshName, suffix))
			return true;
		var extras = node.hasProperty(property) ? node : mesh;
		return extras.hasProperty(property) && extras.getBool(property, !value) == value;
	}

	function marked(index:Int, suffix:String, property:String, value:Bool):Bool
		return index < nodeNames.length
			&& isMarked(nodeNames[index], meshNames[index], nodeExtras[index], meshExtras[index], suffix, property, value);

	// Whether a part has a mesh collider when its model's parts are marked: -col, -colonly or collider: true.
	function isCollider(index:Int):Bool
		return marked(index, "-col", "collider", true) || marked(index, "-colonly", "collider", true);

	// Whether any mesh of the data is marked as a collider, so only the marked meshes have colliders.
	function anyCollider():Bool {
		for (i in 0...meshHandles.length)
			if (isCollider(i))
				return true;
		return false;
	}

	// Whether a part is a nav mesh: -navmesh or navmesh: true.
	function isNavMesh(index:Int):Bool
		return marked(index, "-navmesh", "navmesh", true);

	// Whether a part is drawn: not when it's -hidden, -colonly, a nav mesh or visible: false.
	function isDrawn(index:Int):Bool
		return !marked(index, "-hidden", "visible", false) && !marked(index, "-colonly", "visible", false) && !isNavMesh(index);

	// Leaves out of a model's data, as it arrives, the meshes marked -noimp or import: false, with what lies beside them.
	static function leaveOutUnimported(data:ModelData):Void {
		var i = data.meshes.length;
		while (i-- > 0)
			if (isMarked(data.meshNodeNames[i], data.meshNames[i], data.meshNodeExtras[i], data.meshExtras[i], "-noimp", "import", false)) {
				data.meshes.splice(i, 1);
				data.meshMaterialIndices.splice(i, 1);
				data.meshSkinIndices.splice(i, 1);
				data.meshBoneIndices.splice(i, 1);
				data.meshTransforms.splice(i, 1);
				data.meshNodeIndices.splice(i, 1);
				data.meshNodeNames.splice(i, 1);
				data.meshNames.splice(i, 1);
				data.meshNodeExtras.splice(i, 1);
				data.meshExtras.splice(i, 1);
			}
	}

	// A file's material written from the data: into an existing material (the data loaded again), or a new one.
	function material(data:ModelData, index:Int, into:Null<Material3d>):Material3d {
		var m = data.materials[index];
		var material = into != null ? into : new Material3d();
		var f = m.baseColorFactor;
		// The file's factors are linear, as glTF's are, and a material's colors sRGB: the color channels encoded, the alpha as it is.
		material.color = channel(f[3]) << 24 | encoded(f[0]) << 16 | encoded(f[1]) << 8 | encoded(f[2]);
		material.metallic = m.metallic;
		material.roughness = m.roughness;
		var e = m.emissiveFactor;
		material.emissive = 0xff000000 | encoded(e[0]) << 16 | encoded(e[1]) << 8 | encoded(e[2]);
		material.emissiveIntensity = m.emissiveStrength;
		material.lit = !m.unlit;
		material.extras = m.extras;
		var index = m.baseColorImageIndex;
		material.fileImageHandle = imageOf(index);
		material.fileImageFailed = material.fileImageHandle == ResourceHandle.none && index >= 0;
		material.fileMetallicRoughnessHandle = imageOf(m.metallicRoughnessImageIndex);
		material.fileNormalHandle = imageOf(m.normalImageIndex);
		material.normalScale = m.normalScale;
		material.fileOcclusionHandle = imageOf(m.occlusionImageIndex);
		material.occlusionStrength = m.occlusionStrength;
		material.fileEmissiveHandle = imageOf(m.emissiveImageIndex);
		// Without its image, the factor alone would light the whole surface.
		if (m.emissiveImageIndex >= 0 && material.fileEmissiveHandle == ResourceHandle.none)
			material.emissive = 0xff000000;
		return material;
	}

	// The handle of the file's image, by its index, or ResourceHandle.none for one the file doesn't have or that couldn't be read.
	function imageOf(index:Int):ResourceHandle<EncodedImageData>
		return index >= 0 && index < imageHandles.length ? imageHandles[index] : ResourceHandle.none;

	// The material of a mesh: the file's, or the data's default for a mesh without one.
	function materialFor(resources:Resources, data:ModelData, mesh:Int):ResourceHandle<Material3d> {
		var index = data.meshMaterialIndices[mesh];
		if (index >= 0 && index < materialHandles.length)
			return materialHandles[index];
		if (defaultMaterial == ResourceHandle.none)
			defaultMaterial = new ResourceHandle(resources.createOwned(new Material3d(), release));
		return defaultMaterial;
	}

	// The data's use of each mesh, material and image ended.
	function endUses(resources:Resources):Void {
		for (handle in meshHandles)
			resources.endUse(handle);
		for (handle in materialHandles)
			resources.endUse(handle);
		for (handle in imageHandles)
			resources.endUse(handle);
		if (defaultMaterial != ResourceHandle.none)
			resources.endUse(defaultMaterial);
		meshHandles.resize(0);
		materialHandles.resize(0);
		imageHandles.resize(0);
		partMaterials.resize(0);
		version++;
	}

	// A material released: its uses of its texture and its image ended.
	static function release(material:Any):Void
		(material : Material3d).release();

	// A file's image registered as a resource the data retains, its decoded image disposed with it; ResourceHandle.none for an image
	// that couldn't be read.
	static function handleFor(resources:Resources, image:Null<EncodedImageData>):ResourceHandle<EncodedImageData> {
		if (image == null)
			return ResourceHandle.none;
		// One in a file of its own is shared, its use begun as the model's load requested it (ModelImages).
		var shared = resources.modelImages.handleOf(image);
		return shared != ResourceHandle.none ? shared : new ResourceHandle(resources.createOwned(image, i -> (i : EncodedImageData).dispose()));
	}

	// Data that isn't used as it arrives: its images' uses ended, or the images disposed.
	static function discard(resources:Resources, data:ModelData):Void
		for (image in data.images) {
			var handle = handleFor(resources, image);
			resources.endUse(handle);
		}

	// A linear factor of 0 to 1 encoded to sRGB, as a channel of 0 to 255.
	static function encoded(value:Float):Int
		return channel(value <= 0.0031308 ? value * 12.92 : 1.055 * Math.pow(value, 1 / 2.4) - 0.055);

	// A factor of 0 to 1 as a channel of 0 to 255.
	static function channel(value:Float):Int {
		var c = Math.round(value * 255);
		return c < 0 ? 0 : c > 255 ? 255 : c;
	}
}
