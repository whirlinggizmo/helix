package helix.gyre;

import helix.services.window.WindowFit;

/** Represents the settings an `Application` is constructed with. */
@:structInit
class ApplicationOptions {
	/** The window's title. */
	public final title:String;

	/** The design width, in design pixels. UI nodes are laid out in this width, and the 3D view is framed for it. */
	public final designWidth:Int;

	/** The design height, in design pixels. */
	public final designHeight:Int;

	/** How the design size is fitted to the window. Optional. `Expand` by default: the view is scaled to fit, and the extra width or
		height is displayed rather than bordered. */
	public final fit:WindowFit = Expand;

	/** The length of a fixed step, in seconds. Optional, 1/60 by default. `Scene.fixedUpdate` is called once a step, as many times
		a frame as the frame's time requires. */
	public final fixedStep:Float = 1 / 60;

	/** The most fixed steps a frame executes, 1 or more. Optional, 8 by default, as Godot's. A frame slower than that many steps
		discards the rest of its time, so the game runs slower rather than each frame executing more steps and running slower still. */
	public final maxStepsPerFrame:Int = 8;

	/** Whether the window may be resized. Optional, true by default. */
	public final resizable:Bool = true;

	/** Whether presenting a frame waits for the display's refresh as the window opens. Optional, true by default. False presents each
		frame as soon as it is drawn, and the frame may tear. `application.window.vsync` changes it while the application runs. In a page
		the browser paces the frames, and it is ignored. */
	public final vsync:Bool = true;

	/** The number of samples a pixel of the screen is drawn with, for antialiasing. Optional, 1 by default: without antialiasing. The
		platform may grant fewer (`Application.msaaSampleCount`). In a page, a number over 1 turns the browser's antialiasing on, and the
		browser chooses the number, nearly always 4. */
	public final msaaSampleCount:Int = 1;
}
