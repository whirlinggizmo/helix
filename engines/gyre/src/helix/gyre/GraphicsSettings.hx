package helix.gyre;

import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.SceneImages;

/** Represents how an application's scenes are drawn, for a graphics menu or a machine's speed. Each setting may be changed while the
	application runs, and is applied from the next frame.

	A light's own settings are on the light, such as `Light3d.castsShadows` and `Light3d.specularIntensity`.

	```haxe
	var graphics = application.graphicsSettings;
	graphics.resolutionScale = .75;
	graphics.msaaSampleCount = 4;
	graphics.shadowMapSize = 1024;
	graphics.shadowFilter = Soft;
	graphics.maxLightsPerPixel = 8;
	graphics.decalQuality = Simple;
	graphics.bloomEnabled = false;
	``` */
class GraphicsSettings {
	final renderer:Renderer;

	@:allow(helix.gyre)
	private function new(renderer:Renderer) {
		this.renderer = renderer;
	}

	/** Gets or sets the size the 3D layers are drawn at, as a share of the window's width and height in pixels, from 0.25 to 2,
		clamped. 1 by default. Below 1, a frame is drawn faster and the 3D layers are blurred. Above 1, they are drawn slower and sharper.

		The UI is drawn at the window's size, and so is a 2D layer drawn over the last 3D layer. A 2D layer drawn under a 3D layer is drawn
		at the 3D layers' size. */
	public var resolutionScale(default, set):Float = 1;

	/** Gets or sets the number of samples a pixel of the layers is drawn with, by which the edges of their shapes are smoothed: 1, 2, 4
		or 8. Another number is rounded down to one of them, and a number this GPU doesn't draw to the largest it does. 1 by default: the
		edges aren't smoothed. The UI is drawn with 1 sample. */
	public var msaaSampleCount(default, set):Int = 1;

	/** Gets or sets the width and height of each shadow map, in texels, from 256 to 4096, clamped. 2048 by default. A larger map draws
		sharper shadows. Each light that casts shadows has a map of 4 bytes a texel on the GPU, 16 MB at 2048. A point light's
		shadows are a third as sharp as a spot light's, as the six ways it shines share its map. */
	public var shadowMapSize(default, set):Int = 2048;

	/** Gets or sets how soft the edges of the shadows are. `Soft` by default. */
	public var shadowFilter:ShadowFilter = Soft;

	/** Gets or sets the most point and spot lights a pixel is lit by, 1 or more, clamped, or null for every light that reaches
		it. Null by default. Past this number, the brightest lights there are retained, those that cast shadows before the others.

		A lower number is drawn faster where many lights overlap, and the lights left out can leave visible edges on a surface.
		Directional and hemisphere lights aren't counted. */
	public var maxLightsPerPixel(default, set):Null<Int> = null;

	/** Gets or sets how decals (`Decal3d`) are drawn. `Full` by default. */
	public var decalQuality:DecalQuality = Full;

	/** Gets or sets a value indicating whether the layers' bright colors glow, as each layer states (`SceneLayer3d.bloomStrength`). True by
		default. */
	public var bloomEnabled:Bool = true;

	function set_resolutionScale(value:Float):Float {
		resolutionScale = value > .25 ? value < 2 ? value : 2 : .25;
		apply();
		return resolutionScale;
	}

	function set_msaaSampleCount(value:Int):Int {
		var most = renderer.graphics.getMaxRenderTargetMsaaSampleCount(Rgba8), count = 1;
		while (count * 2 <= value && count * 2 <= most)
			count *= 2;
		msaaSampleCount = count;
		apply();
		return msaaSampleCount;
	}

	function set_shadowMapSize(value:Int):Int
		return shadowMapSize = value > 256 ? value < 4096 ? value : 4096 : 256;

	function set_maxLightsPerPixel(value:Null<Int>):Null<Int>
		return maxLightsPerPixel = value != null && value < 1 ? 1 : value;

	// The layers drawn into images from the first setting that requires them, their images created again at the next frame.
	function apply():Void
		if (renderer.drawLayers != null || resolutionScale != 1 || msaaSampleCount > 1)
			SceneImages.apply(renderer, this);
}
