package helix.gyre;

/** A resource as `Resources` retains it: its data, its state and what retains it. */
@:noCompletion
@:allow(helix.gyre)
class ResourceEntry {
	// The handle, set when the entry is allocated.
	var handle = 0;
	// The registry retaining it, set when it is added.
	var registry:Null<Resources> = null;
	// The asset's path, or null for a resource created in code.
	final path:Null<String>;
	// The key it is shared by in its registry, or null for a stream or a resource created in code.
	final key:Null<String>;
	// Starts a load: the data delivered, or the reason it failed; returns the abort. Null for a resource created in code.
	final load:Null<(delivered:Any->Void, failed:String->Void)->(Void->Void)>;
	// Releases data through the service that owns it.
	final dispose:Any->Void;
	var resource:Null<Any> = null;
	var ready = false;
	var failed = false;
	// The asset's path and why its load failed, or null.
	var failure:Null<String> = null;
	var released = false;
	// The first load in flight, or null.
	var abort:Null<Void->Void> = null;
	// A load of the changed file in flight, or null.
	var reloadAbort:Null<Void->Void> = null;
	// Stops the watch of the asset, or null when it isn't watched.
	var unwatch:Null<Void->Void> = null;
	// The scenes whose requests include it, by their numbers.
	final scenes:Array<Int> = [];
	// The objects using it.
	var uses = 0;
	// A mesh's bounds, and the mesh they were computed for: computed again when the resource contains another mesh (Model3d.boundsOf).
	var bounds:Null<helix.geometry.Aabb3d> = null;
	var boundsOf:Null<Any> = null;
	// A skinned mesh's bones' boxes, and the mesh they were computed for (ModelSkeleton.computeJointBoxes).
	var jointBoxes:Null<Array<Float>> = null;
	var jointBoxesOf:Null<Any> = null;
	// A model data's animations' samplers, by the data's animation's index, null until one is first sampled, and the data they were
	// prepared for (ModelSkeleton.prepare).
	var samplers:Null<Array<Any>> = null;
	var samplersOf:Null<Any> = null;
	// Whether it was requested or created before any scene's requests were open, so it is retained while the application runs, or until
	// `Resources.release` for one created in code.
	var kept = false;
	// Whether it is a surface shader, created by Resources.createShader: true then. Without an initial value, so it is read as "!= true".
	var surfaceShader:Bool;

	function new(path:Null<String>, key:Null<String>, load:Null<(delivered:Any->Void, failed:String->Void)->(Void->Void)>, dispose:Any->Void) {
		this.path = path;
		this.key = key;
		this.load = load;
		this.dispose = dispose;
	}

	// Whether a scene, an object or the application retains it.
	function retained():Bool
		return scenes.length > 0 || uses > 0 || kept;
}
