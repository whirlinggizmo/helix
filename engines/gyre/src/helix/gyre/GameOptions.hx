package helix.gyre;

import helix.services.screen.ScreenFit;

/** Represents the settings a `Game` is constructed with. */
@:structInit
extern class GameOptions {
	/** The window's title. */
	public final title:String;

	/** The design width, in logical pixels: the width UI nodes are laid out in and the 3D view is framed for. */
	public final designWidth:Int;

	/** The design height, in logical pixels. */
	public final designHeight:Int;

	/** How the design size is fitted to the window. Optional. `Expand` by default: the view is scaled to fit, and the extra width or
		height is shown rather than bordered. */
	@:optional public final fit:ScreenFit;

	/** The length of a fixed step, in seconds. Optional, 1/60 by default. `Scene.fixedUpdate` is called once a step, as many times
		a frame as the frame's time requires. */
	@:optional public final fixedStep:Float;

	/** Whether the window may be resized. Optional, true by default. */
	@:optional public final resizable:Bool;
}
