package helix.gyre.renderer;

import helix.math.Matrix3;
import helix.math.Transform2d;
import helix.math.Trig;
import helix.platform.Blend;

/** The 2D layers' walk: each 2D node's place as drawn, between its last two fixed steps, its world matrix, computed again only where its
	transform or a parent's changed, the camera's view, and the sprites written into the quad batch.

	Linked by the first `SceneLayer2d`, whose constructor installs the steps' records (`SceneLayer.installSteps`). After the fixed steps
	(`endSteps`), a layer's camera is placed in the window while the application doesn't move it, then follows its target (`Follow2d`,
	installed by the first `Camera2d.follow`) and shakes (`Shake2d`, installed by the first `Camera2d.shake`). Before the screen's pass
	(`prepare`), the follow is applied again when `update` moved the target or the camera. In the screen's pass (`draw`), the camera's view
	is computed, the visible nodes of the layer's `root` are placed, each node's children in their order or by their drawn y (`YOrder2d`,
	installed by the first `Node2d.sortChildrenByY` set), and the sprites collected; once a sum of z indices isn't 0, the sprites are
	sorted by their sums (`ZOrder2d`, installed by the first `Node2d.zIndex` set); then each sprite's quad is written into the quad batch
	in design pixels, a sprite outside the view skipped, and the batch is flushed over the window's viewport. A sprite batch
	(`SpriteBatch2d`) is collected as a sprite is, and draws its own quads in its place, after the sprites before it. The depth isn't
	tested or written. */
@:noCompletion
@:allow(helix.gyre)
class Walk2d {
	// The values of a transform: its position (2), its rotation and its scale (2).
	static inline final VALUES = 5;

	// The fraction of a step the nodes are drawn at this frame, read after the fixed steps (endSteps) and as a layer is drawn; 0 until
	// then.
	static var fraction = 0.;

	// A node's values as drawn, written by drawn.
	static final values:Array<Float> = [for (_ in 0...VALUES) 0.];
	// The matrix a parent's drawn transform is written to as drawnWorld composes it, and the camera's drawn world.
	static final above:Matrix3 = new Matrix3();
	static final cameraWorld:Matrix3 = new Matrix3();
	// The matrices placeAt reads a camera's parent through.
	static final parentWorld:Matrix3 = new Matrix3();
	static final parentInverse:Matrix3 = new Matrix3();

	// The follow after the steps and before the draw, set by the first follow (Follow2d.install); the shake after the steps, set by the
	// first shake (Shake2d.install); the children's order by their drawn y, set by the first sortChildrenByY (YOrder2d.install); and the
	// sprites' order by their z indices' sums, set by the first zIndex (ZOrder2d.install). Without initial values, as hxcpp resets a
	// static's initial value after the __init__s.
	static var followAfterSteps:Null<Camera2d->Void>;
	static var followBeforeDraw:Null<Camera2d->Void>;
	static var shakeStep:Null<Camera2d->Void>;
	static var orderChildren:Null<Node2d->Void>;
	static var sortDrawn:Null<SceneLayer2d->Void>;

	// The window's visible area the view is drawn over, in design pixels, read by readWindow: the window's, or a square of 1 by 1 for a
	// camera that isn't an entered scene's.
	static var visibleX = 0.;
	static var visibleY = 0.;
	static var visibleWidth = 1.;
	static var visibleHeight = 1.;

	// The view computeView computed: the camera's zoom, its x axis in the layer (its turn), the view's middle in the layer's units and in
	// design pixels, and the matrix from the layer's units to design pixels.
	static var viewZoom = 1.;
	static var viewUx = 1.;
	static var viewUy = 0.;
	static var viewX = 0.;
	static var viewY = 0.;
	static var middleX = 0.;
	static var middleY = 0.;
	static var viewA = 1.;
	static var viewB = 0.;
	static var viewC = 0.;
	static var viewD = 1.;
	static var viewTx = 0.;
	static var viewTy = 0.;

	// Whether a node placed this frame has a z index's sum other than 0, so the sprites are sorted.
	static var sorted = false;

	// The visible area of the window of the camera's layer's scene, or 1 by 1.
	static function readWindow(camera:Camera2d):Void {
		var layer = camera.layer;
		var scene = layer != null ? layer.scene : null;
		if (scene != null && scene.owner != null) {
			var window = scene.owner.window;
			visibleX = window.visibleX;
			visibleY = window.visibleY;
			visibleWidth = window.visibleWidth;
			visibleHeight = window.visibleHeight;
		} else {
			visibleX = visibleY = 0;
			visibleWidth = visibleHeight = 1;
		}
	}

	// A camera placed in the window while the layer places it: its position half the visible area's size, so the layer's origin is the
	// window's top left corner. A position other than the one placed last was set by the application, which ends the placing.
	static function placeCamera(camera:Camera2d):Void {
		if (!camera.windowPlaced)
			return;
		var position = camera.transform.position;
		if (position.x != camera.placedX || position.y != camera.placedY) {
			camera.windowPlaced = false;
			return;
		}
		readWindow(camera);
		camera.placedX = visibleWidth / 2;
		camera.placedY = visibleHeight / 2;
		position.set(camera.placedX, camera.placedY);
	}

	// A camera's position set so the view's middle is at a place in the layer, through its parent's world as set.
	static function placeAt(camera:Camera2d, x:Float, y:Float):Void {
		var parent = camera.parent;
		var position = camera.transform.position;
		if (parent != null) {
			var undo = parent.computeWorld(parentWorld).invert(parentInverse);
			if (undo != null) {
				undo.transformPoint(x, y, position);
				return;
			}
		}
		position.set(x, y);
	}

	// The view's middle on x confined to the camera's bounds, at its zoom over the visible area read last.
	static function boundX(camera:Camera2d, x:Float):Float {
		var half = visibleWidth / 2 / camera.zoom;
		var low = camera.boundsLeft + half, high = camera.boundsRight - half;
		return low > high ? (camera.boundsLeft + camera.boundsRight) / 2 : x < low ? low : x > high ? high : x;
	}

	// The view's middle on y confined to the camera's bounds.
	static function boundY(camera:Camera2d, y:Float):Float {
		var half = visibleHeight / 2 / camera.zoom;
		var low = camera.boundsTop + half, high = camera.boundsBottom - half;
		return low > high ? (camera.boundsTop + camera.boundsBottom) / 2 : y < low ? low : y > high ? high : y;
	}

	// The camera's view as drawn now: the camera placed in the window when the layer places it, then its drawn world's place and turn,
	// confined to its bounds, its zoom, and its shake's move.
	static function computeView(camera:Camera2d):Void {
		placeCamera(camera);
		readWindow(camera);
		var world = drawnWorld(camera, fraction, cameraWorld);
		var length = Math.sqrt(world.a * world.a + world.b * world.b);
		viewUx = length > 0 ? world.a / length : 1;
		viewUy = length > 0 ? world.b / length : 0;
		viewX = world.tx;
		viewY = world.ty;
		if (camera.bounded) {
			viewX = boundX(camera, viewX);
			viewY = boundY(camera, viewY);
		}
		var zoom = viewZoom = camera.zoom;
		middleX = visibleX + visibleWidth / 2 + camera.shakeX;
		middleY = visibleY + visibleHeight / 2 + camera.shakeY;
		viewA = zoom * viewUx;
		viewB = -zoom * viewUy;
		viewC = zoom * viewUy;
		viewD = zoom * viewUx;
		viewTx = middleX - (viewA * viewX + viewC * viewY);
		viewTy = middleY - (viewB * viewX + viewD * viewY);
	}

	// A place in the layer in design pixels, through the view computed last.
	static inline function toWindowX(x:Float, y:Float):Float
		return viewA * x + viewC * y + viewTx;

	static inline function toWindowY(x:Float, y:Float):Float
		return viewB * x + viewD * y + viewTy;

	// A place in design pixels in the layer, through the view computed last.
	static function toWorldX(x:Float, y:Float):Float {
		var across = (x - middleX) / viewZoom, down = (y - middleY) / viewZoom;
		return viewX + viewUx * across - viewUy * down;
	}

	static function toWorldY(x:Float, y:Float):Float {
		var across = (x - middleX) / viewZoom, down = (y - middleY) / viewZoom;
		return viewY + viewUy * across + viewUx * down;
	}

	// The program of a sprite's blend in the quad batch: 0 by alpha, 2 added and 3 opaque, their pipelines created at their first use.
	static function programOf(quads:QuadBatch, blend:BlendMode):Int {
		if (blend == Alpha)
			return 0;
		var programIndex = blend == Add ? 2 : 3;
		if (quads.pipelines[programIndex] == 0)
			quads.pipelines[programIndex] = quads.createPipeline(quads.useProgram(), programIndex == 2 ? Blend.ADDITIVE : Blend.OPAQUE);
		return programIndex;
	}

	// A quad written into the quad batch: its rectangle from left, top to right, bottom in a node's units, through the node's drawn
	// world and the view into design pixels, its region of a texture multiplied by a color and an opacity. A quad outside the window's
	// visible area isn't written.
	static function writeQuad(quads:QuadBatch, world:Matrix3, programIndex:Int, texture:Int, left:Float, top:Float, right:Float, bottom:Float, u0:Float,
			v0:Float, u1:Float, v1:Float, color:Int, opacity:Float):Void {
		var wa = world.a, wb = world.b, wc = world.c, wd = world.d, wx = world.tx, wy = world.ty;
		var a = viewA * wa + viewC * wb,
			b = viewB * wa + viewD * wb,
			c = viewA * wc + viewC * wd,
			d = viewB * wc + viewD * wd,
			tx = viewA * wx + viewC * wy + viewTx,
			ty = viewB * wx + viewD * wy + viewTy;
		var ax = a * left + c * top + tx, ay = b * left + d * top + ty;
		var bx = a * left + c * bottom + tx, by = b * left + d * bottom + ty;
		var cx = a * right + c * bottom + tx, cy = b * right + d * bottom + ty;
		var dx = a * right + c * top + tx, dy = b * right + d * top + ty;
		var minX = ax, maxX = ax, minY = ay, maxY = ay;
		if (bx < minX)
			minX = bx;
		else if (bx > maxX)
			maxX = bx;
		if (cx < minX)
			minX = cx;
		else if (cx > maxX)
			maxX = cx;
		if (dx < minX)
			minX = dx;
		else if (dx > maxX)
			maxX = dx;
		if (by < minY)
			minY = by;
		else if (by > maxY)
			maxY = by;
		if (cy < minY)
			minY = cy;
		else if (cy > maxY)
			maxY = cy;
		if (dy < minY)
			minY = dy;
		else if (dy > maxY)
			maxY = dy;
		if (maxX <= visibleX || minX >= visibleX + visibleWidth || maxY <= visibleY || minY >= visibleY + visibleHeight)
			return;
		quads.addCorners(texture, programIndex, ax, ay, bx, by, cx, cy, dx, dy, u0, v0, u1, v1, color, opacity);
	}

	// After a frame's fixed steps: the fraction read, the layer's camera placed in the window, then its follow and its shake applied.
	static function endSteps(layer:SceneLayer2d, fraction:Float):Void {
		Walk2d.fraction = fraction;
		var camera = layer.camera;
		placeCamera(camera);
		if (followAfterSteps != null)
			followAfterSteps(camera);
		if (shakeStep != null)
			shakeStep(camera);
	}

	// Before the screen's pass: the follow applied again when update changed what it read.
	static function prepare(layer:SceneLayer2d):Void
		if (followBeforeDraw != null)
			followBeforeDraw(layer.camera);

	// A node's transform recorded, and its children's. A node recorded the first time, or placed at once since the last record, starts
	// and ends the step where it is.
	static function record(node:Node2d, after:Bool):Void {
		var steps = node.steps;
		var fresh = steps == null;
		if (fresh)
			steps = node.steps = [for (_ in 0...VALUES * 2) 0.];
		if (fresh || node.snapped) {
			write(node.transform, steps, 0);
			write(node.transform, steps, VALUES);
		} else
			write(node.transform, steps, after ? VALUES : 0);
		node.snapped = false;
		for (child in node.children)
			record(child, after);
	}

	// A transform's values written into an array at an index.
	static function write(transform:Transform2d, into:Array<Float>, at:Int):Void {
		var p = transform.position, s = transform.scale;
		into[at] = p.x;
		into[at + 1] = p.y;
		into[at + 2] = transform.rotation;
		into[at + 3] = s.x;
		into[at + 4] = s.y;
	}

	// Whether the values at two indices are the same.
	static function same(a:Array<Float>, at:Int, b:Array<Float>, bAt:Int):Bool {
		for (i in 0...VALUES)
			if (a[at + i] != b[bAt + i])
				return false;
		return true;
	}

	// The node's transform as drawn now, written into values: between its last two steps by the fraction of a step since the last, or
	// as it is when it was changed outside the steps (in enter or update), placed at once, or not moved by the last step. The rotation
	// turns the short way round.
	static function drawn(node:Node2d, fraction:Float):Array<Float> {
		write(node.transform, values, 0);
		var steps = node.steps;
		if (node.snapped || steps == null || !same(values, 0, steps, VALUES) || same(steps, 0, steps, VALUES))
			return values;
		var f = fraction < 0 ? 0 : fraction > 1 ? 1 : fraction;
		values[0] = steps[0] + (steps[VALUES] - steps[0]) * f;
		values[1] = steps[1] + (steps[VALUES + 1] - steps[1]) * f;
		values[3] = steps[3] + (steps[VALUES + 3] - steps[3]) * f;
		values[4] = steps[4] + (steps[VALUES + 4] - steps[4]) * f;
		var turn = steps[VALUES + 2] - steps[2];
		turn -= Math.PI * 2 * Math.ffloor((turn + Math.PI) / (Math.PI * 2));
		values[2] = steps[2] + turn * f;
		return values;
	}

	// The matrix of a transform's values: scaled, rotated, then moved, as Transform2d.toMatrix.
	static function toMatrix(v:Array<Float>, out:Matrix3):Matrix3 {
		var cos = Trig.cos(v[2]), sin = Trig.sin(v[2]);
		return out.set(cos * v[3], sin * v[3], -sin * v[4], cos * v[4], v[0], v[1]);
	}

	// A node's world matrix as drawn now, composed through its parents, computed on demand.
	static function drawnWorld(node:Node2d, fraction:Float, out:Matrix3):Matrix3 {
		toMatrix(drawn(node, fraction), out);
		var parent = node.parent;
		while (parent != null) {
			Matrix3.compose(out, toMatrix(drawn(parent, fraction), above), out);
			parent = parent.parent;
		}
		return out;
	}

	// A layer drawn in the screen's pass: the camera's view computed, the visible nodes placed and their sprites collected, the sprites
	// sorted by their z indices' sums when a sum isn't 0, then written into the quad batch over the window's viewport and flushed.
	static function draw(renderer:Renderer, layer:SceneLayer2d):Void {
		var scene = layer.scene;
		if (scene == null || scene.owner == null)
			return;
		var application = scene.owner;
		fraction = application.interpolation;
		computeView(layer.camera);
		layer.drawnCount = 0;
		sorted = false;
		var root = layer.root;
		if (root.visible)
			place(layer, root, null, false, 1, 0);
		var count = layer.drawnCount;
		if (count == 0)
			return;
		var order = layer.drawnOrder;
		for (i in 0...count)
			order[i] = i;
		if (sorted && sortDrawn != null)
			sortDrawn(layer);
		var window = application.window;
		var viewportHeight = window.viewportHeight;
		renderer.graphics.applyViewport(window.viewportX, renderer.frameHeight - window.viewportY - viewportHeight, window.viewportWidth, viewportHeight);
		var quads = renderer.useQuads();
		quads.begin(visibleX, visibleY, visibleWidth, visibleHeight);
		var nodes = layer.drawnNodes;
		for (i in 0...count)
			nodes[order[i]].drawQuads(renderer);
		quads.flush();
	}

	// A node placed: its world matrix computed again when its drawn transform or a parent's changed, or when it was added or shown again
	// since, its opacity and its z index's sum read, and a sprite collected. Its visible children follow, in their order or by their
	// drawn y. A child that isn't visible, or isn't drawn at an opacity of 0, is computed again once it is.
	static function place(layer:SceneLayer2d, node:Node2d, parent:Null<Matrix3>, parentChanged:Bool, opacity:Float, z:Int):Void {
		var now = drawn(node, fraction);
		if (node.snapped) {
			if (node.steps != null) {
				write(node.transform, node.steps, 0);
				write(node.transform, node.steps, VALUES);
			}
			node.snapped = false;
		}
		var kept = node.drawnValues, world = node.drawnWorld;
		if (kept == null) {
			kept = node.drawnValues = [for (_ in 0...VALUES) 0.];
			world = node.drawnWorld = new Matrix3();
			node.placed = false;
		}
		var changed = parentChanged || !node.placed || !same(now, 0, kept, 0);
		if (changed) {
			for (i in 0...VALUES)
				kept[i] = now[i];
			toMatrix(kept, world);
			if (parent != null)
				Matrix3.compose(world, parent, world);
			node.placed = true;
		}
		var shown = opacity * node.opacity;
		var sum = z + node.zIndex;
		node.drawnOpacity = shown;
		node.drawnZ = sum;
		var children = node.children;
		if (shown <= 0) {
			for (child in children)
				child.placed = false;
			return;
		}
		if (sum != 0)
			sorted = true;
		if (node.drawsQuad) {
			var nodes = layer.drawnNodes;
			var count = layer.drawnCount;
			if (count < nodes.length)
				nodes[count] = node;
			else {
				nodes.push(node);
				layer.drawnOrder.push(0);
			}
			layer.drawnCount = count + 1;
		}
		var childCount = children.length;
		if (node.sortChildrenByY && childCount > 1 && orderChildren != null) {
			orderChildren(node);
			var childOrder = node.childOrder;
			for (k in 0...childCount) {
				var child = children[childOrder[k]];
				if (child.visible)
					place(layer, child, world, changed, shown, sum);
				else
					child.placed = false;
			}
			return;
		}
		for (child in children)
			if (child.visible)
				place(layer, child, world, changed, shown, sum);
			else
				child.placed = false;
	}
}
