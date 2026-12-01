// helix-raylib's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one everything: every function of Raylib, Raymath, Rlgl, Raygui, Raylib6 and helix.raylib.extras an application can call, and every file reader.
import helix.raylib.Raylib.*;
import helix.raylib.extras.Textures.*;

/** helix-raylib's high-water mark: an application calling every function of `Raylib`, `Raymath`, `Rlgl`, `Raygui`, `Raylib6` and
	`helix.raylib.extras` that compiles (`Everything.calls` writes them as the application builds), and each macro function that chooses
	a reader by a constant file name (DECISIONS 29) once for each reader, so every part of helix-raylib is included. A game approaches it
	from below. It is built and measured, never executed: its calls aren't provided anything, and its files aren't there. */
@:adds("helix.math.Color", "helix.formats.deflate", "helix.formats.gif", "helix.formats.obj", "helix.formats.png", "helix.formats.qoa", "helix.formats.wav",
	"helix.geometry.Geometry2D", "helix.geometry.Aabb2D", "helix.math.DistanceField2D", "helix.platform.adapters.clipboard.dom",
	"helix.platform.adapters.export.download", "helix.math.Interpolate", "helix.math.Noise", "helix.raylib.internal.Automation",
	"helix.raylib.internal.DroppedFiles", "helix.raylib.internal.FontAtlases", "helix.raylib.internal.GuiIcons", "helix.raylib.internal.Mipmaps",
	"helix.raylib.internal.ObjModels", "helix.raylib.internal.ParShapes", "helix.raylib.internal.Stereo", "helix.raylib.internal.Waves",
	"helix.raylib.modules.RGui", "helix.raylib.modules.RGuiAsync", "helix.raylib.modules.RGuiControls", "helix.services.screenshots",
	"helix.raylib.modules.RModelsPosed", "helix.raylib.modules.RModelsMerged", "helix.raylib.modules.RModelsMasked", "helix.raylib.internal.VirtualGamepads",
	"helix.raylib.modules.RVirtualGamepad", "helix.raylib.extras.VirtualGamepadOptions", "helix.raylib.extras.VirtualStickOptions",
	"helix.raylib.extras.VirtualButtonOptions", "helix.raylib.extras.FrameStats", "helix.raylib.extras.FrameStatsStyle", "helix.raylib.extras.GuiSkin",
	"helix.services.input.VirtualButton", "helix.services.input.VirtualButtonOptions", "helix.services.input.VirtualGamepad",
	"helix.services.input.VirtualGamepadOptions", "helix.services.input.VirtualStick", "helix.services.input.VirtualStickOptions",
	"helix.raylib.modules.RLighting", "helix.raylib.modules.RMaterials", "helix.raylib.internal.LitProgram", "helix.raylib.modules.RDevice",
	"helix.platform.adapters.tilt.dom", "helix.services.input.Tilt", "helix.services.input.TiltAxis", "helix.raylib.modules.RDebug",
	"helix.raylib.modules.RGuiSkins", "helix.raylib.modules.RSprites", "helix.raylib.modules.RTextureDraws", "helix.raylib.modules.RTextureFills",
	"helix.raylib.modules.RTextureAtlases", "helix.raylib.modules.RRenderTextureFit", "helix.raylib.extras.TextureAtlas", "helix.raylib.internal.SyncLoads",
	"helix.raylib.internal.Shadows", "helix.raylib.extras.ShadowOptions", "helix.geometry.Frustum", "helix.geometry.Aabb3D",
	"helix.raylib.modules.RParticles", "helix.raylib.internal.Emitters", "helix.raylib.internal.EmitterDraws", "helix.raylib.extras.Emitter",
	"helix.raylib.extras.Emitter2D", "helix.raylib.extras.Emitter3D", "helix.raylib.extras.EmitterColorKey", "helix.raylib.extras.EmitterSizeKey")
class Main {
	static function main():Void {
		InitWindow(800, 450, "sizes");
		InitAudioDevice();
		while (!WindowShouldClose()) {
			BeginDrawing();
			Everything.calls();
			// The readers chosen by a constant name as the application builds, each once: models, images, textures, fonts, animated
			// images and waves, from files and from memory.
			LoadModelAsync("a.glb", loaded -> Everything.result = loaded);
			LoadModelAsync("a.gltf", loaded -> Everything.result = loaded);
			LoadModelAsync("a.obj", loaded -> Everything.result = loaded);
			LoadImageAsync("a.png", loaded -> Everything.result = loaded);
			LoadImageAsync("a.gif", loaded -> Everything.result = loaded);
			LoadImageFromMemoryAsync(".png", Everything.value, 0, loaded -> Everything.result = loaded);
			LoadImageFromMemoryAsync(".gif", Everything.value, 0, loaded -> Everything.result = loaded);
			LoadTextureAsync("a.png", loaded -> Everything.result = loaded);
			LoadTextureAsync("a.gif", loaded -> Everything.result = loaded);
			LoadTextureAtlasAsync("a.json", loaded -> Everything.result = loaded);
			LoadTextureAtlasAsync("a.xml", loaded -> Everything.result = loaded);
			LoadFontAsync("a.ttf", loaded -> Everything.result = loaded);
			LoadFontAsync("a.fnt", loaded -> Everything.result = loaded);
			LoadFontAsync("a.png", loaded -> Everything.result = loaded);
			LoadFontAsync("a.gif", loaded -> Everything.result = loaded);
			LoadImageAnimAsync("a.gif", [0], loaded -> Everything.result = loaded);
			LoadImageAnimAsync("a.png", [0], loaded -> Everything.result = loaded);
			LoadImageAnimFromMemoryAsync(".gif", Everything.value, 0, [0], loaded -> Everything.result = loaded);
			LoadImageAnimFromMemoryAsync(".png", Everything.value, 0, [0], loaded -> Everything.result = loaded);
			LoadWaveAsync("a.wav", loaded -> Everything.result = loaded);
			LoadWaveAsync("a.ogg", loaded -> Everything.result = loaded);
			LoadWaveAsync("a.mp3", loaded -> Everything.result = loaded);
			LoadWaveAsync("a.qoa", loaded -> Everything.result = loaded);
			LoadWaveFromMemoryAsync(".wav", Everything.value, 0, loaded -> Everything.result = loaded);
			LoadWaveFromMemoryAsync(".ogg", Everything.value, 0, loaded -> Everything.result = loaded);
			LoadWaveFromMemoryAsync(".mp3", Everything.value, 0, loaded -> Everything.result = loaded);
			LoadWaveFromMemoryAsync(".qoa", Everything.value, 0, loaded -> Everything.result = loaded);
			// An automation event list created in memory, as raylib's LoadAutomationEventList(NULL).
			Everything.result = LoadAutomationEventList(null);
			EndDrawing();
		}
		CloseWindow();
	}
}
