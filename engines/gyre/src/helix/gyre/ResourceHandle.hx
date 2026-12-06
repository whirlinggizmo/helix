package helix.gyre;

/** Represents a resource retained by `Resources`: an image, a sound, a font, a model's data, a mesh or a text, loaded from an asset or
	created in code. A handle is an integer, typed by the resource it refers to (`ResourceHandle<ImageData>`).

	A handle is valid as soon as it is returned, and remains the same while its resource changes: it doesn't refer to any data while
	the asset loads, then to the loaded data, then to the data loaded again when the asset changes in development. An application
	works with handles. A node, a material or a skin is assigned one (`imageHandle`, `fontHandle`, `modelDataHandle`), draws what it
	refers to now, and has the properties an application reads. A handle of a resource that was released isn't valid, and reading its
	properties is refused with an exception. The handle 0 doesn't refer to any resource: it isn't ready, it hasn't failed, and its
	resource is null.

	```haxe
	import helix.gyre.ResourceHandle;

	var heroHandle:ResourceHandle<ImageData> = resources.loadImageData("assets/hero.png");
	var sprite = root.add(new Sprite3d(heroHandle));
	``` */
abstract ResourceHandle<T>(Int) {
	/** Gets a value indicating whether the resource is ready: its asset is loaded, or it was created in code. False while the asset
		loads, and after its load has failed. A resource requested during `Scene.preload` is ready in `enter`. */
	public var ready(get, never):Bool;

	/** Gets a value indicating whether the resource's asset failed to load. The failure is logged with the asset's path and the
		reason. */
	public var failed(get, never):Bool;

	/** Gets the resource itself, or null while its asset loads and after its load has failed. It is seldom required: the objects
		have the properties an application reads. It is read for the data alone, such as a mesh's vertices for a collision shape. */
	public var resource(get, never):Null<T>;

	@:allow(helix.gyre)
	inline function new(value:Int)
		this = value;

	// The integer, for the registry's own calls.

	@:allow(helix.gyre)
	inline function toInt():Int
		return this;

	function get_ready():Bool {
		var entry = ResourceTable.entryOf(this);
		return entry != null && entry.ready;
	}

	function get_failed():Bool {
		var entry = ResourceTable.entryOf(this);
		return entry != null && entry.failed;
	}

	function get_resource():Null<T> {
		var entry = ResourceTable.entryOf(this);
		return entry == null ? null : cast entry.resource;
	}
}
