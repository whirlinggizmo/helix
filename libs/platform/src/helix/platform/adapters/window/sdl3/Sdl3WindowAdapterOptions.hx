package helix.platform.adapters.window.sdl3;

/** Represents how `Sdl3WindowAdapter` opens its window. */
@:structInit
class Sdl3WindowAdapterOptions {
	/** Gets the graphics adapter that draws in the window. */
	public final graphics:Sdl3WindowGraphics;

	/** Gets the number of multisampling samples a pixel requests; 1 disables multisampling, the default. The GPU may use fewer. */
	public final msaaSampleCount:Int = 1;

	/** Gets whether presenting a frame waits for the display's refresh as the window opens: true, the default. False presents each frame
		as soon as it is drawn, and the frame may tear. GL's swap interval and SDL_GPU's present mode are set for it at their creation.
		`IWindow.vsync` changes it while the application runs. */
	public final vsync:Bool = true;

	/** Gets whether the window is see-through where the drawn alpha is below 1, the desktop under it visible where the window system
		allows it; false by default, the window opaque. */
	public final transparent:Bool = false;
}
