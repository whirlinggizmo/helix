import helix.raylib.Raylib.*;
import helix.raylib.internal.Runtime;

/** Checks `SetWindowState` and `ClearWindowState` on `FLAG_VSYNC_HINT` over the services' `FakeWindow` and `FakeEvents`, as raylib
	5.5 applies the flag. Natively, as its desktop platform: set, it turns the window's vsync on when the flag wasn't set; cleared, it
	turns vsync off when the flag was set. Otherwise vsync stays as it is, and another flag leaves it unchanged. In a page, as its web
	platform: each logs a warning and leaves the flag and vsync as they are. Before `InitWindow` the flag is stored alone. `IsWindowState`
	reads the flag back. Executed by helix.py test on Node and natively. */
@:access(helix.raylib.internal.Runtime)
@:access(helix.raylib.modules.RCore)
class WindowStateTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function main():Void {
		var warnings:Array<String> = [];
		Runtime.logCallback = (level, text) -> if (level == LOG_WARNING) warnings.push(text);

		// Before InitWindow, the flag is stored alone.
		Runtime.window = null;
		helix.raylib.modules.RCore.configFlags = 0;
		SetWindowState(FLAG_VSYNC_HINT);
		check(helix.raylib.modules.RCore.configFlags == FLAG_VSYNC_HINT, "before the window, SetWindowState stores the flag");
		ClearWindowState(FLAG_VSYNC_HINT);
		check(helix.raylib.modules.RCore.configFlags == 0 && warnings.length == 0, "and ClearWindowState clears it, without a warning");

		// A window opened without the flag presents without vsync, as Runtime.open sets it natively.
		var window = new FakeWindow();
		window.vsync = false;
		Runtime.window = window;
		Runtime.screen = new helix.services.window.Window(window, new FakeEvents());
		SetWindowState(FLAG_WINDOW_RESIZABLE);
		check(!window.vsync && IsWindowState(FLAG_WINDOW_RESIZABLE), "another flag doesn't change vsync");
		ClearWindowState(FLAG_WINDOW_RESIZABLE);
		#if js
		SetWindowState(FLAG_VSYNC_HINT | FLAG_WINDOW_RESIZABLE);
		check(!window.vsync && !IsWindowState(FLAG_VSYNC_HINT) && IsWindowState(FLAG_WINDOW_RESIZABLE),
			"in a page, SetWindowState doesn't set the flag or vsync, and sets the other flags");
		check(warnings.join("|") == "SetWindowState(FLAG_VSYNC_HINT) not available on target platform", 'and warns as raylib\'s web platform: $warnings');
		helix.raylib.modules.RCore.configFlags |= FLAG_VSYNC_HINT;
		ClearWindowState(FLAG_VSYNC_HINT | FLAG_WINDOW_RESIZABLE);
		check(!window.vsync && IsWindowState(FLAG_VSYNC_HINT) && !IsWindowState(FLAG_WINDOW_RESIZABLE),
			"in a page, ClearWindowState doesn't clear the flag or change vsync, and clears the other flags");
		check(warnings.length == 2
			&& warnings[1] == "ClearWindowState(FLAG_VSYNC_HINT) not available on target platform", 'and warns: $warnings');
		#else
		SetWindowState(FLAG_VSYNC_HINT);
		check(window.vsync && IsWindowState(FLAG_VSYNC_HINT), "SetWindowState turns vsync on");
		ClearWindowState(FLAG_WINDOW_RESIZABLE);
		check(window.vsync, "clearing another flag doesn't change vsync");
		ClearWindowState(FLAG_VSYNC_HINT);
		check(!window.vsync && !IsWindowState(FLAG_VSYNC_HINT), "ClearWindowState turns it off");

		// As raylib's, each applies the flag only when it changes.
		window.vsync = true;
		ClearWindowState(FLAG_VSYNC_HINT);
		check(window.vsync, "ClearWindowState doesn't change vsync when the flag wasn't set");
		SetWindowState(FLAG_VSYNC_HINT);
		window.vsync = false;
		SetWindowState(FLAG_VSYNC_HINT | FLAG_WINDOW_RESIZABLE);
		check(!window.vsync, "SetWindowState doesn't change vsync when the flag was set");
		ClearWindowState(FLAG_VSYNC_HINT | FLAG_WINDOW_RESIZABLE);
		check(!window.vsync && !IsWindowState(FLAG_WINDOW_RESIZABLE), "the flags cleared together");
		check(warnings.length == 0, 'natively without a warning: $warnings');
		#end
		Runtime.logCallback = null;

		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
