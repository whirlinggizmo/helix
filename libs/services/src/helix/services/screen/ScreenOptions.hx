package helix.services.screen;

/** Represents how `Screen` starts: its design size and how it fits the window. */
@:structInit
class ScreenOptions {
	/** Gets the design's width, in design pixels; 0, the default, when there isn't one: the window's own logical size. */
	public final designWidth:Int = 0;

	/** Gets the design's height, in design pixels; 0, the default, when there isn't one. */
	public final designHeight:Int = 0;

	/** Gets how the design fits the window. Defaults to `Keep`. */
	public final fit:ScreenFit = Keep;

	/** Gets whether the design is scaled by a whole number, every design pixel a square block of framebuffer pixels, all alike, for pixel
		art. Defaults to false. */
	public final integerScale:Bool = false;
}
