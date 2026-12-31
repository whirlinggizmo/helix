import helix.gyre.Application;
import helix.gyre.ApplicationOptions;
import helix.gyre.SceneLayer2d;
import helix.gyre.Pointer;
import helix.gyre.Rectangle2d;
import helix.gyre.UiBar;
import helix.gyre.UiButton;
import helix.gyre.UiImage;
import helix.gyre.UiLabel;
import helix.gyre.UiNode;
import helix.gyre.UiPanel;
import helix.gyre.UiSlider;
import helix.gyre.UiStick;
import helix.platform.Event;
import helix.platform.MouseButton;
import SceneLayer2dTests.Scene2d;

/** Checks `Application.pointer` over the renderer tests' fakes: the mouse and a finger as the pointer, their place in design pixels in a
	window fitted, letterboxed, cut, stretched and resized, and passed to `SceneLayer2d.pick`; `present`; a press and its release over
	frames and inside one, each press ended by one release; the mouse's other buttons; the mouse and a finger pressed while the other is
	down, and a second finger; a finger lifted and landing again in one frame; the window's lost focus and hiding; a lifted finger's
	last place; the pointer tracked from the application's start, before its first read; a press as the fixed steps and `update` read
	it, paused included; and `overUi` over each kind of node, hidden, removed and nested, hovered and pressed, through a control's drag
	and its release, after a button's handler hides the UI, and in an application without any UI node; a finger a `UiStick` claims, which
	isn't the pointer, before, after and with another's landing, matching the UI's input; and the controls' presses by the UI's input as a
	finger lifts and lands again inside one frame, and as the window's lost focus and hiding release them. */
@:access(helix.gyre)
@:access(RendererTests)
@:access(SceneLayer2dTests)
class PointerTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float):Bool
		return Math.abs(a - b) < 1e-6;

	static var scene:Scene2d;
	static var pointer(get, never):Pointer;

	static function get_pointer():Pointer
		return SceneLayer2dTests.app.pointer;

	// A scene started in a design of 100 by 75 drawn at 200 by 150, the nodes its enter adds provided.
	static function started(?build:Scene2d->Void, ?options:ApplicationOptions):Scene2d {
		scene = new Scene2d();
		scene.onEnter = build;
		SceneLayer2dTests.start(scene, options);
		return scene;
	}

	// One frame delivering events.
	static function frame(?events:Array<Event>, seconds = 1 / 60):Void {
		if (events != null)
			for (e in events)
				RendererTests.events.next.push(e);
		SceneLayer2dTests.frame(seconds);
	}

	// The events at a design pixel, in framebuffer pixels.
	static function move(x:Float, y:Float):Event
		return MouseMove(x * 2, y * 2);

	static function press(x:Float, y:Float):Event
		return MouseDown(Left, x * 2, y * 2);

	static function release(x:Float, y:Float):Event
		return MouseUp(Left, x * 2, y * 2);

	static function land(id:Int, x:Float, y:Float):Event
		return TouchDown(id, x * 2, y * 2);

	static function slide(id:Int, x:Float, y:Float):Event
		return TouchMove(id, x * 2, y * 2);

	static function lift(id:Int, x:Float, y:Float):Event
		return TouchUp(id, x * 2, y * 2);

	// The pointer's state as text: its place, then each of present, down, pressed and released that is true.
	static function state():String {
		var p = pointer;
		return '${Math.round(p.x)},${Math.round(p.y)}' + (p.present ? " present" : "") + (p.down ? " down" : "") + (p.pressed ? " pressed" : "")
			+ (p.released ? " released" : "");
	}

	// Executes a frame and checks the pointer's state after it.
	static function expect(events:Array<Event>, wanted:String, message:String):Void {
		frame(events);
		check(state() == wanted, '$message: ${state()}, expected $wanted');
	}

	static function mouse():Void {
		started();
		check(state() == "0,0", "the pointer is at 0, 0 and isn't present before the first event");
		expect([move(10, 20)], "10,20 present", "the mouse moved over the window");
		expect([], "10,20 present", "and still there");
		expect([press(10, 20)], "10,20 present down pressed", "the left button pressed");
		expect([], "10,20 present down", "held");
		expect([move(30, 40)], "30,40 present down", "dragged");
		expect([MouseDown(Right, 60, 80), MouseUp(Right, 60, 80), MouseDown(Middle, 60, 80)], "30,40 present down", "the other buttons aren't the pointer's");
		expect([release(35, 45)], "35,45 present released", "released");
		expect([], "35,45 present", "and up");
		expect([MouseDown(Right, 40, 60)], "20,30 present", "another button places the pointer without pressing it");
		expect([MouseLeave], "20,30", "the mouse left, its last place remains");
		expect([move(1, 2)], "1,2 present", "and entered");
		// A press and a release inside one frame.
		expect([press(5, 6), release(5, 6)], "5,6 present pressed released", "a click inside a frame is reported whole");
		expect([], "5,6 present", "once");
		expect([press(5, 6)], "5,6 present down pressed", "pressed again");
		expect([release(5, 6), press(7, 8)], "7,8 present down pressed released", "released and pressed inside a frame");
		expect([], "7,8 present down", "down after it");
		expect([press(7, 8)], "7,8 present down", "a press while down isn't a second one");
		expect([release(7, 8)], "7,8 present released", "one release");
		expect([release(7, 8)], "7,8 present", "a release while up isn't another");
		// The mouse leaving the window while it's down: a drag continues.
		expect([press(5, 6)], "5,6 present down pressed", "pressed");
		expect([MouseLeave], "5,6 down", "down outside the window");
		expect([release(-5, 6)], "-5,6 present released", "and released there");
	}

	static function touch():Void {
		started();
		expect([land(0, 10, 20)], "10,20 present down pressed", "a finger landed");
		expect([slide(0, 15, 25)], "15,25 present down", "slid");
		expect([lift(0, 16, 26)], "16,26 present released", "lifted, present for that frame");
		expect([], "16,26", "and its last place remains, not present");
		expect([land(0, 30, 30), lift(0, 31, 31)], "31,31 present pressed released", "a tap inside a frame is reported whole");
		expect([], "31,31", "once");
		// A second finger: ignored until the first lifts, and until it lands again.
		expect([land(0, 10, 10)], "10,10 present down pressed", "the first finger");
		expect([land(1, 50, 50)], "10,10 present down", "a second finger isn't a press");
		expect([slide(1, 60, 60)], "10,10 present down", "or a move");
		expect([lift(1, 60, 60)], "10,10 present down", "or a release");
		expect([land(1, 50, 50)], "10,10 present down", "landed again");
		expect([lift(0, 10, 10)], "10,10 present released", "the first lifted");
		expect([slide(1, 55, 55)], "10,10", "the second is still ignored");
		expect([lift(1, 55, 55)], "10,10", "as it lifts too");
		expect([land(1, 50, 50)], "50,50 present down pressed", "landing again it is the pointer");
		expect([land(0, 20, 20), lift(1, 50, 50)], "50,50 present released", "a finger landing before the first lifts, inside a frame, is ignored");
		expect([lift(0, 20, 20)], "50,50", "until it lifts");
		expect([land(0, 20, 20)], "20,20 present down pressed", "a finger down");
		expect([lift(0, 20, 20), land(1, 40, 40)], "40,40 present down pressed released", "one landing after it lifts, inside a frame, is the pointer");
		expect([lift(1, 40, 40)], "40,40 present released", "and is released");
		// The same id, the smallest that isn't used, inside a frame.
		expect([land(0, 20, 20)], "20,20 present down pressed", "a finger down again");
		expect([lift(0, 20, 20), land(0, 22, 22)], "22,22 present down pressed released", "lifted and landed inside a frame");
		expect([], "22,22 present down", "is down");
		expect([lift(0, 22, 22)], "22,22 present released", "and released once");
		// A move or a lift of a finger whose landing wasn't reported.
		expect([slide(4, 70, 70)], "22,22", "a finger that didn't land isn't the pointer");
		expect([lift(4, 70, 70)], "22,22", "or a release");
	}

	static function both():Void {
		started();
		// A finger down, and the mouse moved and pressed.
		expect([land(0, 10, 10)], "10,10 present down pressed", "a finger down");
		expect([move(60, 60)], "10,10 present down", "the mouse's move is ignored");
		expect([press(60, 60)], "10,10 present down", "and its press");
		expect([lift(0, 10, 10)], "10,10 present released", "the finger's release is the press's");
		expect([], "10,10 present", "the mouse still down isn't a press");
		expect([move(61, 61)], "61,61 present", "it moves the pointer");
		expect([release(61, 61)], "61,61 present", "and its release isn't reported");
		// The mouse down, and a finger landing.
		expect([press(30, 30)], "30,30 present down pressed", "the mouse down");
		expect([land(0, 50, 50)], "30,30 present down", "a finger is ignored");
		expect([release(30, 30)], "30,30 present released", "the mouse's release is the press's");
		expect([slide(0, 55, 55)], "30,30 present", "the finger is ignored until it lifts");
		expect([lift(0, 55, 55)], "30,30 present", "to its lift");
		// Mouse events following a touch, as a browser synthesizes: the adapters don't report them, and a press isn't doubled if one is.
		expect([land(0, 50, 50), move(50, 50), press(50, 50)], "50,50 present down pressed", "a press synthesized during a touch is ignored");
		expect([release(50, 50), lift(0, 50, 50)], "50,50 present released", "and its release, so the press ends once");
		expect([], "50,50 present", "with the finger's lift");
	}

	static function focus():Void {
		started();
		expect([press(30, 30)], "30,30 present down pressed", "the mouse down");
		expect([FocusLost], "30,30 present released", "the window's lost focus releases it");
		expect([move(31, 31)], "31,31 present", "up until pressed again");
		expect([release(31, 31)], "31,31 present", "its late release isn't reported");
		expect([FocusGained, press(31, 31)], "31,31 present down pressed", "pressed again");
		expect([Hidden], "31,31 present released", "the window's hiding releases it");
		expect([release(31, 31), FocusLost], "31,31 present", "once");
		expect([Shown, MouseLeave, land(0, 10, 10)], "10,10 present down pressed", "a finger down");
		expect([FocusLost], "10,10 present released", "the lost focus releases it");
		expect([slide(0, 12, 12)], "10,10", "the finger is ignored");
		expect([lift(0, 12, 12)], "10,10", "to its lift");
		expect([press(5, 5), FocusLost], "5,5 present pressed released", "a press and the lost focus inside a frame");
		expect([FocusLost], "5,5 present", "the lost focus while up isn't a release");
		// A touch canceled is a TouchUp (ITouch's adapters).
		expect([FocusGained, land(0, 8, 8)], "8,8 present down pressed", "a finger down");
		expect([lift(0, 8, 8)], "8,8 present released", "a canceled touch releases it");
	}

	static function fitted(fit:helix.services.window.WindowFit):ApplicationOptions
		return {
			title: "pointer",
			designWidth: 100,
			designHeight: 75,
			fixedStep: .1,
			fit: fit
		};

	static function mapping():Void {
		// The window twice as wide as the design: bars of 50 design pixels at each side, at 2 framebuffer pixels each.
		var box:Rectangle2d = null;
		var scene = started(s -> {
			box = s.world.root.add(new Rectangle2d(10, 10));
			box.transform.position.set(20, 30);
		}, fitted(Keep));
		expect([move(20, 30)], "20,30 present", "in a window the design fits");
		SceneLayer2dTests.window().logicalWidth = 200;
		expect([], "-30,30 present", "the window widened, the still mouse is on the bar at its left");
		expect([MouseMove(140, 60)], "20,30 present", "and a place on the design is the design's");
		check(near(pointer.x, SceneLayer2dTests.app.window.toDesignX(140)) && near(pointer.y, SceneLayer2dTests.app.window.toDesignY(60)),
			"as toDesignX returns");
		check(scene.world.pick(pointer.x, pointer.y) == box, "SceneLayer2d.pick returns the node at the pointer's place");
		expect([MouseMove(160, 60)], "30,30 present", "beside the box");
		check(scene.world.pick(pointer.x, pointer.y) == null, "the box isn't returned");
		expect([TouchDown(0, 140, 60)], "20,30 present down pressed", "a finger is mapped too");
		check(scene.world.pick(pointer.x, pointer.y) == box, "and its node returned");
		SceneLayer2dTests.window().logicalHeight = 150;
		SceneLayer2dTests.window().ratio = 1;
		expect([TouchMove(0, 40, 60)], "20,30 present down", "in a window twice the size at a pixel ratio of 1");
		// The camera moved: the same place is passed to SceneLayer2d.pick.
		scene.world.camera.transform.position.set(60, 47.5);
		expect([TouchMove(0, 20, 40)], "10,20 present down", "the pointer isn't moved by a camera");
		check(scene.world.pick(pointer.x, pointer.y) == box, "and the node drawn there through the camera is returned");

		started(null, fitted(Stretch));
		SceneLayer2dTests.window().logicalWidth = 200;
		expect([MouseMove(200, 75)], "50,38 present", "stretched, each direction by its own scale");
		started(null, fitted(Cover));
		SceneLayer2dTests.window().logicalWidth = 200;
		expect([MouseMove(0, 0)], "0,19 present", "covering, from where its edges are cut");
	}

	static function reads():Void {
		// Tracked from the application's start: a press before the first read is down at it.
		var scene = started();
		var first = "";
		frame([press(40, 40)]);
		frame();
		scene.onUpdate = s -> {
			if (first == "")
				first = state();
		};
		frame([move(41, 41)]);
		check(first == "41,41 present down", 'first read in the middle of a frame, a press that lasts is down ($first)');
		check(SceneLayer2dTests.app.pointer == SceneLayer2dTests.app.pointer, "the pointer is one object");

		// Read before run.
		Application.createPlatform = RendererTests.fakes;
		var app = new Application({title: "early", designWidth: 100, designHeight: 75});
		var early = app.pointer;
		SceneLayer2dTests.app = RendererTests.app = app;
		app.start(new Scene2d());
		for (_ in 0...4)
			frame();
		expect([press(3, 4)], "3,4 present down pressed", "a pointer read before run");
		check(app.pointer == early, "is the application's");
		expect([], "3,4 present down", "and reads each frame's events once");

		// What the steps and update read: a press is a frame's.
		var steps = 0, updates = 0;
		scene = started();
		scene.onStep = s -> if (s.application.pointer.pressed) steps++;
		scene.onUpdate = s -> if (s.application.pointer.pressed) updates++;
		frame([press(1, 1)], .01);
		check(steps == 0 && updates == 1, "in a frame without a step due, a press is read in update alone");
		frame(null, .01);
		check(updates == 1, "once");
		frame([release(1, 1)], .01);
		frame([press(1, 1)], .22);
		check(steps == 2 && updates == 2, 'in a frame of two steps, it is read in each, and once in update ($steps, $updates)');
		frame([release(1, 1)]);
		scene.paused = true;
		frame([press(2, 2)], .3);
		check(steps == 2 && updates == 3, "in a paused frame, in update alone");
	}

	static function over(events:Array<Event>, wanted:Bool, message:String):Void {
		frame(events);
		check(pointer.overUi == wanted, message);
	}

	static function overUi():Void {
		started();
		over([move(10, 10)], false, "without any UI node, the pointer isn't over the UI");

		var group:UiNode = null,
			panel:UiPanel = null,
			button:UiButton = null,
			slider:UiSlider = null;
		started(s -> {
			panel = s.ui.add(new UiPanel());
			panel.setRectangle(10, 10, 20, 20);
			var label = s.ui.add(new UiLabel("label"));
			label.x = 40;
			label.y = 10;
			s.ui.add(new UiImage(helix.gyre.ResourceHandle.none)).setRectangle(40, 30, 10, 10);
			s.ui.add(new UiBar()).setRectangle(60, 30, 10, 10);
			group = s.ui.add(new UiNode());
			group.setRectangle(0, 40, 100, 35);
			button = group.add(new UiButton("b"));
			button.setRectangle(10, 5, 10, 10);
			slider = group.add(new UiSlider(0, 1));
			slider.setRectangle(40, 5, 20, 10);
		});
		check(!pointer.overUi, "a pointer that hasn't been placed isn't over the UI");
		over([move(15, 15)], true, "hovering over a panel");
		over([], true, "on each frame");
		panel.visible = false;
		check(!pointer.overUi, "a panel hidden isn't under it, at once");
		panel.visible = true;
		panel.x = 50;
		check(!pointer.overUi, "or one moved away");
		panel.x = 10;
		check(pointer.overUi, "or moved back");
		over([move(30, 15)], false, "a panel's right edge is outside it");
		over([move(42, 12)], false, "a label doesn't count");
		over([move(45, 35)], false, "or an image");
		over([move(65, 35)], false, "or a bar");
		over([move(5, 70)], false, "or a node that groups others");
		over([move(15, 50)], true, "a button counts");
		over([move(50, 50)], true, "and a slider");
		button.enabled = false;
		over([move(15, 50)], true, "a disabled button receives the press without acting, so it counts");
		button.enabled = true;
		group.visible = false;
		check(!pointer.overUi, "a control under a hidden node doesn't");
		group.visible = true;
		button.visible = false;
		check(!pointer.overUi, "or a hidden control");
		button.visible = true;
		over([MouseLeave], false, "a mouse outside the window isn't over the UI");

		// Pressed and released over a panel, and off it.
		over([press(15, 15)], true, "pressed over a panel");
		over([move(5, 35)], false, "a press on a panel isn't a drag: off the panel it isn't over the UI");
		over([move(15, 15)], true, "and on it again it is");
		over([release(15, 15)], true, "as it is released");
		over([press(5, 35)], false, "a press off the UI");
		over([move(50, 50)], true, "dragged over a slider is over it");
		over([move(5, 35)], false, "and off it, as the slider isn't dragged");
		over([release(5, 35)], false, "released");

		// A drag of each control, off it.
		over([press(50, 50)], true, "a slider pressed");
		over([move(50, 20)], true, "its drag is over the UI wherever the pointer is");
		over([MouseLeave], true, "outside the window too");
		over([move(90, 20)], true, "each frame");
		over([release(90, 20)], true, "through the frame it ends");
		check(pointer.released, "which reads its release");
		over([], false, "and not after it");
		over([press(50, 50)], true, "a slider pressed");
		over([move(90, 20)], true, "dragged off");
		over([release(90, 20), press(90, 20)], true, "released and pressed inside a frame");
		over([], true, "which the slider reads as one drag");
		check(slider.grabbedBy != -2, "still dragged");
		over([release(90, 20)], true, "to its release");
		over([press(15, 50)], true, "a button pressed");
		over([move(90, 20)], true, "and dragged off");
		slider.enabled = false;
		over([release(90, 20)], true, "to its release");
		over([], false, "and after");
		over([press(50, 50)], true, "a disabled slider pressed");
		over([move(90, 20)], false, "isn't dragged");
		over([release(90, 20)], false, "or released");
		slider.enabled = true;
		over([press(15, 50)], true, "a button pressed, then disabled or removed");
		button.enabled = false;
		over([move(90, 20)], true, "remains the press's until it's released");
		group.remove(button);
		over([], true, "removed too");
		over([release(90, 20)], true, "to the release");
		over([], false, "and not after it");
		group.add(button);
		button.enabled = true;
		over([press(15, 50)], true, "a button pressed");
		over([FocusLost], true, "the lost focus's release is the drag's");
		over([move(90, 20)], false, "and ends it");

		// A finger.
		over([land(0, 15, 15)], true, "a finger on a panel");
		over([lift(0, 15, 15)], true, "through the frame it lifts");
		over([], false, "a lifted finger isn't over anything");
		over([land(0, 50, 50), lift(0, 50, 50)], true, "a tap on a slider inside a frame");
		over([], false, "for that frame");
		over([land(0, 90, 20)], false, "a finger off the UI");
		over([land(1, 15, 15)], false, "a second finger on a panel isn't the pointer");
		over([lift(0, 90, 20), lift(1, 15, 15)], false, "lifted");

		// The controls the pointer covers with one over another: the topmost is the one dragged.
		var cover = scene.ui.add(new UiButton(""));
		cover.setRectangle(35, 40, 60, 30);
		cover.enabled = false;
		over([press(50, 50)], true, "a disabled button over a slider");
		over([move(50, 20)], false, "receives the press in its place, so the slider isn't dragged");
		over([release(50, 20)], false, "released");
	}

	static function handlers():Void {
		var menu:UiPanel = null, button:UiButton = null;
		var read = "";
		started(s -> {
			menu = s.ui.add(new UiPanel());
			menu.setRectangle(10, 10, 60, 40);
			button = menu.add(new UiButton("play"));
			button.setRectangle(5, 5, 20, 10);
			button.onPress = () -> menu.visible = false;
		});
		scene.onUpdate = s -> {
			var p = s.application.pointer;
			read = (p.pressed ? "pressed " : "") + (p.released ? "released " : "") + p.overUi;
		};
		frame([press(20, 20)]);
		check(read == "pressed true", "a menu's button pressed");
		frame([release(20, 20)]);
		check(!menu.visible && read == "released true", 'its handler hid the menu before update, which still reads the release over the UI ($read)');
		frame();
		check(read == "false", "and the next frame doesn't");
		// A panel pressed that the scene's code hides before another part of it reads the pointer.
		menu.visible = true;
		button.visible = false;
		scene.onStep = s -> menu.visible = false;
		frame([press(60, 40)], .11);
		check(!menu.visible && read == "pressed true", 'a press on a panel reads over the UI after a step hides it ($read)');
		scene.onStep = null;
		frame([release(60, 40)]);
		check(read == "released false", "and its release, with the panel hidden, doesn't");
		button.visible = true;
		menu.visible = true;
		frame([press(20, 20), release(20, 20)]);
		check(!menu.visible && read == "pressed released true", 'a click inside a frame reads over the UI too ($read)');
		frame();
		check(read == "false", "for that frame");
		// A panel pressed that the scene's code hides before another part of it reads the pointer.
		menu.visible = true;
		button.visible = false;
		scene.onStep = s -> menu.visible = false;
		frame([press(60, 40)], .11);
		check(!menu.visible && read == "pressed true", 'a press on a panel reads over the UI after a step hides it ($read)');
		scene.onStep = null;
		frame([release(60, 40)]);
		check(read == "released false", "and its release, with the panel hidden, doesn't");
		button.visible = true;
		menu.visible = true;
		frame([land(0, 20, 20), lift(0, 20, 20)]);
		check(!menu.visible && read == "pressed released true", 'and a tap ($read)');
		frame();
		// A menu whose button changes the scene: the press's drag ends with its release in the next scene.
		menu.visible = true;
		frame([press(20, 20)]);
		var next = new Scene2d();
		var nextRead = "";
		next.onUpdate = s -> nextRead = '${s.application.pointer.released} ${s.application.pointer.overUi}';
		SceneLayer2dTests.app.changeScene(next);
		frame();
		frame();
		check(nextRead == "false true", 'a drag begun in the scene before ($nextRead)');
		frame([release(20, 20)]);
		check(nextRead == "true true", "is its control's through its release");
		frame();
		check(nextRead == "false false", "and ends");
	}

	static function sticks():Void {
		var stick:UiStick = null, pad:UiButton = null, slider:UiSlider = null;
		started(s -> {
			stick = s.ui.add(new UiStick("left", "right", "up", "down"));
			stick.setRectangle(0, 25, 50, 50);
			pad = s.ui.add(new UiButton(""));
			pad.setRectangle(10, 30, 10, 10);
			slider = s.ui.add(new UiSlider(0, 1));
			slider.setRectangle(30, 30, 10, 10);
		});
		// The mouse.
		over([move(30, 50)], false, "a stick isn't the UI for the mouse");
		expect([press(30, 50)], "30,50 present down pressed", "which presses through it");
		check(!pointer.overUi && stick.grabbedBy == -2, "and isn't claimed by it");
		expect([release(30, 50)], "30,50 present released", "released");
		expect([MouseLeave], "30,50", "and outside the window");
		// The stick's finger alone.
		expect([land(0, 20, 60)], "30,50", "a finger a stick claims isn't the pointer");
		check(stick.grabbedBy == 0 && !pointer.overUi, "the stick has it");
		expect([slide(0, 90, 10)], "30,50", "or as it drags off the stick");
		expect([], "30,50", "or stays there");
		expect([lift(0, 90, 10)], "30,50", "or lifts");
		expect([land(0, 20, 60), lift(0, 20, 60)], "30,50", "or taps inside a frame");
		expect([land(0, 70, 10), slide(0, 20, 60)], "30,50", "or lands beside the stick and slides onto it inside a frame, which the stick claims");
		check(stick.grabbedBy == 0, "as it did");
		expect([lift(0, 20, 60)], "30,50", "to its lift");
		expect([land(0, 20, 60), slide(0, 70, 10)], "70,10 present down pressed", "one that slides off inside the frame isn't claimed, and is the pointer");
		check(stick.grabbedBy == -2, "as the stick reads it");
		expect([slide(0, 20, 60)], "20,60 present down", "and stays it over the stick");
		check(!pointer.overUi, "which isn't the UI for it");
		expect([lift(0, 20, 60)], "20,60 present released", "to its lift");
		expect([], "20,60", "up");
		// The stick's finger first, then a tap.
		frame([land(0, 20, 60)]);
		expect([land(1, 80, 20)], "80,20 present down pressed", "a second finger is the pointer while the first steers");
		expect([slide(0, 5, 5)], "80,20 present down", "the stick's finger doesn't move it");
		expect([lift(1, 80, 20)], "80,20 present released", "it is released as it lifts");
		expect([slide(0, 6, 6)], "80,20", "and isn't present after");
		expect([land(1, 70, 30)], "70,30 present down pressed", "it taps again");
		expect([lift(0, 6, 6)], "70,30 present down", "the stick's finger lifting doesn't release it");
		expect([lift(1, 70, 30)], "70,30 present released", "its own lift does");
		// A tap first, then the stick's finger.
		expect([land(0, 80, 20)], "80,20 present down pressed", "a finger off the stick is the pointer");
		expect([land(1, 20, 60)], "80,20 present down", "and stays it as the stick claims another");
		check(stick.grabbedBy == 1, "the stick has the other");
		expect([lift(0, 80, 20)], "80,20 present released", "released");
		expect([slide(1, 60, 10)], "80,20", "the stick's isn't the pointer after it");
		expect([land(0, 50, 10)], "50,10 present down pressed", "a new tap is");
		expect([lift(0, 50, 10), lift(1, 60, 10)], "50,10 present released", "both lifted");
		// Both in one frame, in either order.
		expect([land(0, 20, 60), land(1, 80, 20)], "80,20 present down pressed", "both landing inside a frame, the stick's first");
		expect([lift(0, 20, 60), lift(1, 80, 20)], "80,20 present released", "and lifting");
		expect([land(0, 70, 20), land(1, 20, 60)], "70,20 present down pressed", "or the tap first");
		expect([lift(0, 70, 20)], "70,20 present released", "released");
		expect([land(0, 60, 20), lift(0, 60, 20)], "60,20 present pressed released", "a tap inside a frame as the stick is used");
		frame([lift(1, 20, 60)]);
		// A stick already held.
		frame([land(0, 20, 60)]);
		expect([land(1, 25, 65)], "25,65 present down pressed", "a finger landing on a stick another finger is on isn't claimed, so it is the pointer");
		check(!pointer.overUi && stick.grabbedBy == 0, "over the world");
		expect([lift(0, 20, 60), lift(1, 25, 65)], "25,65 present released", "lifted");
		expect([land(0, 20, 60), land(1, 25, 65)], "25,65 present down pressed", "two landing on a stick inside a frame: the first is the stick's");
		check(stick.grabbedBy == 0, "which has it");
		frame([lift(1, 25, 65)]);
		expect([lift(0, 20, 60), land(1, 22, 62)], "22,62 present down pressed", "one landing in the frame the stick's lifts isn't claimed");
		check(stick.grabbedBy == -2, "as the stick reads it");
		frame([lift(1, 22, 62)]);
		// A control over the stick.
		over([land(0, 15, 35)], true, "a button over a stick claims the press");
		check(state() == "15,35 present down pressed" && stick.grabbedBy == -2, "and its finger is the pointer");
		over([slide(0, 90, 10)], true, "to the end of its drag");
		over([lift(0, 90, 10)], true, "released");
		over([land(0, 35, 35)], true, "and a slider's");
		over([lift(0, 35, 35)], true, "released");
		pad.enabled = false;
		over([land(0, 15, 35)], true, "a disabled button receives the press too");
		check(pointer.down && stick.grabbedBy == -2, "in the stick's place");
		over([slide(0, 90, 10)], false, "without a drag");
		frame([lift(0, 90, 10)]);
		// A panel over a stick doesn't claim the press from it.
		var panel = scene.ui.add(new UiPanel());
		panel.setRectangle(0, 25, 50, 50);
		frame([land(0, 20, 60)]);
		check(stick.grabbedBy == 0 && !pointer.down && !pointer.pressed, "a stick under a panel claims the finger, as UiInput decides");
		frame([lift(0, 20, 60)]);
		panel.dispose();
		// A hidden stick.
		stick.visible = false;
		expect([land(0, 20, 60)], "20,60 present down pressed", "a hidden stick doesn't claim a finger");
		stick.visible = true;
		expect([lift(0, 20, 60)], "20,60 present released", "lifted");
		// The mouse, while a finger steers.
		frame([land(0, 20, 60)]);
		expect([press(70, 10)], "70,10 present down pressed", "the mouse is the pointer while a finger steers");
		expect([release(70, 10)], "70,10 present released", "released");
		frame([lift(0, 20, 60), MouseLeave]);
		agreement(stick);
	}

	// Random landings, slides, lifts, lifts with a landing after them in the frame, and the window's lost focus and hiding, of three fingers
	// over two overlapping sticks, a button and a panel: a finger that lands is the pointer's press only when UiInput's decision for it
	// isn't a stick, and a stick has a finger only while that finger is down since it last landed.
	static function agreement(stick:UiStick):Void {
		var second = scene.ui.add(new UiStick("l2", "r2", "u2", "d2"));
		second.setRectangle(30, 40, 60, 30);
		// Not drawn, as the stand-in GPU draws pixel by pixel.
		SceneLayer2dTests.app.hidden = true;
		var random = new helix.math.Random(7);
		var down = [false, false, false], xs = [0., 0., 0.], ys = [0., 0., 0.];
		// Whether each finger down was released by the window's lost focus or hiding.
		var ended = [false, false, false];
		var pointerFinger = -1;
		var claimed = 0, pressed = 0, again = 0, claimedAgain = 0, endings = 0;
		for (_ in 0...6000) {
			var events = [], landed = [];
			// The lost focus or hiding, after the lifts and slides of some fingers and before any of the frame's landings.
			var endAt = random.nextFloat() < .05 ? Std.int(random.nextFloat() * 3) : -1;
			for (id in 0...3) {
				if (id == endAt && landed.length == 0) {
					events.push(random.nextFloat() < .5 ? FocusLost : Hidden);
					for (other in 0...3)
						ended[other] = down[other];
					endings++;
				}
				if (random.nextFloat() < .6)
					continue;
				xs[id] = Std.int(random.nextFloat() * 100);
				ys[id] = Std.int(random.nextFloat() * 75);
				var lands = !down[id];
				if (down[id]) {
					if (random.nextFloat() < .4)
						events.push(slide(id, xs[id], ys[id]));
					else {
						events.push(lift(id, xs[id], ys[id]));
						down[id] = ended[id] = false;
						lands = random.nextFloat() < .4;
						if (lands) {
							again++;
							xs[id] = Std.int(random.nextFloat() * 100);
							ys[id] = Std.int(random.nextFloat() * 75);
						}
					}
				}
				if (lands) {
					events.push(land(id, xs[id], ys[id]));
					landed.push(id);
					down[id] = true;
					if (random.nextFloat() < .3) {
						xs[id] = Std.int(random.nextFloat() * 100);
						events.push(slide(id, xs[id], ys[id]));
					}
				}
			}
			frame(events);
			// The first finger landing that a stick didn't claim, when the pointer is up as it lands.
			var released = false, began = false;
			for (event in events)
				switch event {
					case TouchUp(id, _, _) if (id == pointerFinger):
						released = true;
						pointerFinger = -1;
					case FocusLost | Hidden:
						released = released || pointerFinger >= 0;
						pointerFinger = -1;
					case TouchDown(id, _, _):
						if (stick.grabbedBy == id || second.grabbedBy == id) {
							claimed++;
							for (other in events)
								switch other {
									case TouchUp(lifted, _, _) if (lifted == id):
										claimedAgain++;
									case _:
								}
						} else if (pointerFinger < 0) {
							pointerFinger = id;
							began = true;
						}
					case _:
				}
			for (s in [stick, second])
				check(s.grabbedBy < 0 || (down[s.grabbedBy] && !ended[s.grabbedBy]), "a stick has a finger that's down");
			check(pointer.down == (pointerFinger >= 0)
				&& pointer.released == released
				&& pointer.pressed == began, "a press lasts while its finger is down");
			if (pointerFinger >= 0) {
				check(near(pointer.x, xs[pointerFinger]) && near(pointer.y, ys[pointerFinger]),
					'the pointer is the first finger a stick doesn\'t claim (${pointer.x}, ${pointer.y})');
				if (pointer.pressed)
					pressed++;
			}
		}
		check(claimed > 100 && pressed > 100 && again > 100 && claimedAgain > 100 && endings > 100,
			'fingers were claimed and pressed, landed again and were released by the window ($claimed, $pressed, $again, $claimedAgain, $endings)');
	}

	// A finger that lifts and lands again under the same id inside one frame, and the window's lost focus and hiding, as the UI's input
	// reads them.
	static function controls():Void {
		var first:UiButton = null,
			second:UiButton = null,
			slider:UiSlider = null,
			stick:UiStick = null;
		var firsts = 0, seconds = 0;
		started(s -> {
			first = s.ui.add(new UiButton(""));
			first.setRectangle(0, 0, 20, 20);
			first.onPress = () -> firsts++;
			first.action = "jump";
			second = s.ui.add(new UiButton(""));
			second.setRectangle(30, 0, 20, 20);
			second.onPress = () -> seconds++;
			slider = s.ui.add(new UiSlider(0, 1));
			slider.setRectangle(60, 0, 40, 10);
			stick = s.ui.add(new UiStick("left", "right", "up", "down"));
			stick.setRectangle(0, 40, 50, 35);
		});
		var actions = SceneLayer2dTests.app.actions;

		// Lifted and landed again inside a frame.
		frame([land(0, 10, 10)]);
		frame([lift(0, 10, 10), land(0, 40, 10)]);
		check(firsts == 1 && first.grabbedBy == -2, "a finger lifting over a button as it lands again presses the button");
		check(second.grabbedBy == 0, "and is down on the button it lands on");
		frame();
		check(second.grabbedBy == 0 && second.hovered && !first.hovered, "still down on the next frame");
		frame([lift(0, 40, 10)]);
		check(firsts == 1 && seconds == 1 && second.grabbedBy == -2, "and pressed as the finger lifts");
		frame([land(0, 10, 10)]);
		frame([lift(0, 10, 10), land(0, 12, 10)]);
		check(firsts == 2 && first.grabbedBy == 0 && actions.isDown("jump"), "landing again on the same button, the button is pressed and held");
		frame();
		check(first.grabbedBy == 0 && actions.isDown("jump"), "still");
		frame([slide(0, 25, 10)]);
		frame([lift(0, 25, 10), land(0, 12, 10)]);
		check(firsts == 2 && first.grabbedBy == 0, "a finger lifting off a button as it lands again doesn't press the button it leaves");
		frame([lift(0, 12, 10), land(0, 80, 60)]);
		check(firsts == 3 && first.grabbedBy == -2 && !actions.isDown("jump"), "a finger landing off the button presses it and isn't down on it");
		frame([slide(0, 81, 60)]);
		check(pointer.down && !pointer.overUi, "and the pointer's new press isn't the button's drag");
		frame([lift(0, 81, 60)]);
		frame([land(0, 10, 10), lift(0, 10, 10), land(0, 40, 10)]);
		check(firsts == 4 && second.grabbedBy == 0, "a tap and a landing inside a frame");
		frame([lift(0, 40, 10), land(0, 80, 5)]);
		check(seconds == 2 && slider.grabbedBy == 0 && near(slider.value, .5), "from a button onto a slider");
		frame([lift(0, 100, 5), land(0, 40, 10)]);
		check(near(slider.value, 1) && slider.grabbedBy == -2 && second.grabbedBy == 0, "which is set to where the finger lifts");
		frame([lift(0, 60, 60), land(0, 20, 60)]);
		check(seconds == 2 && stick.grabbedBy == 0 && !pointer.down, "onto a stick");
		frame([slide(0, 80, 60)]);
		check(actions.isDown("right") && !pointer.down, "which the finger moves");
		frame([lift(0, 80, 60), land(0, 20, 60)]);
		check(stick.grabbedBy == 0 && !actions.isDown("right") && !pointer.down && !pointer.pressed, "again onto the stick, from its center");
		frame([lift(0, 20, 60), land(0, 40, 10)]);
		check(stick.grabbedBy == -2 && second.grabbedBy == 0 && pointer.down, "and from it onto a button");
		frame([lift(0, 60, 60)]);
		frame([land(0, 20, 60), lift(0, 20, 60), land(0, 90, 60)]);
		check(stick.grabbedBy == -2 && pointer.down && pointer.pressed, "a tap on a stick, then a landing off it inside a frame, is the pointer");
		frame([lift(0, 90, 60)]);

		// The window's lost focus and hiding.
		firsts = seconds = 0;
		for (ending in [FocusLost, Hidden]) {
			frame([press(10, 10)]);
			check(first.grabbedBy == -1 && actions.isDown("jump"), "a button held by the mouse");
			frame([ending]);
			check(first.grabbedBy == -2 && !actions.isDown("jump") && actions.isReleased("jump"), 'is released by $ending');
			frame([release(10, 10)]);
			check(firsts == 0, "without a press, also as the mouse's button is released later");
			frame([press(10, 10)]);
			frame([release(10, 10)]);
			check(firsts == 1, "and pressed again after");
			frame([press(10, 10), ending]);
			check(first.grabbedBy == -2, "pressed and released by it inside a frame");
			frame([release(10, 10)]);
			check(firsts == 1, "it isn't pressed");
			frame([press(10, 10)]);
			frame([release(10, 10), ending]);
			check(firsts == 2 && first.grabbedBy == -2, "a click that ended before it inside the frame is a press");
			frame([press(10, 10)]);
			frame([ending, press(40, 10)]);
			check(first.grabbedBy == -2 && second.grabbedBy == -1, "a press after it inside the frame begins");
			frame([release(60, 60)]);
			firsts = 0;

			frame([land(0, 20, 60), land(1, 40, 10)]);
			frame([slide(0, 80, 60)]);
			check(actions.isDown("right") && second.grabbedBy == 1, "fingers on a stick and a button");
			frame([ending]);
			check(stick.grabbedBy == -2 && second.grabbedBy == -2 && actions.getValue("right") == 0, "are both released");
			frame([slide(0, 81, 60), slide(1, 10, 10)]);
			check(stick.grabbedBy == -2 && first.grabbedBy == -2 && actions.getValue("right") == 0, "and ignored while they slide");
			check(!first.hovered, "without hovering");
			frame([lift(0, 81, 60), lift(1, 40, 10)]);
			check(seconds == 0 && firsts == 0, "to their lifts");
			frame([land(0, 20, 60), land(1, 40, 10)]);
			check(stick.grabbedBy == 0 && second.grabbedBy == 1, "until they land again");
			frame([lift(0, 20, 60), lift(1, 40, 10)]);
			check(seconds == 1, "and press");
			seconds = 0;
			frame([land(0, 20, 60)]);
			frame([ending, land(1, 22, 60)]);
			check(stick.grabbedBy == 1 && !pointer.down, "a finger landing after it, inside the frame, on the stick it released");
			frame([lift(0, 20, 60), lift(1, 22, 60)]);
			frame([land(0, 60, 5)]);
			var value = slider.value;
			frame([ending, slide(0, 100, 5)]);
			check(slider.value == value && slider.grabbedBy == -2, "a slider's value remains");
			frame([lift(0, 100, 5)]);
		}
	}

	// Buttons, sliders and sticks over one another by their z indices: the UI's input and the pointer agree on the one drawn last.
	static function order():Void {
		var low:UiButton = null,
			high:UiButton = null,
			group:UiNode = null,
			under:UiStick = null,
			over:UiStick = null;
		var lows = 0, highs = 0;
		started(s -> {
			high = s.ui.add(new UiButton(""));
			high.setRectangle(0, 0, 20, 20);
			high.onPress = () -> highs++;
			group = s.ui.add(new UiNode());
			low = group.add(new UiButton(""));
			low.setRectangle(0, 0, 20, 20);
			low.onPress = () -> lows++;
			over = s.ui.add(new UiStick("left", "right", "up", "down"));
			over.setRectangle(0, 40, 30, 30);
			under = s.ui.add(new UiStick("left", "right", "up", "down"));
			under.setRectangle(0, 40, 30, 30);
		});
		var click = () -> {
			frame([press(10, 10)]);
			frame([release(10, 10)]);
		};
		click();
		check(lows == 1 && highs == 0, "of equal z indices, the button added last is pressed");
		high.zIndex = 1;
		click();
		check(lows == 1 && highs == 1, "a button of a greater z index is pressed instead");
		group.zIndex = 2;
		click();
		check(lows == 2 && highs == 1, "a z index is added to those of the nodes under it");
		low.zIndex = -1;
		click();
		check(lows == 3 && highs == 1, "and of equal sums, the last in the tree is pressed");
		low.zIndex = -2;
		click();
		check(lows == 3 && highs == 2, "a negative z index places a button under the others");
		low.enabled = false;
		low.zIndex = 0;
		click();
		check(lows == 3 && highs == 2, "a disabled button over another receives its press");
		over.zIndex = 1;
		frame([land(0, 15, 55)]);
		check(over.grabbedBy == 0 && under.grabbedBy == -2 && !pointer.down, "a finger is on the stick of the greater z index");
		frame([land(1, 16, 55)]);
		check(under.grabbedBy == 1 && !pointer.down, "and a second one on the stick under it");
		frame([lift(0, 15, 55), lift(1, 16, 55)]);
	}

	// The first finger as the mouse's left button for the actions: a tap is a click, and a finger on a control is the control's alone.
	static function clicks():Void {
		var panel:UiPanel = null,
			button:UiButton = null,
			slider:UiSlider = null,
			stick:UiStick = null;
		started(s -> {
			panel = s.ui.add(new UiPanel());
			panel.setRectangle(60, 40, 20, 20);
			button = s.ui.add(new UiButton(""));
			button.setRectangle(0, 0, 20, 20);
			slider = s.ui.add(new UiSlider(0, 1));
			slider.setRectangle(30, 0, 20, 10);
			stick = s.ui.add(new UiStick("left", "right", "up", "down"));
			stick.setRectangle(0, 40, 30, 30);
		});
		var actions = SceneLayer2dTests.app.actions;
		actions.bind("fire", Mouse(Left));
		actions.bind("aim", Mouse(Right));
		var is = (down:Bool, pressed:Bool, released:Bool, message:String) -> {
			check(actions.isDown("fire") == down
				&& actions.isPressed("fire") == pressed
				&& actions.isReleased("fire") == released, message);
			check(!actions.isDown("aim") && !actions.isPressed("aim"), message + ", and isn't the right button");
		};
		frame();
		is(false, false, false, "without a finger the button is up");
		frame([land(0, 50, 30)]);
		is(true, true, false, "a finger landing presses it");
		frame([slide(0, 55, 30)]);
		is(true, false, false, "and it stays down");
		frame([land(1, 52, 32)]);
		is(true, false, false, "a second finger doesn't press it again");
		frame([lift(1, 52, 32)]);
		is(true, false, false, "or release it");
		frame([lift(0, 55, 30)]);
		is(false, false, true, "the first one lifting does");
		frame();
		is(false, false, false, "for a frame");
		frame([land(0, 50, 30), lift(0, 50, 30)]);
		is(false, true, true, "a tap inside a frame is a press and a release");
		frame();
		is(false, false, false, "and ends");
		frame([land(0, 70, 50)]);
		is(true, true, false, "on a panel it is a click, as the mouse's is");
		check(pointer.overUi, "over the UI");
		frame([lift(0, 70, 50)]);
		for (at in [[10, 10], [40, 5], [15, 55]]) {
			frame([land(0, at[0], at[1])]);
			is(false, false, false, 'a finger landing on a control at ${at[0]}, ${at[1]} is the control\'s');
			frame([slide(0, 50, 30)]);
			is(false, false, false, "also as it slides off it");
			frame([lift(0, 50, 30)]);
			is(false, false, false, "and lifts");
		}
		frame([land(0, 15, 55), land(1, 50, 30)]);
		is(true, true, false, "beside a finger on a stick, another one is the button");
		check(stick.grabbedBy == 0, "and the stick has its own");
		frame([lift(1, 50, 30)]);
		is(false, false, true, "until it lifts");
		frame([lift(0, 15, 55)]);
		for (ending in [FocusLost, Hidden]) {
			frame([land(0, 50, 30)]);
			frame([ending]);
			is(false, false, true, '$ending releases it');
			frame([lift(0, 50, 30)]);
			is(false, false, false, "once");
		}
		frame([press(50, 30)]);
		is(true, true, false, "the mouse's button is as it was");
		frame([release(50, 30)]);
		is(false, false, true, "to its release");
	}

	static function main():Void {
		mouse();
		touch();
		both();
		focus();
		mapping();
		reads();
		overUi();
		handlers();
		sticks();
		controls();
		order();
		clicks();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
