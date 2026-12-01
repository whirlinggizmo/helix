// The services' size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one an action bound to a key and a gamepad button, read each frame.
import helix.platform.adapters.events.dom.DomEventsAdapter;
import helix.platform.adapters.gamepads.dom.DomGamepadsAdapter;
import helix.platform.adapters.graphics.webgl2.WebGl2GraphicsAdapter;
import helix.platform.adapters.keyboard.dom.DomKeyboardAdapter;
import helix.platform.adapters.system.dom.DomSystemAdapter;
import helix.platform.adapters.window.dom.DomWindowAdapter;
import helix.services.config.Config;
import helix.services.input.Actions;
import helix.services.input.Gamepads;
import helix.services.input.Keyboard;
import helix.services.time.Time;

/** An application on helix-services and the libraries it is built on, constructing only what it uses, as a game built on them would. */
@:adds("helix.platform.adapters.gamepads.dom", "helix.platform.adapters.keyboard.dom", "helix.services.input")
class Main {
	static var window:DomWindowAdapter;
	static var events:DomEventsAdapter;
	static var graphics:WebGl2GraphicsAdapter;
	static var system:DomSystemAdapter;
	static var time:Time;
	static var keyboard:Keyboard;
	static var gamepads:Gamepads;
	static var actions:Actions;

	static function main():Void {
		window = new DomWindowAdapter({canvasId: "canvas"});
		events = new DomEventsAdapter({canvasId: "canvas"});
		graphics = new WebGl2GraphicsAdapter({canvasId: "canvas"});
		system = new DomSystemAdapter();
		time = new Time(system);
		time.every(1, () -> trace(time.elapsed));
		time.scale = new Config(system).getFloat("speed", 1);
		keyboard = new Keyboard(events, new DomKeyboardAdapter({events: events}));
		gamepads = new Gamepads(events, new DomGamepadsAdapter({events: events}));
		actions = new Actions([keyboard, gamepads]);
		actions.bind("jump", Keyboard(Space), Gamepad(0, South));
		var frame:Float->Void = null;
		frame = _ -> {
			events.poll();
			time.poll();
			keyboard.poll();
			gamepads.poll();
			if (actions.isPressed("jump"))
				trace("jump");
			graphics.beginFrame(window.framebufferWidth, window.framebufferHeight, 0xff0a0e18);
			graphics.endFrame();
			graphics.present();
			js.Browser.window.requestAnimationFrame(frame);
		};
		js.Browser.window.requestAnimationFrame(frame);
	}
}
