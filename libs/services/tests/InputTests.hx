import helix.math.Vector2;
import helix.services.input.Actions;
import helix.services.input.Gamepads;
import helix.services.input.Keyboard;
import helix.services.input.Mouse;
import helix.services.input.Tilt;
import helix.services.input.Touch;

/** Checks the keyboard, the mouse, touch, the gamepads, the tilt and Actions over fake events: down, pressed and released by frame;
	repeats ignored; fingers by id; focus lost releasing what's down; sticks past a round dead zone; tilt from level; and actions over
	the devices provided, pressed once however many bindings are down, axes as buttons, and movement capped at 1. */
class InputTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function main():Void {
		var events = new FakeEvents(), devices = new FakeDevices();
		var keyboard = new Keyboard(events, devices),
			mouse = new Mouse(events, devices),
			gamepads = new Gamepads(events, devices),
			tilt = new Tilt(events, devices),
			touch = new Touch(events, devices);
		function frame(?list:Array<helix.platform.Event>) {
			if (list != null)
				for (e in list)
					events.next.push(e);
			events.poll();
			keyboard.poll();
			mouse.poll();
			gamepads.poll();
			tilt.poll();
			touch.poll();
		}

		frame([KeyDown(Space, false)]);
		check(keyboard.isKeyDown(Space) && keyboard.isKeyPressed(Space) && !keyboard.isKeyReleased(Space), "a key down: down and pressed");
		frame([KeyDown(Space, true)]);
		check(keyboard.isKeyDown(Space) && !keyboard.isKeyPressed(Space), "still down: a repeat isn't pressed again");
		frame([KeyUp(Space)]);
		check(!keyboard.isKeyDown(Space) && keyboard.isKeyReleased(Space), "up: released");
		frame();
		check(!keyboard.isKeyReleased(Space), "released for one frame alone");
		frame([KeyDown(A, false), KeyUp(A)]);
		check(keyboard.isKeyPressed(A) && keyboard.isKeyReleased(A) && !keyboard.isKeyDown(A), "a tap within a frame: pressed and released");
		frame([KeyDown(B, false), KeyDown(C, false), KeyDown(B, true)]);
		check(keyboard.pressedKeys.join(",") == [helix.platform.Key.B, helix.platform.Key.C].join(",")
			&& keyboard.isKeyRepeated(B)
			&& !keyboard.isKeyRepeated(C),
			"keys pressed in order; a repeat is a repeat, not a press");
		frame([KeyUp(B), KeyUp(C)]);
		check(keyboard.pressedKeys.length == 0 && !keyboard.isKeyRepeated(B), "the next frame: there aren't any keys pressed or repeated");
		keyboard.textInput = true;
		check(devices.textInput, "text input passed to the adapter");
		frame([Text("Hé"), Text("!")]);
		check(keyboard.text == "Hé!", "the text typed this frame, in order");
		frame();
		check(keyboard.text == "", "and only this frame");
		keyboard.textInput = false;

		frame([MouseDown(Left, 10, 20), Wheel(0, 2), Wheel(1, -1)]);
		check(mouse.isButtonDown(Left) && mouse.isButtonPressed(Left) && mouse.x == 10 && mouse.y == 20, "a mouse button, where");
		check(mouse.wheelX == 1 && mouse.wheelY == 1, "the wheel summed over the frame");
		frame([MouseMove(30, 40)]);
		check(mouse.wheelY == 0 && mouse.x == 30 && mouse.isButtonDown(Left), "the wheel per frame; the mouse moves");
		frame([KeyDown(W, false), FocusLost]);
		check(!keyboard.isKeyDown(W) && keyboard.isKeyReleased(W) && !mouse.isButtonDown(Left) && mouse.isButtonReleased(Left),
			"focus lost releases what's down");

		frame([GamepadButtonDown(0, South)]);
		check(gamepads.isButtonDown(0, South) && gamepads.isButtonPressed(0, South) && !gamepads.isButtonDown(1, South), "a gamepad's button");
		frame([GamepadDisconnected(0)]);
		check(!gamepads.isButtonDown(0, South) && gamepads.isButtonReleased(0, South), "a gamepad disconnected releases its buttons");

		devices.axes[0] = .1;
		frame();
		check(gamepads.getAxis(0, LeftX) == 0, "inside the dead zone: 0");
		devices.axes[0] = 1;
		frame();
		check(gamepads.getAxis(0, LeftX) == 1, "pushed all the way: 1");
		devices.axes[0] = .15;
		devices.axes[1] = .15;
		frame();
		check(gamepads.getAxis(0, LeftX) > 0, "a diagonal past the round dead zone counts on each axis");
		devices.axes[0] = 0;
		devices.axes[1] = 0;
		devices.axes[4] = .6;
		frame();
		check(Math.abs(gamepads.getAxis(0, LeftTrigger) - .5) < 1e-9, "a trigger past the dead zone, scaled to reach 1");
		devices.axes[4] = 0;
		gamepads.deadZone = 2;
		check(gamepads.deadZone == 1, "the dead zone is clamped to 1, and reads back so");
		devices.axes[0] = 1;
		frame();
		check(gamepads.getAxis(0, LeftX) == 1, "a dead zone of 1 still passes a full push through");
		devices.axes[0] = 0;
		frame();
		gamepads.deadZone = .2;
		check(gamepads.getAxis(9, LeftX) == 0, "a slot past 3 reads 0");

		var actions = new Actions([keyboard, mouse, gamepads, tilt]);
		check(actions.bind("jump", Keyboard(Space), Gamepad(0, South)), "bind: true when a binding is new");
		check(!actions.bind("jump", Keyboard(Space)), "bind: false when every binding exists already");
		check(actions.getBindings("jump").length == 2 && actions.getBindings("none").length == 0, "the bindings, a copy");
		var bound = actions.getBindings("jump"), first = bound[0];
		check(actions.getBindings("jump", bound) == bound
			&& bound.length == 2
			&& bound[0] == first, "written to an array provided, emptied first");
		check(actions.getBindings("none", bound) == bound && bound.length == 0, "which is empty for a name without bindings");
		frame([KeyDown(Space, false)]);
		check(actions.isDown("jump") && actions.isPressed("jump"), "an action pressed");
		frame([GamepadButtonDown(0, South)]);
		check(actions.isDown("jump") && !actions.isPressed("jump"), "a second binding while one is down isn't another press");
		frame([KeyUp(Space)]);
		check(actions.isDown("jump") && !actions.isReleased("jump"), "one released while another stays down: not released");
		frame([GamepadButtonUp(0, South)]);
		check(!actions.isDown("jump") && actions.isReleased("jump"), "the last one up: released");
		check(!actions.isDown("none") && actions.getValue("none") == 0, "a name without bindings");

		actions.bind("left", Keyboard(Left), Axis(0, LeftX, Negative));
		actions.bind("right", Keyboard(Right), Axis(0, LeftX, Positive));
		actions.bind("up", Keyboard(Up));
		actions.bind("down", Keyboard(Down));
		devices.axes[0] = -1;
		frame();
		check(actions.isPressed("left") && actions.getValue("left") == 1 && actions.getAxis("left", "right") == -1, "an axis as a button");
		frame();
		check(actions.isDown("left") && !actions.isPressed("left"), "down on the next frame: not pressed again");
		devices.axes[0] = 0;
		frame();
		check(actions.isReleased("left"), "an axis returned to rest: released");

		frame([KeyDown(Right, false), KeyDown(Down, false)]);
		var move = new Vector2();
		check(actions.computeVector("left", "right", "up", "down", move) == move, "computeVector populates the vector provided");
		check(Math.abs(Math.sqrt(move.x * move.x + move.y * move.y) - 1) < 1e-9 && move.x > 0 && move.y > 0, "a diagonal capped at 1");
		frame([KeyUp(Down)]);
		check(actions.computeVector("left", "right", "up", "down").x == 1, "straight: 1, a new vector");

		check(actions.unbind("left", ...actions.getBindings("left")) && actions.getBindings("left").length == 0, "unbind every one");
		check(!actions.unbind("left", Keyboard(Left)), "unbind what isn't bound: false");
		actions.unbindAll();
		check(actions.getBindings("jump").length == 0, "unbindAll: every binding removed");
		var each:Array<helix.services.input.Binding> = [
			Keyboard(Left),
			Keyboard(Right),
			Mouse(Left),
			Mouse(Right),
			Gamepad(0, South),
			Gamepad(1, South),
			Gamepad(0, East),
			Axis(0, LeftX, Positive),
			Axis(0, LeftX, Negative),
			Axis(0, LeftY, Positive),
			Axis(1, LeftX, Positive),
			Tilt(X, Positive),
			Tilt(X, Negative),
			Tilt(Y, Positive)
		];
		actions.bind("each", ...each);
		actions.bind("each", ...each);
		check(actions.getBindings("each").length == each.length, "a binding bound again is stored once; each differing in a part is apart");
		check(actions.unbind("each", Axis(0, LeftX, Negative), Gamepad(1, South), Tilt(Y, Positive))
			&& actions.getBindings("each").length == each.length - 3
			&& actions.getBindings("each").indexOf(each[7]) >= 0,
			"unbind removes only the bindings equal to those provided");
		actions.unbindAll();
		// Tilt: requested through the platform's tilt, level measured once steady for half a second, then read rotated with the screen.
		check(tilt.requestAccess() && devices.tiltRequested && tilt.status == Off, "tilt requested through the platform's tilt");
		frame([TiltState(Starting)]);
		check(tilt.status == Starting && tilt.getAxis(X) == 0, "starting: waiting for the first reading, reading 0");
		frame([TiltState(On), Tilt(10, 5, 0)]);
		check(tilt.status == On && tilt.calibrating && !tilt.ready && tilt.getAxis(X) == 0, "the first reading: level being read, reading 0");
		var started = haxe.Timer.stamp();
		while (haxe.Timer.stamp() - started < .6) {}
		frame([Tilt(11, 6, 0)]);
		check(!tilt.calibrating && tilt.ready, "steady within 3 degrees for half a second: level read, ready");
		frame([Tilt(26, 21, 0)]);
		check(Math.abs(tilt.getAxis(Y) - .5) < 1e-9 && Math.abs(tilt.getAxis(X) - .5) < 1e-9, "15 degrees of 30 from level: 0.5 each way");
		frame([Tilt(11, 66, 0)]);
		check(tilt.getAxis(X) == 1, "past tiltRange: clamped to 1");
		actions.bind("roll", Tilt(X, Positive));
		check(actions.isDown("roll") && actions.getValue("roll") == 1, "tilt bound as an action");
		frame([Tilt(11, 6, 90)]);
		check(tilt.calibrating && tilt.getAxis(X) == 0, "the screen turned: level read again");
		frame([TiltState(Refused)]);
		check(tilt.status == Refused && tilt.getAxis(X) == 0, "refused: reads 0");
		tilt.range = 0;
		check(tilt.range == 1, "tiltRange clamped to at least 1");
		tilt.releaseAccess();
		check(!devices.tiltRequested && tilt.getAxis(X) == 0, "tilt released: readings stop, reads 0");
		// Touch: fingers by id, landed and lifted by frame, where they are.
		frame([TouchDown(7, 10, 20), TouchDown(8, 30, 40)]);
		check(touch.fingers.join(",") == "7,8" && touch.pressed.length == 2 && touch.isFingerDown(7) && touch.getX(8) == 30, "two fingers landed, in order");
		frame([TouchMove(7, 15, 25), TouchUp(8, 31, 41)]);
		check(touch.getX(7) == 15 && touch.isFingerReleased(8) && touch.getY(8) == 41 && touch.fingers.join(",") == "7",
			"one moved, one lifted where it lifted");
		frame();
		check(touch.getX(8) == 0 && touch.released.length == 0, "a lifted finger is removed the frame after");
		frame([TouchDown(9, 1, 1), TouchUp(9, 1, 1)]);
		check(touch.isFingerPressed(9) && touch.isFingerReleased(9) && !touch.isFingerDown(9), "a tap within a frame");
		frame([FocusLost]);
		check(touch.fingers.length == 0 && touch.isFingerReleased(7), "focus lost lifts every finger");
		var keysOnly = new Actions([keyboard]);
		keysOnly.bind("jump", Gamepad(0, South));
		frame([GamepadButtonDown(0, South)]);
		check(gamepads.isButtonDown(0, South) && !keysOnly.isDown("jump") && keysOnly.getValue("jump") == 0,
			"a binding to a device Actions wasn't provided reads as not down");
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
