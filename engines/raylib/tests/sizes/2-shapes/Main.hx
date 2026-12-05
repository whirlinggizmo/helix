// helix-raylib's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one 2D shapes: a rectangle, a circle, a line and a triangle.
import helix.raylib.Raylib.*;
import helix.raylib.Vector2;

/** An application written in raylib on helix-raylib, as a game in raylib would be. */
@:adds("helix.math.Vector2", "helix.math.Vector3", "helix.raylib.internal.Sprites", "helix.raylib.modules.RRlgl", "helix.raylib.modules.RShapes",
	"helix.services.images.ImageData")
class Main {
	static function main():Void {
		InitWindow(800, 450, "sizes");
		while (!WindowShouldClose()) {
			BeginDrawing();
			ClearBackground(RAYWHITE);
			DrawRectangle(20, 20, 120, 60, MAROON);
			DrawCircle(220, 50, 30, DARKBLUE);
			DrawLine(20, 100, 260, 100, BLACK);
			DrawTriangle(new Vector2(300, 20), new Vector2(280, 80), new Vector2(340, 80), GOLD);
			EndDrawing();
		}
		CloseWindow();
	}
}
