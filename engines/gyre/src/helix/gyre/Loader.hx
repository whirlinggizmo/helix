package helix.gyre;

import helix.services.audio.Sound;
import helix.services.fonts.Font2D;
import helix.services.images.Image;
import helix.services.models.Model3D;

/** Represents the loading of a scene's assets, provided to `Scene.load`.

	Each call returns the asset at once, empty, and the asset is filled in place before the scene's `enter` is called. A failure
	stops the scene from being entered: the path and the reason are logged, and shown on the screen. A changed file is reloaded in
	place while the game runs in development, the old contents retained when the new ones fail to load. */
extern class Loader {
	/** Requests a glTF or OBJ model: its meshes, materials, textures, skeleton and animation clips.

		@param path  The file's path, relative to the application's directory.
		@return  The model, filled before `enter` is called. */
	function loadModel(path:String):Model3D;

	/** Requests a sound: a WAV, Ogg Vorbis, MP3 or QOA file, decoded before `enter` is called.

		@param path  The file's path.
		@return  The sound. */
	function loadSound(path:String):Sound;

	/** Requests a sound streamed as it plays, for music. The file is opened before `enter` is called.

		@param path  The file's path.
		@return  The sound. */
	function streamSound(path:String):Sound;

	/** Requests an image: a PNG, QOI or GIF file, uploaded as a texture before `enter` is called.

		@param path  The file's path.
		@return  The image. */
	function loadImage(path:String):Image;

	/** Requests a TrueType font, rasterized at a size.

		@param path  The file's path.
		@param size  The font's size, in design pixels.
		@return  The font. */
	function loadFont(path:String, size:Int):Font2D;

	/** Requests a text file, read as UTF-8.

		@param path  The file's path.
		@param loaded  Called with the file's text before `enter` is called. */
	function loadText(path:String, loaded:String->Void):Void;
}
