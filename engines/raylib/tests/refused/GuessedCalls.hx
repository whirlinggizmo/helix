import helix.raylib.Raylib.*;

/** An application calling refused functions with guessed arguments, which doesn't build on any target: `helix.py test` builds it for JS
	and natively and checks that each call is refused with its own message, whether provided raylib's arguments, too few, too many or the
	wrong types. */
class GuessedCalls {
	static function main():Void {
		InitWindow(320, 200, "refused");
		var pixels = LoadImageFromMemory(1, 2);
		var shader = LoadShader("glow.vs");
		var width = GetMonitorPhysicalWidth();
		TextCopy("a", "b", "c");
		CloseWindow();
	}
}
