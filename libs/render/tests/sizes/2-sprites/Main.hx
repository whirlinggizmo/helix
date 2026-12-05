// helix-render's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one sprites: a texture created from an image in memory, drawn turned by the 2D batch.
import helix.platform.adapters.events.dom.DomEventsAdapter;
import helix.platform.adapters.graphics.webgl2.WebGl2GraphicsAdapter;
import helix.platform.adapters.window.dom.DomWindowAdapter;
import helix.render.Batch2d;
import helix.render.Renderer;
import helix.render.TextureRegion2d;
import helix.services.images.ImageData;

/** An application on helix-render and what it is built on, constructing only what it uses, as a game built on them would. */
@:adds("helix.geometry.Aabb2d", "helix.math.Matrix3", "helix.math.Matrix4", "helix.render.Batch2d", "helix.render.PlaneDrawing2d",
	"helix.render.TextureRegion2d", "helix.services.images.ImageData", "helix.services.shaders.ShaderScene", "helix.services.shaders.ShaderUniformValues",
	"helix.services.shaders.ShaderValues", "helix.services.shaders.ShaderWritten", "helix.services.shaders.compiled")
class Main {
	static var window:DomWindowAdapter;
	static var events:DomEventsAdapter;
	static var graphics:WebGl2GraphicsAdapter;
	static var renderer:Renderer;
	static var batch:Batch2d;
	static var sprite:TextureRegion2d;

	static function main():Void {
		window = new DomWindowAdapter({canvasId: "canvas"});
		events = new DomEventsAdapter({canvasId: "canvas"});
		graphics = new WebGl2GraphicsAdapter({canvasId: "canvas"});
		renderer = new Renderer(graphics);
		batch = new Batch2d(renderer);
		sprite = TextureRegion2d.fromTexture(renderer.createTexture(ImageData.filled(16, 16, 0xffffc040)), 8, 8);
		var turn = 0.;
		var frame:Float->Void = null;
		frame = _ -> {
			events.poll();
			renderer.beginFrame(window.framebufferWidth, window.framebufferHeight, 0xff0a0e18);
			batch.begin();
			batch.drawSprite(sprite, 100, 100, turn += .01);
			batch.end();
			renderer.endFrame();
			graphics.present();
			js.Browser.window.requestAnimationFrame(frame);
		};
		js.Browser.window.requestAnimationFrame(frame);
	}
}
