package helix.gyre.renderer;

import helix.geometry.Frustum;
import helix.math.Matrix4;

/** The camera's view: helix-geometry's camera set to a scene's camera as drawn now, over the visible part of the design size. The camera's
	`project`, `computeRay` and `isInView` read it, and the frame's walk retains its view and projection and its frustum. */
@:noCompletion
@:allow(helix.gyre)
class CameraView {
	// helix-geometry's camera, set to the camera read.
	static var lens:Null<helix.geometry.Camera3d> = null;
	// The camera's drawn world matrix.
	static var world:Null<Matrix4> = null;
	// The frustum isInView tests.
	static var frustum:Null<Frustum> = null;

	// The visible part of the design size the view is drawn over, in design pixels, set by prepare: the window's visible area, the rectangle
	// of the UI node the layer is drawn in, or a square of 1 by 1 for a camera that isn't a played scene's.
	static var left = 0.;
	static var top = 0.;
	static var width = 1.;
	static var height = 1.;

	// The view's width over its height.
	static var aspect(get, never):Float;

	static function get_aspect():Float
		return width / height;

	// helix-geometry's camera set to the camera as drawn now: its place and turn in the world, its field of view and its range. The steps'
	// records are installed, so the next frames read a camera moved in fixed steps between its last two steps.
	static function prepare(camera:Camera3d):helix.geometry.Camera3d {
		SceneWalk.install();
		var scene = camera.scene;
		var application = scene != null ? scene.owner : null;
		return set(camera, application != null ? application.interpolation : 0);
	}

	// The lens set to the camera at a fraction of a step, and the visible area read.
	static function set(camera:Camera3d, fraction:Float):helix.geometry.Camera3d {
		if (lens == null) {
			lens = new helix.geometry.Camera3d();
			world = new Matrix4();
		}
		var scene = camera.scene,
			node = camera.layer != null ? camera.layer.viewNode : null;
		if (node != null) {
			left = node.laidLeft;
			top = node.laidTop;
			width = node.laidWidth;
			height = node.laidHeight;
		} else if (scene != null && scene.owner != null) {
			var window = scene.owner.window;
			left = window.visibleX;
			top = window.visibleY;
			width = window.visibleWidth;
			height = window.visibleHeight;
		} else {
			left = top = 0;
			width = height = 1;
		}
		if (!(width > 0))
			width = 1;
		if (!(height > 0))
			height = 1;
		var drawnWorld = SceneWalk.drawnWorld(camera, fraction, world);
		drawnWorld.getTranslation(lens.transform.position);
		drawnWorld.getRotation(lens.transform.rotation);
		lens.fieldOfView = camera.fieldOfView;
		lens.near = camera.near;
		lens.far = camera.far;
		return lens;
	}

	// The frame's view of the camera, retained on it for the passes: its view and projection composed, and its frustum.
	static function computeDrawn(camera:Camera3d, fraction:Float):Void {
		var lens = set(camera, fraction);
		if (camera.drawnViewProjection == null) {
			camera.drawnViewProjection = new Matrix4();
			camera.drawnProjection = new Matrix4();
			camera.drawnFrustum = new Frustum();
		}
		var view = lens.computeViewMatrix(camera.drawnViewProjection);
		Matrix4.compose(view, lens.computeProjectionMatrix(aspect, camera.drawnProjection), view);
		Frustum.fromMatrix(view, camera.drawnFrustum);
	}

	// The frustum of the camera as drawn now.
	static function computeFrustum(camera:Camera3d):Frustum {
		var lens = prepare(camera);
		if (frustum == null)
			frustum = new Frustum();
		return lens.computeFrustum(aspect, frustum);
	}
}
