package helix.gyre;

import helix.services.audio.Sound;
import helix.services.fonts.Font2d;
import helix.services.images.Image;
import helix.services.models.Model3d;

/** Provides an application's resources: the models, images, sounds, fonts and text loaded from its assets.

	An asset is a file the application ships. A resource is the shared data loaded from an asset. An object, such as a node or a voice,
	is the application's own, and uses resources. A glTF file is an asset, the `Model3d` loaded from it is a resource, and each
	`Model3dInstance` placed in a scene is an object.

	A resource is requested at any time, and is returned at once. It is usable while it loads: until it is ready, a model's instances
	aren't drawn,
	an image is drawn as a checkered placeholder, and a sound that is played is started once it is ready. A resource requested during
	`Scene.load` is ready before that scene's `enter` is called.

	There is one resource for each path. A second request for the same path returns the same resource, and the file isn't loaded
	again. A resource is retained while a current scene has requested it or an object uses it, and is released after that. A resource is
	replaced on an object by assigning another (`instance.parts[0].mesh = other`).

	A failed load is logged with the asset's path and the reason, and the resource remains a placeholder. In development, a changed
	asset is loaded again and its resource is replaced in place at the start of a frame, so every object that uses the resource
	displays the new contents. The old contents are retained when the new ones fail to load. */
extern class Resources {
	/** Gets the count of resources requested that aren't ready yet and haven't failed. */
	var pendingCount(default, null):Int;

	/** Requests a model from a glTF or OBJ asset: its meshes, materials, textures, skeleton and animation clips. A `Model3dInstance` or
		a `Skeleton3dInstance` is created from it.

		@param path  The asset's path, relative to the application's directory.
		@return  The model. */
	function loadModel3d(path:String):Model3d;

	/** Requests a sound from a WAV, Ogg Vorbis, MP3 or QOA asset, decoded whole.

		@param path  The asset's path, relative to the application's directory.
		@return  The sound. */
	function loadSound(path:String):Sound;

	/** Requests a sound that is streamed from its asset as it plays, for music. A streamed sound isn't shared: each request returns
		a sound of its own.

		@param path  The asset's path, relative to the application's directory.
		@return  The sound. */
	function streamSound(path:String):Sound;

	/** Requests an image from a PNG, QOI or GIF asset, uploaded as a texture.

		@param path  The asset's path, relative to the application's directory.
		@return  The image. */
	function loadImage(path:String):Image;

	/** Requests a font from a TrueType asset, rasterized at a size. There is one resource for each path and size.

		@param path  The asset's path, relative to the application's directory.
		@param size  The font's size, in design pixels.
		@return  The font. */
	function loadFont2d(path:String, size:Int):Font2d;

	/** Requests the text of an asset, read as UTF-8.

		@param path  The asset's path, relative to the application's directory.
		@return  The text resource. */
	function loadText(path:String):TextResource;

	/** Returns whether a resource is ready: its asset is loaded, and the placeholder has been replaced.

		@param resource  A resource returned by one of this class's requests.
		@return  False while the resource loads, and after its load has failed. */
	function isReady(resource:Any):Bool;

	/** Returns whether a resource's load has failed. The path and the reason were logged when it failed.

		@param resource  A resource returned by one of this class's requests.
		@return  False while the resource loads, and once it is ready. */
	function isFailed(resource:Any):Bool;
}
