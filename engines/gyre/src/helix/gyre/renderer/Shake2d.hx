package helix.gyre.renderer;

import helix.math.Random;

/** A 2D camera's shake (`Camera2d.shake`): after the fixed steps, the shake remaining fades by the frame's seconds, and the view's
	middle is moved by random numbers of the camera's own, up to `PIXELS` design pixels each way times the square of what remains.
	Installed by the first shake, so an application that doesn't shake a camera doesn't link it or `Random`. */
@:noCompletion
@:allow(helix.gyre)
class Shake2d {
	// The largest move at a shake of 1, in design pixels, and the shake faded a second.
	static inline final PIXELS = 16.;
	static inline final FADE = 1.;
	// The seed of every camera's random numbers, so a replay shakes the same way.
	static inline final SEED = 2026;

	// Installs the shake after the steps.
	static function install():Void
		if (Walk2d.shakeStep == null)
			Walk2d.shakeStep = step;

	// A frame of a camera's shake: what remains faded by the frame's seconds, the game's or the real ones when its process mode is
	// Always, and a new move drawn while the seconds pass. A paused camera retains its move; one whose shake has faded doesn't move.
	static function step(camera:Camera2d):Void {
		var layer = camera.layer;
		var scene = layer != null ? layer.scene : null;
		if (camera.shakeAmount <= 0 || scene == null || scene.owner == null) {
			camera.shakeX = camera.shakeY = 0;
			return;
		}
		var seconds = camera.effectiveProcessMode() == Always ? scene.owner.frameTime.realDelta : scene.time.delta;
		if (seconds <= 0)
			return;
		var random = camera.shakeRandom;
		if (random == null)
			random = camera.shakeRandom = new Random(SEED);
		var left = camera.shakeAmount - seconds * FADE;
		camera.shakeAmount = left > 0 ? left : 0;
		var reach = PIXELS * camera.shakeAmount * camera.shakeAmount;
		camera.shakeX = reach * random.nextRange(-1, 1);
		camera.shakeY = reach * random.nextRange(-1, 1);
	}
}
