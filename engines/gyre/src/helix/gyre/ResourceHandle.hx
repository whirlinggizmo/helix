package helix.gyre;

/** Represents a resource retained by `Resources`: an image, a sound, a font, a model's data, a mesh or a text, loaded from an asset or
	created in code. A handle is an integer, so it is stored and compared at the cost of an integer, and it is typed by the resource it refers to
	(`ResourceHandle<ImageData>`).

	The handle remains the same while its resource changes: it doesn't refer to any data while the asset loads, then to the loaded data, then
	to the data loaded again when the asset changes in development. A node, a material or a skin that is assigned a handle draws what it
	refers to now. A handle of a resource that was released isn't valid, and its use is refused.

	```haxe
	import helix.gyre.ResourceHandle;

	var hero:ResourceHandle<ImageData> = resources.loadImageData("assets/hero.png");
	var sprite = root.add(new Sprite3d(hero));
	if (hero.isReady())
		trace(hero.get().width);
	``` */
extern abstract ResourceHandle<T>(Int) {
	/** Returns the resource's data now, or null while its asset loads and after its load has failed. A resource requested during
		`Scene.load` is ready in `enter`.

		@return  The data. */
	function get():Null<T>;

	/** Returns whether the resource is ready: its asset is loaded, or it was created in code.

		@return  False while the asset loads, and after its load has failed. */
	function isReady():Bool;

	/** Returns whether the resource's asset failed to load. The failure is logged with the asset's path and the reason.

		@return  True once the load has failed. */
	function isFailed():Bool;
}
