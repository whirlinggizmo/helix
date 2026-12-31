package helix.platform.adapters.window.dom;

/** Represents what `DomWindowAdapter` is constructed over. */
@:structInit
class DomWindowAdapterOptions {
	/** Gets the id of the canvas the application draws in: what enters fullscreen or hides, and the drawing surface. */
	public final canvasId:String;

	/** Gets the most framebuffer pixels drawn for a CSS pixel, along each axis. The drawing buffer is the canvas's size times the
		device's pixel ratio, or times this when it is lower, and the browser scales it to the screen. 1 by default. 2 is sharp on a
		dense screen, at up to 4 times the pixels filled, and `Math.POSITIVE_INFINITY` is the device's ratio. */
	public final maxPixelRatio:Float = 1;
}
