package helix.raylib;

/** Represents raylib's `Texture2D`: an image on the GPU. */
@:structInit
class Texture2D {
	/** Gets the texture's handle, 0 when there isn't one. */
	public var id:Int;

	/** Gets the width, in pixels. */
	public var width:Int;

	/** Gets the height, in pixels. */
	public var height:Int;

	/** Gets the number of mipmap levels, 1 when the texture doesn't have mipmaps. */
	public var mipmaps:Int;

	/** Gets the pixel format: the image's for a texture created from one (`LoadTextureFromImage`), or
		`PIXELFORMAT_UNCOMPRESSED_R8G8B8A8` for the rest.

		A glTF model's roughness and metalness maps are `PIXELFORMAT_UNCOMPRESSED_GRAYSCALE`.

		The pixels are RGBA on the GPU whatever the format. */
	public var format:Int;

	// Whether it is a render texture's color, which is drawn into rather than updated, and isn't mipmapped.
	@:allow(helix.raylib)
	var rendered = false;

	// A material map's copy (`MaterialMap.texture`), which retains the map's count: `UnloadTexture` called with it releases one of
	// the application's references when there is one, else the map's (`spent`), and preserves its id while the texture lives, as the map
	// still draws it.
	@:allow(helix.raylib)
	var mapped = false;

	// Whether a map's copy has released the map's count already, through `UnloadTexture`, so the map doesn't again.
	@:allow(helix.raylib)
	var spent = false;

	/** Creates a texture's record. See `LoadTextureAsync` for loading a texture.

		@param id  The handle.
		@param width  The width, in pixels.
		@param height  The height, in pixels.
		@param mipmaps  The number of mipmap levels.
		@param format  The pixel format. */
	public function new(id:Int = 0, width:Int = 0, height:Int = 0, mipmaps:Int = 1, format:Int = 7) {
		this.id = id;
		this.width = width;
		this.height = height;
		this.mipmaps = mipmaps;
		this.format = format;
	}
}
