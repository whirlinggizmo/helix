import helix.geometry.Aabb2D;
import helix.math.Vector2;
import helix.services.input.Gamepads;
import helix.services.input.Tilt;
import helix.services.input.Touch;
import helix.services.input.VirtualGamepad;

/** Checks VirtualGamepad over fake events, devices and window (800 by 600): unplugged with the hint until the first touch; a floating
	stick on each half read through Gamepads; the dead zone; a finger landing on a pressed stick claiming it; a blocked bound; a lift
	passing the stick to a finger still down; a fixed stick pushed from its base; a following base; a resize releasing the stick; a
	physical gamepad replacing the virtual one until the next touch after it disconnects; and buttons: displayed from the start, pressed
	by the first touch, slid off and onto, a disabled button, excluded from the sticks, and released by a physical gamepad; the diamond;
	and a tilt stick. */
class VirtualGamepadTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float):Bool
		return Math.abs(a - b) < 1e-6;

	static function main():Void {
		var events = new FakeEvents(),
			devices = new FakeDevices(),
			window = new FakeWindow();
		devices.gamepadConnected = false;
		var touch = new Touch(events, devices);
		var pause = new Aabb2D().set(700, 0, 800, 100);
		var virtualGamepad = new VirtualGamepad(touch, window, devices, 0, {blockedBounds: [pause]});
		var gamepads = new Gamepads(events, virtualGamepad);
		var tilt = new Tilt(events, devices);
		gamepads.deadZone = 0;
		function frame(?list:Array<helix.platform.Event>) {
			if (list != null)
				for (e in list)
					events.next.push(e);
			events.poll();
			touch.poll();
			tilt.poll();
			virtualGamepad.poll();
			gamepads.poll();
		}

		frame();
		check(!virtualGamepad.pluggedIn && virtualGamepad.hintVisible && !gamepads.isConnected(0), "before a touch: unplugged, the hint displayed");
		check(near(virtualGamepad.left.baseX, 90) && near(virtualGamepad.left.baseY, 510) && near(virtualGamepad.right.baseX, 710),
			"each stick's home: one and a half radii in from its half's bottom outer corner");

		devices.touchAvailable = false;
		check(!virtualGamepad.hintVisible && !touch.available, "touch unavailable: the hint isn't displayed");
		devices.touchAvailable = true;

		frame([TouchDown(1, 200, 300)]);
		check(virtualGamepad.pluggedIn
			&& !virtualGamepad.hintVisible
			&& gamepads.isConnected(0)
			&& gamepads.getName(0) == "Virtual gamepad",
			"the first touch plugs it in");
		check(virtualGamepad.left.held && virtualGamepad.left.finger == 1 && near(virtualGamepad.left.baseX, 200),
			"the left half's finger claims the left stick");
		frame([TouchMove(1, 230, 300)]);
		check(near(gamepads.getAxis(0, LeftX), (30 / 60 - .12) / .88)
			&& gamepads.getAxis(0, LeftY) == 0, "half a radius right reads past the dead zone");
		frame([TouchMove(1, 203, 300)]);
		check(gamepads.getAxis(0, LeftX) == 0, "a resting thumb stays in the dead zone");
		frame([TouchMove(1, 390, 300)]);
		check(near(virtualGamepad.left.knobX, 260)
			&& near(gamepads.getAxis(0, LeftX), 1), "a push past the radius clamps the knob to the radius, reading 1");

		frame([TouchDown(2, 600, 400)]);
		check(virtualGamepad.right.held && virtualGamepad.right.finger == 2, "the right half's finger claims the right stick");
		frame([TouchMove(2, 600, 340)]);
		check(near(gamepads.getAxis(0, RightY), -1) && near(gamepads.getAxis(0, LeftX), 1), "both sticks read at once");

		frame([TouchDown(3, 750, 50)]);
		check(virtualGamepad.right.finger == 2, "a finger within a blocked bound stays free");
		frame([TouchUp(3, 750, 50)]);

		frame([TouchDown(4, 100, 100)]);
		check(virtualGamepad.left.finger == 4 && near(virtualGamepad.left.baseX, 100), "a finger landing in the zone claims the stick instead");
		frame([TouchUp(4, 100, 100)]);
		check(virtualGamepad.left.finger == 1, "its lift passes the stick to the finger still down in the zone");

		frame([TouchUp(1, 390, 300), TouchUp(2, 600, 340)]);
		check(!virtualGamepad.left.held && gamepads.getAxis(0, LeftX) == 0 && near(virtualGamepad.left.baseX, 90), "released: 0, returned home");

		virtualGamepad.right.basePlacement = Fixed;
		virtualGamepad.right.fixedBasePosition = new Vector2(700, 500);
		frame([TouchDown(5, 500, 500)]);
		check(near(virtualGamepad.right.baseX, 700)
			&& near(gamepads.getAxis(0, RightX), -1), "a fixed stick is pushed from its base toward the finger");
		frame([TouchUp(5, 500, 500)]);

		virtualGamepad.left.basePlacement = Following;
		frame([TouchDown(6, 200, 300)]);
		frame([TouchMove(6, 360, 300)]);
		check(near(virtualGamepad.left.baseX, 300), "a following base is pulled along past the radius");
		window.logicalWidth = 600;
		frame([TouchMove(6, 360, 300)]);
		check(!virtualGamepad.left.held, "a resize releases the stick");
		frame([TouchUp(6, 360, 300)]);
		window.logicalWidth = 800;
		frame();

		devices.gamepadConnected = true;
		frame([TouchDown(7, 200, 300)]);
		check(virtualGamepad.physicalConnected
			&& !virtualGamepad.pluggedIn
			&& !virtualGamepad.left.held
			&& gamepads.getName(0) == "Fake",
			"a physical gamepad replaces it, and its sticks ignore touches");
		frame([TouchUp(7, 200, 300)]);
		devices.gamepadConnected = false;
		frame();
		check(!virtualGamepad.pluggedIn && virtualGamepad.hintVisible, "the physical gamepad disconnected: unplugged until a touch");
		frame([TouchDown(8, 200, 300)]);
		check(virtualGamepad.pluggedIn, "the next touch plugs it in again");

		virtualGamepad.enabled = false;
		frame();
		check(!virtualGamepad.pluggedIn && !gamepads.isConnected(0) && !virtualGamepad.left.held, "disabled: unplugged");

		// Buttons: A (South) at (700, 500), radius 40; B (West) at (600, 500), radius 30; X (North) disabled.
		virtualGamepad.enabled = true;
		frame([TouchUp(8, 200, 300)]);
		virtualGamepad.configure({
			buttons: [
				{button: South, position: new Vector2(700, 500)},
				{button: West, position: new Vector2(600, 500), radius: 30},
				{button: North, position: new Vector2(100, 100), enabled: false}
			]
		});
		frame();
		check(virtualGamepad.visible && !virtualGamepad.pluggedIn && !gamepads.isButtonDown(0, South), "buttons: displayed before a touch, and up");
		devices.touchAvailable = false;
		check(!virtualGamepad.visible, "touch unavailable: the buttons aren't displayed");
		devices.touchAvailable = true;
		frame([TouchDown(9, 705, 505)]);
		check(virtualGamepad.pluggedIn && gamepads.isButtonPressed(0, South) && gamepads.isButtonDown(0, South) && !virtualGamepad.right.held
			&& virtualGamepad.capturesFinger(9),
			"the first touch on a button plugs the virtual gamepad in and presses the button, and the stick doesn't claim the finger");
		frame();
		check(gamepads.isButtonDown(0, South) && !gamepads.isButtonPressed(0, South), "the next frame: down, pressed once");
		frame([TouchMove(9, 760, 505)]);
		check(!gamepads.isButtonDown(0, South) && gamepads.isButtonReleased(0, South) && !virtualGamepad.right.held,
			"sliding off releases the button, and the finger stays a button finger");
		frame([TouchMove(9, 605, 505)]);
		check(gamepads.isButtonPressed(0, West) && !gamepads.isButtonDown(0, South), "sliding onto another button presses it");
		frame([TouchMove(9, 700, 500)]);
		check(gamepads.isButtonReleased(0, West) && gamepads.isButtonPressed(0, South), "B slid onto A: B released, A pressed");
		frame([TouchUp(9, 700, 500)]);
		check(gamepads.isButtonReleased(0, South) && virtualGamepad.capturesFinger(9), "lifting releases the button, and the finger stays captured this frame");
		frame();
		check(!virtualGamepad.capturesFinger(9), "the lifted finger is free the frame after");
		frame([TouchDown(10, 100, 100)]);
		check(virtualGamepad.left.held && !gamepads.isButtonDown(0, North), "a finger on a disabled button claims the stick");
		frame([TouchUp(10, 100, 100)]);
		frame([TouchDown(11, 650, 300), TouchDown(12, 700, 500)]);
		frame([TouchUp(11, 650, 300)]);
		check(!virtualGamepad.right.held && gamepads.isButtonDown(0, South), "a stick's finger lifting doesn't pass the stick to a button finger");
		devices.gamepadConnected = true;
		frame();
		check(gamepads.isButtonReleased(0, South) && !virtualGamepad.visible, "a physical gamepad releases the virtual buttons and hides them");
		devices.gamepadConnected = false;
		frame([TouchUp(12, 700, 500)]);
		virtualGamepad.configure({buttons: [{button: East}, {button: Start}]});
		frame([TouchDown(13, 724, 460)]);
		check(gamepads.isButtonDown(0, East) && !virtualGamepad.buttons[1].placed,
			"East without a position, in the diamond 3.5 radii in from the corner; Start without one, unplaced");
		frame([TouchUp(13, 724, 460)]);

		// A tilt stick: the left stick reads the tilt past its dead zone, and the right stick's default zone is the whole window.
		virtualGamepad.tilt = tilt;
		virtualGamepad.configure({left: {tilt: true}});
		frame([TouchDown(14, 100, 300)]);
		check(virtualGamepad.right.held && !virtualGamepad.left.held && gamepads.getAxis(0, LeftX) == 0,
			"a finger on the left half is assigned to the right stick; the tilt stick reads 0 before the tilt is enabled");
		frame([TouchUp(14, 100, 300)]);
		tilt.requestAccess();
		frame([TiltState(On), Tilt(10, 5, 0)]);
		var started = haxe.Timer.stamp();
		while (haxe.Timer.stamp() - started < .6) {}
		frame([Tilt(10, 5, 0)]);
		check(!tilt.calibrating && gamepads.getAxis(0, LeftX) == 0, "level read: the tilt stick reads 0 at level");
		frame([Tilt(10, 20, 0)]);
		check(near(gamepads.getAxis(0, LeftX), (.5 - .12) / (1 - .12)) && gamepads.getAxis(0, LeftY) == 0,
			"15 degrees of 30 across: 0.5, past the dead zone of 0.12");
		devices.gamepadConnected = true;
		frame();
		check(gamepads.getAxis(0, LeftX) == 0, "a physical gamepad replaces the tilt stick too");
		devices.gamepadConnected = false;
		frame([Tilt(10, 20, 0)]);
		check(virtualGamepad.pluggedIn && gamepads.getAxis(0, LeftX) > 0 && virtualGamepad.hintVisible,
			"physical gamepad unplugged: the tilt plugs the virtual gamepad in without a touch, the finger stick's hint still visible");
		var stick = virtualGamepad.left;
		check(near(stick.baseX, 90)
			&& near(stick.baseY, 510)
			&& near(stick.knobX, stick.baseX + stick.x * 60)
			&& near(stick.knobY, stick.baseY),
			"the tilt stick's base at its home, its knob pushed from the base by the tilt");
		frame([Tilt(40, 40, 0)]);
		check(near(gamepads.getAxis(0, LeftX), Math.sqrt(.5)) && near(gamepads.getAxis(0, LeftY), Math.sqrt(.5)),
			"a full tilt both ways: clamped to a circle of radius 1");
		virtualGamepad.configure({right: {tilt: true}});
		frame([Tilt(10, 20, 0), TouchDown(15, 700, 300)]);
		check(near(gamepads.getAxis(0, RightX), (.5 - .12) / (1 - .12)) && gamepads.getAxis(0, LeftX) == 0 && virtualGamepad.left.held,
			"the right stick as the tilt stick: RightX reads the tilt, a finger on the right half is assigned to the left stick");
		frame([TouchUp(15, 700, 300)]);
		virtualGamepad.configure({});
		frame([TouchDown(16, 100, 300), TouchDown(17, 700, 300)]);
		check(virtualGamepad.left.finger == 16 && virtualGamepad.right.finger == 17, "tilt disabled: the sticks' zones are the halves again");
		frame([TouchUp(16, 100, 300), TouchUp(17, 700, 300)]);
		tilt.calibrate();
		check(tilt.calibrating, "reading level again");
		tilt.releaseAccess();
		check(!tilt.calibrating, "the tilt released while level is being read: not calibrating");

		// Touch emulation: the left mouse button works as one finger, read by a second virtual gamepad.
		virtualGamepad.enabled = false;
		devices.touchAvailable = false;
		frame([MouseDown(Left, 200, 300), MouseUp(Left, 200, 300)]);
		check(touch.pressed.length == 0 && !touch.emulated, "without emulation, the left mouse button doesn't land a finger");
		var second = new VirtualGamepad(touch, window, devices, 1);
		check(!second.visible, "without touch or emulation: the buttons aren't drawn");
		touch.emulated = true;
		check(second.visible && second.hintVisible && !touch.available, "with emulation: drawn, and touch still unavailable");
		frame([MouseDown(Left, 200, 300)]);
		second.poll();
		check(touch.isFingerPressed(Touch.EMULATED_FINGER)
			&& near(touch.getX(Touch.EMULATED_FINGER), 200), "a left press lands the finger at the pointer");
		check(second.pluggedIn && second.left.held && second.left.finger == Touch.EMULATED_FINGER,
			"the press plugs it in, and the left stick claims the finger");
		frame([MouseMove(260, 300)]);
		second.poll();
		check(near(touch.getX(Touch.EMULATED_FINGER), 260)
			&& second.left.x > 0, "the mouse moving moves the finger, and the stick reads it");
		frame([MouseUp(Left, 260, 300)]);
		second.poll();
		check(touch.isFingerReleased(Touch.EMULATED_FINGER)
			&& touch.fingers.length == 0
			&& !second.left.held, "releasing the left button lifts the finger");
		frame([MouseDown(Right, 200, 300), MouseUp(Right, 200, 300)]);
		check(touch.pressed.length == 0, "the right button doesn't land a finger");
		frame([MouseDown(Left, 200, 300)]);
		touch.emulated = false;
		frame();
		check(touch.isFingerReleased(Touch.EMULATED_FINGER)
			&& touch.fingers.length == 0, "disabled while down: the finger lifts at the next poll");
		devices.touchAvailable = true;
		touch.emulated = true;
		frame([TouchDown(20, 100, 100), MouseDown(Left, 500, 300)]);
		check(touch.fingers.length == 2, "with touch: a touch and the left mouse button both work as fingers");
		frame([TouchUp(20, 100, 100), MouseUp(Left, 500, 300)]);
		touch.emulated = false;
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
