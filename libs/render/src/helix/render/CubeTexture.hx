package helix.render;

import helix.platform.Sampling;
import helix.services.shaders.ShaderSharedTexture;

/** Represents a cube of six square images on the GPU, sampled by direction: a skybox an application's shader draws, or a reflection it
	reads (`samplerCube`).

	`Renderer.createCubeTexture` creates one; an application's shader reads it through `sharedTexture`
	(`values.shareTexture(shader.getSampler("skybox"), cube.sharedTexture)`). The application frees it with `dispose`. An environment
	that lights materials is an `EnvironmentMap3d`, baked from a picture of all around. */
class CubeTexture {
	/** Gets each face's width and height, in texels. */
	public final size:Int;

	/** Gets or sets how its draws sample it: `Sampling.LINEAR` until set, its mipmaps blended when it has them. A change applies to the
		draws after it. */
	public var sampling(default, set):Sampling = Sampling.LINEAR;

	/** Gets the cube as helix-services' shared texture, for an application's own shader's `samplerCube`: its handle and its `sampling`,
		updated by helix-render; 0, which doesn't name a texture, once disposed. */
	public final sharedTexture:ShaderSharedTexture;

	/** Gets the platform's handle, for what only `IGraphics` performs with it; 0 once disposed. */
	public var handle(default, null):Int;

	@:allow(helix.render)
	function new(handle:Int, size:Int) {
		this.handle = handle;
		this.size = size;
		sharedTexture = new ShaderSharedTexture(handle, Sampling.LINEAR);
	}

	function set_sampling(value:Sampling):Sampling {
		sampling = value;
		sharedTexture.sampling = value;
		return value;
	}

	/** Frees the cube on the GPU, after the frame being recorded when it contains a draw with it. A second call doesn't do anything. */
	public function dispose():Void {
		if (handle == 0)
			return;
		var old = handle, r = renderer;
		handle = 0;
		sharedTexture.texture = 0;
		if (r != null) {
			r.forget(this);
			r.release(() -> r.graphics.disposeTexture(old));
		}
	}

	// The renderer that created it.
	@:allow(helix.render)
	var renderer:Null<Renderer> = null;
}
