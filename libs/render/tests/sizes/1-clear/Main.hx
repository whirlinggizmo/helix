// helix-render's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one the renderer's frame, the screen cleared each frame through it.
import helix.platform.adapters.events.dom.DomEventsAdapter;
import helix.platform.adapters.graphics.webgl2.WebGl2GraphicsAdapter;
import helix.platform.adapters.window.dom.DomWindowAdapter;
import helix.render.Renderer;

/** An application on helix-render and what it is built on, constructing only what it uses, as a game built on them would. */
@:adds("helix.math.Color", "helix.platform", "helix.platform.adapters.events.dom", "helix.platform.adapters.graphics.webgl2",
	"helix.platform.adapters.window.dom", "helix.platform.adapters.shared", "helix.platform.adapters.shared.dom", "helix.render.RenderCommand",
	"helix.render.RenderDraw", "helix.render.RenderPass", "helix.render.RenderPipeline", "helix.render.RenderStream", "helix.render.RenderTarget2D",
	"helix.render.Renderer", "helix.render.Texture2D", "helix.services.shaders.Shader", "helix.services.shaders.ShaderBlockLayout",
	"helix.services.shaders.ShaderPipeline", "helix.services.shaders.ShaderPipelineState", "helix.services.shaders.ShaderNameIds",
	"helix.services.shaders.ShaderPlace", "helix.services.shaders.ShaderPrograms", "helix.services.shaders.ShaderShape",
	"helix.services.shaders.ShaderSampler", "helix.services.shaders.ShaderSharedTexture", "helix.services.shaders.ShaderSnapshot",
	"helix.services.shaders.ShaderUniform", "helix.services.shaders.ShaderVertexLayout")
class Main {
	static var window:DomWindowAdapter;
	static var events:DomEventsAdapter;
	static var graphics:WebGl2GraphicsAdapter;
	static var renderer:Renderer;

	static function main():Void {
		window = new DomWindowAdapter({canvasId: "canvas"});
		events = new DomEventsAdapter({canvasId: "canvas"});
		graphics = new WebGl2GraphicsAdapter({canvasId: "canvas"});
		renderer = new Renderer(graphics);
		var frame:Float->Void = null;
		frame = _ -> {
			events.poll();
			renderer.beginFrame(window.framebufferWidth, window.framebufferHeight, 0xff0a0e18);
			renderer.endFrame();
			graphics.present();
			js.Browser.window.requestAnimationFrame(frame);
		};
		js.Browser.window.requestAnimationFrame(frame);
	}
}
