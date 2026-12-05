package helix.render;

import helix.geometry.Camera3d;
import helix.geometry.Aabb3d;
import helix.math.Matrix4;

/** Represents one view a `Batch3d` draws through: where the eye is and how it projects, as matrices, and the rectangle of the pass it
	covers.

	`Batch3d.begin(camera)` creates one from a camera. An application passes its own to `Batch3d.beginViews` for what a camera can't
	specify: a projection of its own (an off-center frustum, a view offset, a zoom, rlgl's matrix stack), 2D in pixels (`setFromScreen`),
	or several views drawn at once, each draw drawn once in each: the two eyes of a headset (WebXR's views, raylib's stereo mode,
	three.js's ArrayCamera), or split screens that display one scene. `isInView` tests a box against it at any time, so a scene walked
	before the batch opens is culled by the views it will be drawn through.

	```haxe
	var left = new View3d(), right = new View3d();
	left.viewMatrix.copyFrom(eyeViews[0]);
	left.projectionMatrix.copyFrom(eyeProjections[0]);
	left.setViewport(0, 0, width >> 1, height);
	right.viewMatrix.copyFrom(eyeViews[1]);
	right.projectionMatrix.copyFrom(eyeProjections[1]);
	right.setViewport(width >> 1, 0, width >> 1, height);
	batch.beginViews([left, right]);
	```

	**In a shader.** Each view is a block a shader reads by `#include <helix/render/shaders/view.glsl>` (block `View`, both stages), written once
	a view and shared with every draw in it (helix-services' `ShaderScene`), never copied per draw; `Batch2d` writes one for its camera
	or the viewport. A shader that declares one of its names itself, as raylib's declare `viewProjection`'s kin, is written it per
	draw instead.

	| Name | Type | What |
	|---|---|---|
	| `viewMatrix`, `projectionMatrix`, `viewProjection` | mat4 | The view's matrices, and the projection after the view. |
	| `cameraPosition` | vec4 | The eye, in world units. |
	| `viewportSize` | vec4 | Its rectangle's width and height in framebuffer pixels, and their inverses. |
	| `linearTarget` | int | 1 in an RGBA16F target, which contains linear light; 0 in an RGBA8 target or the screen, which contain sRGB. |
	| `exposure`, `toneMapping` | float, int | `Renderer.exposure` as a multiplier (2 to the stops), and `Renderer.toneMapping`. |
	| `fogColor`, `fogParams` | vec4 | The fog's color as stored, and its mode, near, far and density. |

	**Colors in a shader.** `#include <helix/render/shaders/color.glsl>` (either stage; it includes `view.glsl`) provides the conversions helix-render's
	own shaders perform, and declares `toneMapped` (int: the material's; for a batch draw `Batch3d.toneMapped`; 0 for `Batch2d`'s) for
	`writeColor`:

	```glsl
	vec3 decodeSrgb(vec3 color);           // sRGB to linear
	vec4 decodeSrgb(vec4 color);           // alpha unchanged
	vec3 encodeSrgb(vec3 linear);          // linear to sRGB
	vec4 encodeSrgb(vec4 linear);
	vec3 applyToneMapping(vec3 linear);    // times exposure, then toneMapping: 0 to 1
	vec3 applyFog(vec3 linear, vec3 worldPosition); // toward the fog's color, decoded, by the fog at the eye's distance; unchanged without fog
	vec4 encodeColor(vec4 linear);         // for the target: encoded into sRGB, unchanged into linear (linearTarget); never tone mapped
	vec4 writeColor(vec4 linear);          // as encodeColor, after applyToneMapping into sRGB where toneMapped is 1
	```

	The batches' own draws multiply their colors as stored, and write the product as it is into an sRGB target unless fog or tone
	mapping reaches it (`Batch3d`); a material writes by `writeColor`, through `material.glsl`'s `writeMaterialColor`. */
class View3d {
	/** Gets the matrix that transforms the world into the eye's space, +y up and looking down -z: changed in place, read at
		`beginViews`. */
	public final viewMatrix = new Matrix4();

	/** Gets the matrix that projects the eye's space into GL's clip space (depth -1 to 1), as `Camera3d.computeProjectionMatrix`
		computes it: changed in place, read at `beginViews`. */
	public final projectionMatrix = new Matrix4();

	/** Gets the left edge of the rectangle it covers, in the pass's pixels from the left of the renderer's viewport: 0 until set. */
	public var viewportX(default, null):Int = 0;

	/** Gets the top edge of the rectangle it covers, in the pass's pixels from the top of the renderer's viewport: 0 until set. */
	public var viewportY(default, null):Int = 0;

	/** Gets the width of the rectangle it covers, in pixels: 0 until set, for the whole of the renderer's viewport. */
	public var viewportWidth(default, null):Int = 0;

	/** Gets the height of the rectangle it covers, in pixels: 0 until set, for the whole of the renderer's viewport. */
	public var viewportHeight(default, null):Int = 0;

	/** Creates a view with identity matrices, covering the renderer's viewport. */
	public function new() {}

	/** Sets the matrices to a camera's.

		@param camera  The camera.
		@param aspect  The width of what it covers over its height.
		@return  This view. */
	public function setFromCamera(camera:Camera3d, aspect:Float):View3d {
		camera.computeViewMatrix(viewMatrix);
		camera.computeProjectionMatrix(aspect, projectionMatrix);
		return this;
	}

	/** Sets the matrices to draw in pixels: the view identity, and an orthographic projection with x from 0 at the left to `width` at
		the right and y from 0 at the top to `height` at the bottom, z from 0 (nearest) to -1 (farthest), as raylib's 2D draws without a
		camera (`rlOrtho(0, width, height, 0, 0, 1)`).

		Sprites, shapes and text drawn by `Batch3d` in their plane (y down the texture) are then upright, a unit a pixel. A 2D camera is
		its matrix copied into `viewMatrix` after, as raylib's `BeginMode2D` multiplies it in.
		@param width  The width it spans, in pixels: the rectangle's, or the renderer's viewport's.
		@param height  The height it spans, in pixels.
		@return  This view. */
	public function setFromScreen(width:Float, height:Float):View3d {
		viewMatrix.makeIdentity();
		Matrix4.fromOrthographic(0, width, height, 0, 0, 1, projectionMatrix);
		return this;
	}

	/** Returns whether a box may be seen through this view: whether it is in the frustum of its matrices as they are now.

		It may be called at any time, a batch open or not, as a three.js layer culls its scene while walking it before `beginViews`.
		`Batch3d`'s culling performs the same test against every view it draws through.
		@param bounds  The box, in world units.
		@return  True when some of it may be in the frustum; false when all of it is out. */
	public function isInView(bounds:Aabb3d):Bool {
		Matrix4.compose(viewMatrix, projectionMatrix, scratch);
		return helix.geometry.Frustum.fromMatrix(scratch, frustum).intersectsBounds(bounds);
	}

	/** Sets the rectangle of the renderer's viewport it covers.

		@param x  The left edge, in pixels from the viewport's left.
		@param y  The top edge, in pixels from the viewport's top.
		@param width  The width, in pixels; 0 with a height of 0 for the whole viewport.
		@param height  The height, in pixels.
		@return  This view. */
	public function setViewport(x:Int, y:Int, width:Int, height:Int):View3d {
		viewportX = x;
		viewportY = y;
		viewportWidth = width;
		viewportHeight = height;
		return this;
	}

	static final scratch = new Matrix4();
	static final frustum = new helix.geometry.Frustum();
}
