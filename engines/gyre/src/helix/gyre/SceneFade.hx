package helix.gyre;

import helix.gyre.renderer.UiPass;

/** A Fade transition in progress (`SceneTransition.Fade`): its color covers the view over its first half as the current scene plays,
	delays the scene's change until then, is retained while the next scene's resources load, and uncovers the next scene over its
	second half, or the current one when the next scene's load failed. Started by `Application.changeScene`, so an application that
	doesn't name a Fade doesn't link it. Cribbed from helix-legacy's `scene/transition/Fade`. */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.Application)
class SceneFade {
	// The phases: covering, covered until the scene changes, uncovering.
	static inline final COVERING = 0;
	static inline final COVERED = 1;
	static inline final UNCOVERING = 2;

	final application:Application;
	// The seconds of each half, and the color, 0xAARRGGBB.
	final half:Float;
	final color:Int;
	// The scene played when the fade started.
	final from:Null<Scene>;
	var phase = COVERING;
	// The seconds into the phase.
	var elapsed = 0.;

	// Starts a fade over seconds through a color, replacing one in progress from where its color covers the view.
	static function start(application:Application, seconds:Float, color:Int):Void {
		var fade = new SceneFade(application, seconds / 2, color);
		if (application.renderer.drawFade != null)
			fade.elapsed = fade.half * fadeCover;
		application.advanceFade = fade.advance;
		application.holdsScene = () -> fade.phase == COVERING;
		application.renderer.drawFade = fade.draw;
	}

	// The cover of the fade last drawn, from 0 to 1, read when another fade replaces it.
	static var fadeCover = 0.;

	function new(application:Application, half:Float, color:Int) {
		this.application = application;
		this.half = half > 0 ? half : 0;
		this.color = color;
		from = application.scene;
	}

	// How much of the view the color covers, from 0 to 1.
	function cover():Float
		return switch phase {
			case COVERING: half > 0 ? Math.min(1, elapsed / half) : 1;
			case COVERED: 1;
			case _: half > 0 ? Math.max(0, 1 - elapsed / half) : 0;
		}

	// Advances the fade by a frame's real seconds, read from the application as a Float passed through a function value is boxed
	// natively: covered once its first half has passed, uncovering once the scene changed or the next scene wasn't entered, and removed
	// once uncovered.
	function advance():Void {
		var delta = application.frameTime.realDelta;
		switch phase {
			case COVERING:
				elapsed += delta;
				if (elapsed >= half)
					phase = COVERED;
			case COVERED:
				if (application.scene != from || (application.next == null && application.requested == null)) {
					phase = UNCOVERING;
					elapsed = 0;
				}
			case _:
				elapsed += delta;
				if (elapsed >= half) {
					fadeCover = 0;
					application.advanceFade = null;
					application.holdsScene = null;
					application.renderer.drawFade = null;
				}
		}
	}

	// The color over the whole framebuffer, its alpha multiplied by the cover.
	function draw():Void {
		var renderer = application.renderer;
		var amount = cover();
		fadeCover = amount;
		if (amount <= 0)
			return;
		renderer.graphics.applyViewport(0, 0, renderer.frameWidth, renderer.frameHeight);
		var quads = renderer.useQuads();
		quads.begin(0, 0, renderer.frameWidth, renderer.frameHeight);
		UiPass.fill(renderer, 0, 0, renderer.frameWidth, renderer.frameHeight, color, amount);
		quads.flush();
	}
}
