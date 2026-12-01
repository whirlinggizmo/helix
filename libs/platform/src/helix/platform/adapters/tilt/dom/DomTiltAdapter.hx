package helix.platform.adapters.tilt.dom;

import helix.platform.ITilt;
import helix.platform.TiltStatus;
import helix.platform.adapters.shared.EventStream;
import helix.platform.adapters.shared.dom.DomListeners;
import js.Browser;

/** Provides `ITilt` in a browser page: the device's orientation (deviceorientation), requested at the next tap where the browser
	requires permission (iOS, and Chrome on Android). */
class DomTiltAdapter implements ITilt {
	final stream:EventStream;
	final answering:Void->Void;
	// The readings' listener while they're requested, and the tap's while waiting to request.
	final reading = new DomListeners();
	final asking = new DomListeners();
	var listening = false;
	var waiting = false;
	// The request's responses, called at the poll that delivers its outcome, once: done for the first reading, failed for a refusal.
	var whenDone:Null<Void->Void>;
	var whenFailed:Null<String->Void>;
	var answers:Array<Void->Void> = [];

	/** Creates the tilt, off until `requestAccess`.

		@param options  The events adapter its events are delivered by. */
	public function new(options:DomTiltAdapterOptions) {
		stream = options.events.stream;
		answering = () -> {
			var due = answers;
			answers = [];
			for (answer in due)
				answer();
		};
		stream.polls.push(answering);
	}

	/** Requests the device's orientation.

		Where the browser requests permission (iOS, and Chrome on Android), permission is requested at the next tap, which displays the
		browser's prompt. A page that isn't secure doesn't receive any readings (NeedsHttps). Once the browser doesn't require
		permission, or has granted it, the status is Starting until the first reading. A second and a half without a reading, counted
		from when the page has its focus, is reported unavailable without calling `failed`, and the adapter continues listening, as a
		phone's sensor may start late. */
	public function requestAccess(?done:Void->Void, ?failed:String->Void):Bool {
		var window:Dynamic = Browser.window;
		whenDone = done;
		whenFailed = failed;
		if (window.isSecureContext == false) {
			outcome(NeedsHttps, "the page isn't secure (not HTTPS), so the browser doesn't read any orientation");
			return true;
		}
		if (window.DeviceOrientationEvent == null) {
			outcome(Unavailable, "this browser doesn't read any orientation");
			return true;
		}
		if (!Std.isOfType(window.DeviceOrientationEvent.requestPermission, js.lib.Function))
			listen();
		else
			askAtNextTap();
		return true;
	}

	function listen():Void {
		if (listening)
			return;
		listening = true;
		stream.record(TiltState(Starting));
		var window = Browser.window, read = false;
		reading.add(window, "deviceorientation", e -> {
			// A reading without numbers (a sensor starting, or a device without one) is passed over.
			if (e.beta == null || e.gamma == null)
				return;
			if (!read)
				outcome(On, null);
			read = true;
			var angle:Float = js.Syntax.code("(screen.orientation && screen.orientation.angle) || window.orientation || 0");
			stream.record(Tilt(e.beta, e.gamma, angle));
		});
		// Chrome doesn't report any readings while the page hasn't its focus, and its prompt retains the focus until the player's next
		// tap: the time is counted from then.
		var count = () -> haxe.Timer.delay(() -> if (!read && listening) stream.record(TiltState(Unavailable)), 1500);
		if (Browser.document.hasFocus())
			count();
		else {
			var focused:Dynamic->Void = null;
			focused = _ -> {
				reading.remove(focused);
				count();
			};
			reading.add(window, "focus", focused);
		}
	}

	/** Stops the readings and any request still waiting for a tap. */
	public function releaseAccess():Void {
		whenDone = null;
		whenFailed = null;
		var wanted = listening || waiting;
		reading.removeAll();
		asking.removeAll();
		listening = waiting = false;
		if (wanted)
			stream.record(TiltState(Off));
	}

	// Reports a status the request ends in, and queues its answer for the next poll; a status after the answer only reports.
	function outcome(status:TiltStatus, why:Null<String>):Void {
		stream.record(TiltState(status));
		var done = whenDone, failed = whenFailed;
		whenDone = null;
		whenFailed = null;
		if (status == On && done != null)
			answers.push(done);
		else if (status != On && failed != null)
			answers.push(() -> failed(why));
	}

	// Requests inside the next tap's own event, the only place the browser allows it to be requested. An event whose press is already
	// spent (entering fullscreen on the same tap spends it) is passed over: requested there, Chrome returns "denied" without prompting
	// the player. A failed request repeats at the next tap.
	function askAtNextTap():Void {
		var window:Dynamic = Browser.window;
		asking.removeAll();
		waiting = true;
		stream.record(TiltState(WaitingForTap));
		var tap = _ -> {
			var activation:Dynamic = js.Syntax.code("navigator.userActivation");
			if (activation != null && !activation.isActive)
				return;
			asking.removeAll();
			waiting = false;
			(window.DeviceOrientationEvent.requestPermission() : js.lib.Promise<String>).then(answer -> {
				if (answer == "granted")
					listen();
				else
					outcome(Refused, "the player refused the orientation's permission");
				return null;
			}, _ -> {
				askAtNextTap();
				return null;
			});
		};
		for (name in ["touchend", "click"])
			asking.add(window, name, tap, true);
	}

	public function dispose():Void {
		releaseAccess();
		stream.polls.remove(answering);
	}
}
