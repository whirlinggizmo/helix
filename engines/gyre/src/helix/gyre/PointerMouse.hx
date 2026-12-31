package helix.gyre;

import helix.platform.MouseButton;
import helix.services.input.Mouse;

/** The mouse as an application's actions read it: its left button is the first finger down too, as `Pointer` tracks it, so an action bound to
	that button is worked by a tap. A finger that landed on a button, a slider or a stick is that control's alone. */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.Application)
class PointerMouse extends Mouse {
	final pointer:Pointer;

	function new(application:Application) {
		super(application.platform.events, application.platform.mouse);
		pointer = Pointer.install(application);
	}

	override public function isButtonDown(button:MouseButton):Bool
		return super.isButtonDown(button) || button == Left && pointer.clickDown;

	override public function isButtonPressed(button:MouseButton):Bool
		return super.isButtonPressed(button) || button == Left && pointer.clickPressed;

	override public function isButtonReleased(button:MouseButton):Bool
		return super.isButtonReleased(button) || button == Left && pointer.clickReleased;
}
