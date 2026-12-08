package helix.gyre;

import helix.geometry.Mesh3d;
import helix.services.models.ModelData;

/** A model's data's meshes and materials, each a resource of its own retained by the data, so the models created with the data share
	them and a part's mesh or material is replaced on one model alone. Registered as the data arrives, released with it. When the data
	is loaded again (a changed asset), the new meshes and materials replace the old ones in place, by their index, under the same
	handles, so the models follow; a mesh or material the new data doesn't have any more is released, and one it adds is registered. */
@:noCompletion
@:allow(helix.gyre)
class ModelParts {
	// The parts of each model's data.
	static final byData = new haxe.ds.ObjectMap<ModelData, ModelParts>();
	// The data of each file's material, for a copy of it that retains the data (Material3d.copy).
	static final dataOfMaterial = new haxe.ds.ObjectMap<Material3d, Int>();

	// The data's handle.
	final dataHandle:Int;
	// The handle of each mesh, beside it in the data's meshes.
	final meshHandles:Array<ResourceHandle<Mesh3d>> = [];
	// The handle of each mesh's material, beside it in the data's meshes: the file's material, or the data's default material for a
	// mesh without one.
	final partMaterials:Array<ResourceHandle<Material3d>> = [];
	// The handle of each of the file's materials, by its index in the data's materials.
	final materialHandles:Array<ResourceHandle<Material3d>> = [];
	// The material of the meshes without one, created when the first such mesh is registered; ResourceHandle.none until then.
	var defaultMaterial:ResourceHandle<Material3d> = ResourceHandle.none;
	// Changed each time the data's parts change, so a model created with the data creates its parts again.
	var version = 0;

	function new(dataHandle:Int) {
		this.dataHandle = dataHandle;
	}

	// The parts of a model's data, or null for data that isn't registered.
	static function of(data:Null<ModelData>):Null<ModelParts>
		return data == null ? null : byData.get(data);

	// The handle of the data whose material this is, for a copy that retains it; ResourceHandle.none for a material that isn't a file's.
	static function ownerOf(material:Material3d):ResourceHandle<ModelData> {
		var handle = dataOfMaterial.get(material);
		return handle == null ? ResourceHandle.none : new ResourceHandle(handle);
	}

	// Registers a model's data's meshes and materials as it arrives, its handle already allocated.
	static function register(resources:Resources, dataHandle:Int, data:ModelData):Void {
		var parts = new ModelParts(dataHandle);
		byData.set(data, parts);
		for (i in 0...data.materials.length)
			parts.materialHandles.push(new ResourceHandle(resources.createOwned(parts.material(data, i, null), m -> release(m))));
		for (i in 0...data.meshes.length) {
			parts.meshHandles.push(new ResourceHandle(resources.createOwned(data.meshes[i], _ -> {})));
			parts.partMaterials.push(parts.materialFor(resources, data, i));
		}
	}

	// The data's parts released, as the data is: the data's use of each mesh and material ends.
	static function unregister(resources:Resources, data:ModelData):Void {
		var parts = byData.get(data);
		if (parts == null)
			return;
		byData.remove(data);
		parts.endUses(resources);
	}

	// The new data loaded for a handle replaces the old data's parts in place: each mesh and material by index under its handle, the
	// meshes' replace listeners called. Called before the old data is released.
	static function replace(resources:Resources, dataHandle:Int, old:Null<ModelData>, data:ModelData):Void {
		var parts = old != null ? byData.get(old) : null;
		if (parts == null) {
			register(resources, dataHandle, data);
			return;
		}
		byData.remove(old);
		byData.set(data, parts);
		// The file's materials: changed in place, so a material's handle and the models using it remain.
		for (i in 0...data.materials.length)
			if (i < parts.materialHandles.length)
				parts.material(data, i, parts.materialHandles[i].resource);
			else
				parts.materialHandles.push(new ResourceHandle(resources.createOwned(parts.material(data, i, null), m -> release(m))));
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
		parts.partMaterials.resize(0);
		for (i in 0...data.meshes.length)
			parts.partMaterials.push(parts.materialFor(resources, data, i));
		parts.version++;
	}

	// A file's material written from the data: into an existing material (the data loaded again), or a new one.
	function material(data:ModelData, index:Int, into:Null<Material3d>):Material3d {
		var m = data.materials[index];
		var material = into != null ? into : new Material3d();
		var f = m.baseColorFactor;
		material.color = channel(f[3]) << 24 | channel(f[0]) << 16 | channel(f[1]) << 8 | channel(f[2]);
		material.metallic = m.metallic;
		material.roughness = m.roughness;
		var e = m.emissiveFactor;
		material.emissive = 0xff000000 | channel(e[0]) << 16 | channel(e[1]) << 8 | channel(e[2]);
		material.lit = !m.unlit;
		var image = m.baseColorImageIndex >= 0 && m.baseColorImageIndex < data.images.length ? data.images[m.baseColorImageIndex] : null;
		material.fileImage = image;
		material.fileImageFailed = image == null && m.baseColorImageIndex >= 0;
		dataOfMaterial.set(material, dataHandle);
		return material;
	}

	// The material of a mesh: the file's, or the data's default for a mesh without one.
	function materialFor(resources:Resources, data:ModelData, mesh:Int):ResourceHandle<Material3d> {
		var index = data.meshMaterialIndices[mesh];
		if (index >= 0 && index < materialHandles.length)
			return materialHandles[index];
		if (defaultMaterial == ResourceHandle.none)
			defaultMaterial = new ResourceHandle(resources.createOwned(new Material3d(), m -> release(m)));
		return defaultMaterial;
	}

	// The data's use of each mesh and material ended.
	function endUses(resources:Resources):Void {
		for (handle in meshHandles)
			resources.endUse(handle);
		for (handle in materialHandles)
			resources.endUse(handle);
		if (defaultMaterial != ResourceHandle.none)
			resources.endUse(defaultMaterial);
		meshHandles.resize(0);
		materialHandles.resize(0);
		partMaterials.resize(0);
		version++;
	}

	// A material released: its uses ended, and its data forgotten.
	static function release(material:Any):Void {
		var m:Material3d = material;
		dataOfMaterial.remove(m);
		m.release();
	}

	// A factor of 0 to 1 as a channel of 0 to 255.
	static function channel(value:Float):Int {
		var c = Math.round(value * 255);
		return c < 0 ? 0 : c > 255 ? 255 : c;
	}
}
