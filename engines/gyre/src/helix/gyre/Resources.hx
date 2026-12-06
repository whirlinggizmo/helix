package helix.gyre;

import helix.services.audio.AudioData;
import helix.services.audio.AudioStream;
import helix.services.fonts.FontData;
import helix.geometry.Mesh3d;
import helix.services.images.ImageData;
import helix.services.models.ModelData;

/** Provides an application's resources, loaded from its assets: a model's data, animations, images, sounds, fonts and text.

	An asset is a file the application ships. A resource is the shared data loaded from an asset. An object, such as a node or a voice,
	is the application's own, and uses resources. A glTF file is an asset, the meshes and textures read from it are resources, and each
	`Model3d` placed in a scene is an object.

	Each resource is retained here and referred to by a `ResourceHandle`, returned at once by a request. A node, a material or a skin is
	assigned the handle, and doesn't draw the resource until the resource is ready: a model's meshes aren't drawn, and an image is drawn
	as a checkered placeholder. An application works with handles, and the objects have the properties it reads. A resource requested during `Scene.preload` is ready before that scene's
	`enter` is called.

	There is one resource for each path. A second request for the same path returns the same handle, and the file isn't loaded
	again. A resource created in code is retained in the same way, without a path (`createMesh3d`, `createImageData`, `createAudioData`).
	Every resource is counted alike: it is retained while a current scene has requested it, an object uses it, or a resource created in
	code hasn't been released, and is released after that, with its copy on the GPU. A resource is replaced on an object by assigning
	another handle (`model.parts[0].meshHandle = other`).

	A failed load is logged with the asset's path and the reason, and the handle doesn't refer to any data. In development, a changed asset is
	loaded again and its handle refers to the new data from the start of a frame, so every object that uses it displays the new
	contents. The old data is retained when the new fails to load. */
extern class Resources {
	/** Gets the count of resources requested that aren't ready yet and haven't failed. */
	var pendingCount(default, null):Int;

	/** Requests an asset's resources without creating any object, so they are ready when they are first used. An asset requested
		during `Scene.preload` is ready before that scene's `enter` is called.

		@param path  The asset's path, relative to the application's directory. */
	function preload(path:String):Void;

	/** Requests a model's data from a glTF or OBJ asset: its meshes, textures, skeleton and animations, shared by every `Model3d`
		created with it.

		@param path  The asset's path, relative to the application's directory.
		@return  The model's data's handle. */
	function loadModelData(path:String):ResourceHandle<ModelData>;

	/** Requests the animations of a glTF asset, to be played by a model created from another asset (`Model3d.addAnimations`).

		@param path  The asset's path, relative to the application's directory.
		@return  The animations. */
	function loadAnimationData(path:String):ResourceHandle<AnimationData>;

	/** Requests a sound from a WAV, Ogg Vorbis, MP3 or QOA asset, decoded whole.

		@param path  The asset's path, relative to the application's directory.
		@return  The sound's data. */
	function loadAudioData(path:String):ResourceHandle<AudioData>;

	/** Requests a sound that is streamed from its asset as it plays, for music. A stream isn't shared: each request returns a stream
		of its own.

		@param path  The asset's path, relative to the application's directory.
		@return  The stream. */
	function loadAudioStream(path:String):ResourceHandle<AudioStream>;

	/** Requests an image from a PNG, QOI or GIF asset, uploaded as a texture.

		@param path  The asset's path, relative to the application's directory.
		@return  The image. */
	function loadImageData(path:String):ResourceHandle<ImageData>;

	/** Requests a font from a TrueType asset, rasterized at a size. There is one resource for each path and size.

		@param path  The asset's path, relative to the application's directory.
		@param size  The font's size, in design pixels.
		@return  The font. */
	function loadFontData(path:String, size:Int):ResourceHandle<FontData>;

	/** Requests the text of an asset, read as UTF-8.

		@param path  The asset's path, relative to the application's directory.
		@return  The text resource. */
	function loadTextData(path:String):ResourceHandle<TextData>;

	/** Retains a mesh created in code, such as `Mesh3d.fromSphere(0.1, 8, 6)`, as a resource, so its copy on the GPU is counted and
		released as a loaded one is. One mesh used by many nodes is retained once.

		@param mesh  The mesh.
		@return  The mesh's handle. */
	function createMesh3d(mesh:Mesh3d):ResourceHandle<Mesh3d>;

	/** Retains an image created in code as a resource, so it is drawn by a sprite, a UI image or a material, and its copy on the GPU is
		counted and released as a loaded one is.

		@param image  The image.
		@return  The image's handle. */
	function createImageData(image:ImageData):ResourceHandle<ImageData>;

	/** Retains a sound created in code, such as one from `Audio.createAudioData`, as a resource.

		@param data  The sound's data.
		@return  The sound's handle. */
	function createAudioData(data:AudioData):ResourceHandle<AudioData>;

	/** Releases the application's claim on a resource created in code. It is released once an object doesn't use it, and its handle isn't
		valid after that. A loaded resource is released by the scenes, and doesn't require it.

		@param handle  The resource's handle, from a `create` call. */
	function release<T>(handle:ResourceHandle<T>):Void;
}
