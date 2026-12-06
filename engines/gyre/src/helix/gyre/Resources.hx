package helix.gyre;

import helix.services.audio.AudioData;
import helix.services.audio.AudioStream;
import helix.services.fonts.FontData;
import helix.services.images.ImageData;
import helix.services.models.ModelData;

/** Provides an application's resources, loaded from its assets: a model's data, animations, images, sounds, fonts and text.

	An asset is a file the application ships. A resource is the shared data loaded from an asset. An object, such as a node or a voice,
	is the application's own, and uses resources. A glTF file is an asset, the meshes and textures read from it are resources, and each
	`Model3d` placed in a scene is an object.

	A resource is requested at any time, and is returned at once. It is usable while it loads: until it is ready, a model's meshes aren't
	drawn,
	an image is drawn as a checkered placeholder, and a sound that is played is started once it is ready. A resource requested during
	`Scene.load` is ready before that scene's `enter` is called.

	There is one resource for each path. A second request for the same path returns the same resource, and the file isn't loaded
	again. A resource is retained while a current scene has requested it or an object uses it, and is released after that. A resource is
	replaced on an object by assigning another (`model.parts[0].mesh = other`).

	A failed load is logged with the asset's path and the reason, and the resource remains a placeholder. In development, a changed
	asset is loaded again and its resource is replaced in place at the start of a frame, so every object that uses the resource
	displays the new contents. The old contents are retained when the new ones fail to load. */
extern class Resources {
	/** Gets the count of resources requested that aren't ready yet and haven't failed. */
	var pendingCount(default, null):Int;

	/** Requests an asset's resources without creating any object, so they are ready when they are first used. An asset requested
		during `Scene.load` is ready before that scene's `enter` is called.

		@param path  The asset's path, relative to the application's directory. */
	function preload(path:String):Void;

	/** Requests a model's data from a glTF or OBJ asset: its meshes, textures, skeleton and animations, shared by every `Model3d`
		created with it.

		@param path  The asset's path, relative to the application's directory.
		@return  The model's data. */
	function loadModelData(path:String):ModelData;

	/** Requests the animations of a glTF asset, to be played by a model created from another asset (`Model3d.addAnimations`).

		@param path  The asset's path, relative to the application's directory.
		@return  The animations. */
	function loadAnimationData(path:String):AnimationData;

	/** Requests a sound from a WAV, Ogg Vorbis, MP3 or QOA asset, decoded whole.

		@param path  The asset's path, relative to the application's directory.
		@return  The sound's data. */
	function loadAudioData(path:String):AudioData;

	/** Requests a sound that is streamed from its asset as it plays, for music. A stream isn't shared: each request returns a stream
		of its own.

		@param path  The asset's path, relative to the application's directory.
		@return  The stream. */
	function loadAudioStream(path:String):AudioStream;

	/** Requests an image from a PNG, QOI or GIF asset, uploaded as a texture.

		@param path  The asset's path, relative to the application's directory.
		@return  The image. */
	function loadImageData(path:String):ImageData;

	/** Requests a font from a TrueType asset, rasterized at a size. There is one resource for each path and size.

		@param path  The asset's path, relative to the application's directory.
		@param size  The font's size, in design pixels.
		@return  The font. */
	function loadFontData(path:String, size:Int):FontData;

	/** Requests the text of an asset, read as UTF-8.

		@param path  The asset's path, relative to the application's directory.
		@return  The text resource. */
	function loadTextData(path:String):TextData;

	/** Returns whether a resource is ready: its asset is loaded, and the placeholder has been replaced.

		@param resource  A resource returned by one of this class's requests.
		@return  False while the resource loads, and after its load has failed. */
	function isReady(resource:Any):Bool;

	/** Returns whether a resource's load has failed. The path and the reason were logged when it failed.

		@param resource  A resource returned by one of this class's requests.
		@return  False while the resource loads, and once it is ready. */
	function isFailed(resource:Any):Bool;
}
