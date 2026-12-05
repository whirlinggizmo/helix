// helix-render's size ladder (tools/gen_sizes.py): each rung adds one thing to the one before; this one 3D: a cube created in memory, drawn unlit through a camera by the 3D batch, over the 2D.
import helix.geometry.Camera3d;
import helix.geometry.Mesh3d;
import helix.math.Matrix4;
import helix.platform.adapters.events.dom.DomEventsAdapter;
import helix.platform.adapters.filesystem.browser.BrowserFileSystemAdapter;
import helix.platform.adapters.fontrasterizer.canvas.CanvasFontRasterizerAdapter;
import helix.platform.adapters.graphics.webgl2.WebGl2GraphicsAdapter;
import helix.platform.adapters.http.fetchapi.FetchApiHttpAdapter;
import helix.platform.adapters.imagedecoder.canvas.CanvasImageDecoderAdapter;
import helix.platform.adapters.window.dom.DomWindowAdapter;
import helix.render.Batch2d;
import helix.render.Batch3d;
import helix.render.GpuFont2d;
import helix.render.GpuMesh3d;
import helix.render.Material3d;
import helix.render.Renderer;
import helix.render.TextLayout2d;
import helix.render.TextureRegion2d;
import helix.services.assets.Assets;
import helix.services.assets.RevalidateCache;
import helix.services.assets.ServerSource;
import helix.services.fonts.Fonts;
import helix.services.images.Image;
import helix.services.images.Images;

/** An application on helix-render and what it is built on, constructing only what it uses, as a game built on them would. */
@:adds("helix.geometry.Camera3d", "helix.geometry.Frustum", "helix.geometry.Mesh3d", "helix.geometry.Aabb3d", "helix.math.Quaternion",
	"helix.math.Transform3d", "helix.math.Trig", "helix.math.Vector3", "helix.render.Batch3d", "helix.render.Fog3d", "helix.render.GpuMesh3d",
	"helix.render.Material3d", "helix.render.MeshState3d", "helix.render.RenderFill", "helix.render.RenderView", "helix.render.View3d",
	"helix.services.shaders.ShaderBlockValues", "helix.services.shaders.compiled")
class Main {
	static var window:DomWindowAdapter;
	static var events:DomEventsAdapter;
	static var graphics:WebGl2GraphicsAdapter;
	static var renderer:Renderer;
	static var batch:Batch2d;
	static var batch3d:Batch3d;
	static var cube:GpuMesh3d;
	static var material:Material3d;
	static final camera = new Camera3d();
	static final place = new Matrix4();
	static var sprite:TextureRegion2d;
	static var font:Null<GpuFont2d> = null;
	static var layout:Null<TextLayout2d> = null;

	static function main():Void {
		window = new DomWindowAdapter({canvasId: "canvas"});
		events = new DomEventsAdapter({canvasId: "canvas"});
		graphics = new WebGl2GraphicsAdapter({canvasId: "canvas"});
		renderer = new Renderer(graphics);
		batch = new Batch2d(renderer);
		batch3d = new Batch3d(renderer);
		cube = renderer.createMesh(Mesh3d.fromBox(1, 1, 1));
		material = new Material3d();
		material.shading = Unlit;
		camera.transform.position.set(0, 2, 5);
		camera.transform.lookAt(0, 0, 0);
		sprite = TextureRegion2d.fromTexture(renderer.createTexture(Image.filled(16, 16, 0xffffc040)), 8, 8);
		var httpClient = new FetchApiHttpAdapter();
		var downloads = new BrowserFileSystemAdapter({name: "cache"});
		var assets = new Assets([new ServerSource("assets/", httpClient, new RevalidateCache(downloads))]);
		var decoder = new CanvasImageDecoderAdapter();
		var rasterizer = new CanvasFontRasterizerAdapter();
		var fonts = new Fonts(rasterizer, assets, new Images(decoder, assets));
		fonts.load("ui.ttf", 20, [for (c in 32...127) c], loaded -> {
			font = renderer.createFont(loaded);
			layout = new TextLayout2d(font, "A paragraph, wrapped and centered.");
			layout.maxWidth = 200;
			layout.align = Center;
		});
		var turn = 0.;
		var frame:Float->Void = null;
		frame = _ -> {
			events.poll();
			httpClient.poll();
			downloads.poll();
			assets.poll();
			rasterizer.poll();
			renderer.beginFrame(window.framebufferWidth, window.framebufferHeight, 0xff0a0e18);
			batch3d.begin(camera);
			batch3d.drawMesh(cube, material, Matrix4.fromRotation(0, 1, 0, turn, place), null, null, 0xffc0e0ff);
			batch3d.end();
			batch.begin();
			batch.drawSprite(sprite, 100, 100, turn += .01);
			batch.drawLine(0, 0, 100, 50, 2, 0xffffffff);
			batch.drawPolyline([0, 0, 50, 20, 80, 0], 3, 0xff80ff80);
			batch.fillRectangle(200, 200, 40, 30, 0xff4080ff);
			batch.strokeRectangle(200, 200, 40, 30, 2, 0xffffffff);
			batch.fillRoundedRectangle(260, 200, 60, 30, 8, 0xc0101828);
			batch.strokeRoundedRectangle(260, 200, 60, 30, 8, 2, 0xff4080c0);
			batch.fillCircle(150, 150, 20, 0xffffd700);
			batch.strokeCircle(150, 150, 24, 2, 0xffffffff);
			batch.fillEllipse(400, 150, 30, 15, 0xffff8040);
			batch.strokeEllipse(400, 150, 34, 19, 2, 0xffffffff);
			batch.fillPolygon([300, 300, 340, 310, 320, 350, 310, 320], 0xff5a4a3a);
			batch.strokePolygon([300, 300, 340, 310, 320, 350, 310, 320], 2, 0xff8a7a6a);
			batch.fillTriangle(500, 300, 540, 300, 520, 340, 0xffff4040);
			if (font != null) {
				batch.drawText(font, "Score", 8, 8);
				batch.drawText(font, "fps", 300 - font.measureText("fps").x, 8);
				batch.drawTextLayout(layout, 8, 40);
			}
			batch.end();
			renderer.endFrame();
			graphics.present();
			js.Browser.window.requestAnimationFrame(frame);
		};
		js.Browser.window.requestAnimationFrame(frame);
	}
}
