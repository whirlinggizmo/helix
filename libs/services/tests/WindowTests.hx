import helix.services.saves.Saves;
import helix.services.window.Window;

/** Checks the services' Window over a fake platform window: without a design (the window's own size, at its pixel ratio), the framebuffer followed as it
	changes before the poll; a design preserved whole, its safe area in design pixels, scaled by a whole number, stretched, grown each
	way and covering the window, centred, and positions both ways; a resize detected for one frame; leaving fullscreen reverting to the
	windowed size and place; vsync set on the platform's window; and the window retained between runs. */
class WindowTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float):Bool
		return Math.abs(a - b) < 1e-9;

	static function main():Void {
		var events = new FakeEvents(), platformWindow = new FakeWindow();
		platformWindow.ratio = 2;
		var window = new Window(platformWindow, events);
		function frame(?list:Array<helix.platform.Event>) {
			if (list != null)
				for (e in list)
					events.next.push(e);
			events.poll();
			platformWindow.answer();
			window.poll();
		}
		frame();
		check(window.visibleWidth == 800 && window.visibleHeight == 600 && window.scaleX == 2 && window.viewportWidth == 1600,
			"without a design: the window's own size");
		check(window.pixelRatio == 2, "the platform window's pixel ratio");
		platformWindow.ratio = 1;
		check(window.viewportWidth == 800 && window.scaleX == 1 && window.toDesignX(100) == 100, "the window's framebuffer followed before the poll");
		platformWindow.ratio = 2;

		window.setDesignSize(320, 180, Keep);
		check(window.scaleX == 1600 / 320 && window.viewportWidth == 1600 && window.viewportHeight == 900 && window.viewportY == 150
			&& window.visibleX == 0 && window.visibleY == 0 && window.visibleWidth == 320,
			"keep: as large as fits whole, bars above and below");
		check(near(window.toDesignX(800), 160) && near(window.toDesignY(150), 0) && near(window.toFramebufferY(180), 1050), "positions both ways");
		check(window.safeAreaX == 0 && window.safeAreaY == 0 && window.safeAreaWidth == 320 && window.safeAreaHeight == 180,
			"without insets: the safe area is the visible area");
		platformWindow.insetLeft = platformWindow.insetRight = 44;
		platformWindow.insetTop = 100;
		check(near(window.safeAreaX, 17.6) && near(window.safeAreaY, 10) && near(window.safeAreaWidth, 284.8) && near(window.safeAreaHeight, 170),
			"the safe area in design pixels, clamped to the visible area");
		platformWindow.insetLeft = platformWindow.insetRight = platformWindow.insetTop = 0;
		window.setDesignSize(320, 180, Keep, true);
		check(window.scaleX == 5 && window.viewportWidth == 1600 && window.integerScale, "integer scale: a whole number");
		platformWindow.logicalWidth = 700;
		frame([Resized(700, 600)]);
		check(window.resized && window.scaleX == 4 && window.viewportWidth == 1280 && window.viewportX == 60, "a resize: detected, the fit redone");
		frame();
		check(!window.resized, "resized for one frame");
		window.setDesignSize(320, 180, Stretch);
		check(window.scaleX == 1400 / 320 && window.scaleY == 1200 / 180 && window.viewportX == 0, "stretch: covers the window, unevenly");
		window.setDesignSize(320, 180, Expand);
		var grown = 1200 / (1400 / 320);
		check(window.visibleWidth == 320
			&& near(window.visibleHeight, grown)
			&& near(window.visibleY, (180 - grown) / 2)
			&& window.viewportHeight == 1200,
			"expand: grown on its short side, the design centred");
		check(near(window.toDesignY(0), window.visibleY) && near(window.toFramebufferY(90), 600), "expand: positions both ways");
		window.setDesignSize(320, 180, KeepWidth);
		check(near(window.visibleHeight, grown) && window.visibleWidth == 320, "keep width: grown down and up on a taller window");
		window.setDesignSize(320, 180, KeepHeight);
		check(window.visibleHeight == 180 && window.visibleWidth == 320 && window.viewportHeight == 788 && window.viewportY == 206,
			"keep height: bars above and below on a taller window");
		window.setDesignSize(320, 180, Cover);
		check(near(window.scaleX, 1200 / 180) && near(window.visibleWidth, 210) && near(window.visibleX, 55) && window.visibleHeight == 180
			&& window.viewportWidth == 1400 && window.viewportX == 0,
			"cover: as small as covers, its sides cut off");
		window.setDesignSize(320, 180, Expand, true);
		check(window.scaleX == 4 && window.visibleWidth == 350 && window.visibleHeight == 300 && window.visibleX == -15 && window.visibleY == -60
			&& window.viewportWidth == 1400,
			"expand at a whole scale: grown by whole design pixels");
		window.setDesignSize(320, 180, Cover, true);
		check(window.scaleX == 7 && near(window.visibleWidth, 200) && window.visibleX == 60, "cover at a whole scale: the smallest that covers");
		window.setDesignSize(1600, 900, Keep, true);
		check(window.scaleX == 1400 / 1600 && window.visibleWidth == 1600, "a whole scale on a window smaller than the design: displayed smaller");

		platformWindow.left = 40;
		platformWindow.top = 30;
		frame();
		window.requestFullscreen(true);
		platformWindow.logicalWidth = 1920;
		platformWindow.logicalHeight = 1080;
		frame([Resized(1920, 1080)]);
		check(window.fullscreen, "fullscreen");
		platformWindow.full = false;
		frame();
		platformWindow.logicalWidth = 690;
		frame();
		check(platformWindow.requests.indexOf("size 700 600") >= 0, "leaving fullscreen requests the windowed size");
		frame();
		check(platformWindow.logicalWidth == 690
			&& platformWindow.requests.lastIndexOf("size 700 600") == platformWindow.requests.indexOf("size 700 600"),
			"what the window manager returned counts once the request has completed, and isn't requested again");
		platformWindow.logicalWidth = 700;
		frame();
		check(platformWindow.logicalWidth == 700 && platformWindow.logicalHeight == 600 && platformWindow.left == 40 && platformWindow.top == 30,
			"leaving fullscreen: returned to the windowed size and place");

		check(window.vsync && platformWindow.vsync, "vsync on by default");
		window.vsync = false;
		check(!window.vsync && !platformWindow.vsync, "vsync turned off on the platform's window");
		window.vsync = true;
		check(window.vsync && platformWindow.vsync, "vsync turned on again");

		var files = new FakeFileSystem();
		var saves = new Saves(files);
		window.remember(saves);
		files.poll();
		frame();
		saves.poll();
		files.poll();
		var next = new FakeWindow(), again = new Saves(files);
		var restored = new Window(next, events);
		restored.remember(again);
		files.poll();
		check(next.logicalWidth == 700 && next.left == 40 && next.top == 30 && !next.full, "the window retained between runs, and requested again");
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
