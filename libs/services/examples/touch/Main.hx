import helix.math.MathTools;
import helix.platform.IEvents;
import helix.platform.IGraphics;
import helix.platform.IPollable;
import helix.platform.ISystem;
import helix.platform.ITouch;
import helix.platform.IWindow;
import helix.services.input.Touch;

/** Demonstrates Touch: every finger, by its id, as it lands, moves and lifts.

	Each finger landing and lifting is printed with where, and how many are down. The screen is dark grey while there aren't any fingers
	down, and brighter for each finger, as many as the screen accepts. The window, its events and the loop are the platform's, written
	out by hand, as an application manages them until the layer above the services does. The `quit_after_frame` option
	(`--quit_after_frame=60` natively, `?quit_after_frame=60` in a page) quits it after that frame. */
class Main {
	static inline final WAITING = 0xff1a1d26;

	static var window:IWindow;
	static var events:IEvents;
	static var touchAdapter:ITouch;
	static var graphics:IGraphics;
	static var system:ISystem;
	static final polled:Array<IPollable> = [];
	static var framesLeft = -1;
	static var touch:Touch;

	static function main():Void {
		#if js
		window = new helix.platform.adapters.window.dom.DomWindowAdapter({canvasId: "canvas"});
		var domEvents = new helix.platform.adapters.events.dom.DomEventsAdapter({canvasId: "canvas"});
		events = domEvents;
		touchAdapter = new helix.platform.adapters.touch.dom.DomTouchAdapter({events: domEvents});
		graphics = new helix.platform.adapters.graphics.webgl2.WebGl2GraphicsAdapter({canvasId: "canvas"});
		system = new helix.platform.adapters.system.dom.DomSystemAdapter();
		#else
		window = new helix.platform.adapters.window.sdl3.Sdl3WindowAdapter({graphics: Gl});
		graphics = new helix.platform.adapters.graphics.sokol.SokolGraphicsAdapter();
		var sdlEvents = new helix.platform.adapters.events.sdl3.Sdl3EventsAdapter();
		events = sdlEvents;
		touchAdapter = new helix.platform.adapters.touch.sdl3.Sdl3TouchAdapter({events: sdlEvents});
		system = new helix.platform.adapters.system.sdl3.Sdl3SystemAdapter();
		#end
		window.title = "helix-services: touch";
		var frames = system.getOption("quit_after_frame");
		if (frames != null)
			framesLeft = Std.parseInt(frames);
		polled.push(events);
		setup();
		#if js
		var frame:Float->Void = null;
		frame = _ -> if (tick()) js.Browser.window.requestAnimationFrame(frame) else dispose();
		js.Browser.window.requestAnimationFrame(frame);
		#else
		while (tick()) {}
		dispose();
		#end
	}

	/** Creates the touch over the events and the platform's touch. */
	static function setup():Void {
		touch = new Touch(events, touchAdapter);
		polled.push(touch);
		trace("place fingers on the screen");
	}

	/** Runs one frame: polls what responds later, then clears the screen to its color; false once the application should stop. */
	static function tick():Bool {
		for (pollable in polled)
			pollable.poll();
		for (event in events.events)
			switch event {
				case CloseRequested | GraphicsLost:
					return false;
				case _:
			}
		for (id in touch.pressed)
			trace('finger $id landed at ${Math.round(touch.getX(id))}, ${Math.round(touch.getY(id))}: ${touch.fingers.length} down');
		for (id in touch.released)
			trace('finger $id lifted at ${Math.round(touch.getX(id))}, ${Math.round(touch.getY(id))}: ${touch.fingers.length} down');
		// Each finger down adds 24 to every channel of the grey.
		var lift = MathTools.min(touch.fingers.length * 24, 200);
		var color = WAITING + (lift << 16 | lift << 8 | lift);
		graphics.beginFrame(window.framebufferWidth, window.framebufferHeight, color);
		graphics.endFrame();
		graphics.present();
		return framesLeft < 0 || --framesLeft > 0;
	}

	/** Frees what was created, in the reverse order, and closes the window where the application owns one. */
	static function dispose():Void {
		graphics.dispose();
		touchAdapter.dispose();
		events.dispose();
		if (window.canClose())
			window.close();
	}
}
