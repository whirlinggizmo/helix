import helix.raylib.Raylib.*;

/** An application writing with `Sys.println`, built for JS without `-D helix-raylib-portable-sys` by `helix.py test`: the page doesn't
	have `Sys`, as Haxe doesn't have one for JS, so the call is Haxe's error. */
class PageSys {
	static function main():Void {
		InitWindow(10, 10, "PageSys");
		Sys.println("written");
		CloseWindow();
	}
}
