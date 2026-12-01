package helix.raylib;

/** Represents raylib's `MaterialMap`: one of a material's maps (`MATERIAL_MAP_*`), a texture with a color and a value.

	Retains a reference to its texture, so a texture the application unloads lives until the map's reference is released. */
@:structInit
class MaterialMap {
	/** Gets or sets the texture, id 0 when there isn't one, which draws as white.

		Assigning retains a copy of the record, counted as one of the texture's holders, and releases the texture it replaces.

		A freed material releases its maps' textures. */
	public var texture(default, set):Texture2D;

	/** Gets or sets the color. */
	public var color:Color;

	/** Gets or sets the value. */
	public var value:Float;

	/** Creates a material map.

		@param texture  Optional. The texture, counted as `texture`'s assignment counts it; a texture of id 0 when omitted.
		@param color  Optional. The color; transparent black when omitted.
		@param value  The value. */
	public function new(?texture:Texture2D, ?color:Color, value:Float = 0) {
		this.texture = texture == null ? new Texture2D() : texture;
		this.color = color == null ? new Color(0, 0, 0, 0) : color;
		this.value = value;
	}

	function set_texture(t:Texture2D):Texture2D {
		if (t == texture)
			return t;
		var kept = new Texture2D(t.id, t.width, t.height, t.mipmaps, t.format);
		kept.rendered = t.rendered;
		kept.mapped = true;
		helix.raylib.internal.Textures.retain(kept.id);
		var old = texture;
		texture = kept;
		if (old != null)
			helix.raylib.internal.Models.releaseTexture(old);
		return kept;
	}
}
