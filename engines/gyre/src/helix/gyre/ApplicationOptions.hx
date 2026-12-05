package helix.gyre;

import helix.services.screen.ScreenFit;

/** Represents the settings an `Application` is constructed with. */
@:structInit
extern class ApplicationOptions {
	/** The window's title. */
	public final title:String;

	/** The design width, in design pixels. UI nodes are laid out in this width, and the 3D view is framed for it. */
	public final designWidth:Int;

	/** The design height, in design pixels. */
	public final designHeight:Int;

	/** How the design size is fitted to the window. Optional. `Expand` by default: the view is scaled to fit, and the extra width or
		height is displayed rather than bordered. */
	@:optional public final fit:ScreenFit;

	/** The length of a fixed step, in seconds. Optional, 1/60 by default. `Scene.fixedUpdate` is called once a step, as many times
		a frame as the frame's time requires. */
	@:optional public final fixedStep:Float;

	/** Whether the window may be resized. Optional, true by default. */
	@:optional public final resizable:Bool;
}
