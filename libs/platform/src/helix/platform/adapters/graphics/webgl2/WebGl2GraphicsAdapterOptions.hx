package helix.platform.adapters.graphics.webgl2;

/** Represents how `WebGl2GraphicsAdapter` creates its context. */
@:structInit
class WebGl2GraphicsAdapterOptions {
	/** Gets the id of the canvas whose WebGL2 context is drawn with. */
	public final canvasId:String;

	/** Gets the number of multisampling samples a pixel requests; 1, the default, without multisampling. A count over 1 creates an
		antialiased context, and the browser chooses the number, nearly always 4. */
	public final msaaSampleCount:Int = 1;

	/** Gets a value indicating whether the drawing buffer is preserved after a frame is presented, so it can be read back later; false
		by default. */
	public final preserveDrawingBuffer:Bool = false;

	/** Gets whether the canvas is see-through where alpha remains below 1 after drawing, displaying the page under it; false by default,
		the canvas opaque. Its colors aren't premultiplied by their alpha. */
	public final transparent:Bool = false;
}
