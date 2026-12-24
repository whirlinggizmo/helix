package helix.gyre.renderer;

import helix.math.Matrix4;

/** The scene's lights of a frame and each lit draw's choice of them, cribbed from helix-raylib's `SceneLights`: the walk collects each
	visible light at its drawn world matrix, and each lit run of the models' pass is lit by the lights reaching its bounds most, at
	most `DRAW_LIGHTS`. A run more lights reach is split by place into runs of its own (`split`). The hemisphere lights are summed into
	one sky and one ground color.

	A light's score is its brightness (the luminance of its color times its intensity), times its falloff at the bounds' nearest point
	(the shaders' inverse square faded to zero at its range, and zero past the range), times a spot light's cone toward the bounds'
	sphere, unless the light is inside it. A directional light scores its brightness everywhere.

	Installed by the first light (`Light3d`, `HemisphereLight`), which sets the walk's and the pass's hooks, so an application without
	a light doesn't link it, and its lit surfaces are drawn under the default sun and its ambient (`ModelPass`). */
@:noCompletion
@:allow(helix.gyre)
class SceneLights {
	// The most lights a draw is lit by, lights.glsl's GYRE_MAX_LIGHTS.
	static inline final DRAW_LIGHTS = 8;

	// The kinds, as Node3d.lightKind has them.
	static inline final DIRECTIONAL = 1;
	static inline final POINT = 2;
	static inline final SPOT = 3;
	static inline final HEMISPHERE = 4;

	// The values written for each light collected this frame, LIGHT_VALUES of them by its index in the tree's order: its kind, its
	// place (3), the direction it shines (3), its color in linear light times its intensity (3), its brightness, its range (0 for a
	// directional light), a spot light's inner and outer cosines, and its shadows' caster's index plus 1 (0 without shadows).
	static inline final LIGHT_VALUES = 15;
	static final values:Array<Float> = [];
	static var lightCount = 0;
	// The hemisphere lights summed: the sky's and the ground's colors in linear light, and how many were summed.
	static final sky:Array<Float> = [0, 0, 0];
	static final ground:Array<Float> = [0, 0, 0];
	static var hemisphereCount = 0;
	// The frame's number, from 1, which a lit program's record of the frame whose sum it was written (Program.hemisphereFrame) is
	// checked against: the sum is written once a frame into each lit program, the static one's and the skinned one's.
	static var frame = 0;

	// Each choice of a frame's draws: the count chosen, then DRAW_LIGHTS lights' indices, best first.
	static final choices:Array<Int> = [];
	static var choiceCount = 0;
	// The choice in progress: its lights and the scores they won with.
	static final chosen:Array<Int> = [for (_ in 0...DRAW_LIGHTS) 0];
	static final scores:Array<Float> = [for (_ in 0...DRAW_LIGHTS) 0.];
	// The bounds scored: the least x, y and z, then the most.
	static final box:Array<Float> = [0, 0, 0, 0, 0, 0];
	// A run's instances' middles along the axis it is split on, by part index, and their sort, created at its first use.
	static final middles:Array<Float> = [];
	static var byMiddle:Null<MiddleOrder> = null;

	// The shadows' hook, set by the first light whose castsShadows is set (ShadowPasses.install): a casting light collected, its values
	// the last written (at lightCount); returns its caster's index plus 1, or 0 when it is drawn without shadows. Without an initial
	// value, as the walk's hooks. The index isn't passed, as hxcpp boxes an integer past 255 passed through a function value.
	static var collectCaster:Null<helix.gyre.Light3d->Int>;

	// Installs the lights' collection in the walk and their choice in the models' pass, called by each light as it is created.
	static function install():Void {
		if (SceneWalk.collectLight == null) {
			SceneWalk.collectLight = collect;
			SceneWalk.startLights = start;
			ModelPass.splitRun = splitHooked;
			ModelPass.writeLights = write;
		}
	}

	// The frame's lights forgotten, before the walk collects them again.
	static function start():Void {
		lightCount = 0;
		hemisphereCount = 0;
		choiceCount = 0;
		ModelPass.lightsPlaced = false;
		frame++;
		for (k in 0...3)
			sky[k] = ground[k] = 0;
	}

	// A light placed by the walk, at its drawn world matrix.
	static function collect(node:helix.gyre.Node3d, world:Matrix4):Void {
		var kind = node.lightKind;
		if (kind == HEMISPHERE) {
			var h:helix.gyre.HemisphereLight = cast node;
			addColor(h.skyColor, h.intensity, sky, 0);
			addColor(h.groundColor, h.intensity, ground, 0);
			hemisphereCount++;
			return;
		}
		var light:helix.gyre.Light3d = cast node;
		var at = lightCount * LIGHT_VALUES;
		if (values.length < at + LIGHT_VALUES)
			values.resize(at + LIGHT_VALUES);
		values[at] = kind;
		values[at + 1] = world.m12;
		values[at + 2] = world.m13;
		values[at + 3] = world.m14;
		// The forward direction, -z, through the world matrix, normalized.
		var dx = -world.m8, dy = -world.m9, dz = -world.m10;
		var length = Math.sqrt(dx * dx + dy * dy + dz * dz);
		if (length > 0) {
			dx /= length;
			dy /= length;
			dz /= length;
		} else
			dy = -1;
		values[at + 4] = dx;
		values[at + 5] = dy;
		values[at + 6] = dz;
		var c = light.color, intensity = light.intensity;
		for (k in 0...3)
			values[at + 7 + k] = 0;
		addColor(c, intensity, values, at + 7);
		values[at + 10] = (0.2126 * ((c >> 16) & 0xff) + 0.7152 * ((c >> 8) & 0xff) + 0.0722 * (c & 0xff)) / 255 * intensity;
		values[at + 11] = 0;
		values[at + 12] = 1;
		values[at + 13] = 1;
		if (kind == POINT)
			values[at + 11] = (cast light : helix.gyre.PointLight3d).range;
		else if (kind == SPOT) {
			var spot:helix.gyre.SpotLight3d = cast light;
			values[at + 11] = spot.range;
			values[at + 12] = Math.cos(spot.innerAngle);
			values[at + 13] = Math.cos(spot.outerAngle);
		}
		if (kind != DIRECTIONAL)
			ModelPass.lightsPlaced = true;
		values[at + 14] = light.castsShadows && collectCaster != null ? collectCaster(light) : 0;
		lightCount++;
	}

	// A color's channels in linear light times an intensity, added to three values from an index.
	static function addColor(color:Int, intensity:Float, into:Array<Float>, at:Int):Void {
		into[at] += ModelPass.linear((color >> 16) & 0xff) * intensity;
		into[at + 1] += ModelPass.linear((color >> 8) & 0xff) * intensity;
		into[at + 2] += ModelPass.linear(color & 0xff) * intensity;
	}

	// The models' pass's run (its hookFirst to its hookLast) split, through splitRun.
	static function splitHooked(pass:ModelPass, inOrder:Bool):Void
		split(pass, pass.hookFirst, pass.hookLast, inOrder);

	// Splits a lit run of the models' pass, its parts order contains from first to last, into draws by place, each lit by its own
	// choice: a part more lights reach than a draw's is halved across its longest side, by its parts' middles, until a part's lights
	// fit, it contains one instance, or each half is reached by as many lights as it or more. A run of the blended pass is halved in its
	// order (inOrder), which is back to front, its parts not sorted by place.
	static function split(pass:ModelPass, first:Int, last:Int, inOrder:Bool):Void {
		var reached = reaching(pass, first, last);
		if (reached <= DRAW_LIGHTS || last - first < 2) {
			pass.addDraw(first, last - first, choose());
			return;
		}
		if (!inOrder)
			sortByPlace(pass, first, last);
		var half = first + ((last - first) >> 1);
		var below = reaching(pass, first, half),
			above = reaching(pass, half, last);
		if (below >= reached && above >= reached) {
			reaching(pass, first, last);
			pass.addDraw(first, last - first, choose());
			return;
		}
		split(pass, first, half, inOrder);
		split(pass, half, last, inOrder);
	}

	// The parts order contains from first to last sorted by their middles along the longest side of the middles' bounds.
	static function sortByPlace(pass:ModelPass, first:Int, last:Int):Void {
		var boxes = pass.partBoxes, order = pass.order;
		// The longest side of their middles' bounds.
		var axis = 0, longest = -1.;
		for (k in 0...3) {
			var least = Math.POSITIVE_INFINITY, most = Math.NEGATIVE_INFINITY;
			for (i in first...last) {
				var b = order[i] * 6, middle = boxes[b + k] + boxes[b + k + 3];
				if (middle < least)
					least = middle;
				if (middle > most)
					most = middle;
			}
			if (most - least > longest) {
				longest = most - least;
				axis = k;
			}
		}
		for (i in first...last) {
			var part = order[i];
			if (middles.length <= part)
				middles.resize(part + 1);
			middles[part] = boxes[part * 6 + axis] + boxes[part * 6 + axis + 3];
		}
		if (byMiddle == null)
			byMiddle = new MiddleOrder();
		byMiddle.sort(order, first, last);
	}

	// How many lights reach the parts order contains from first to last: their bounds placed in box.
	static function reaching(pass:ModelPass, first:Int, last:Int):Int {
		var boxes = pass.partBoxes, order = pass.order;
		for (i in first...last) {
			var b = order[i] * 6;
			for (k in 0...3) {
				if (i == first || boxes[b + k] < box[k])
					box[k] = boxes[b + k];
				if (i == first || boxes[b + k + 3] > box[k + 3])
					box[k + 3] = boxes[b + k + 3];
			}
		}
		var n = 0;
		for (light in 0...lightCount)
			if (score(light) > 0)
				n++;
		return n;
	}

	// Chooses the lights reaching box most, best first, ties in the tree's order, and records the choice; returns its index.
	static function choose():Int {
		var n = 0;
		for (light in 0...lightCount) {
			var s = score(light);
			if (s <= 0)
				continue;
			var at = n;
			while (at > 0 && scores[at - 1] < s)
				at--;
			if (at >= DRAW_LIGHTS)
				continue;
			if (n < DRAW_LIGHTS)
				n++;
			var j = n - 1;
			while (j > at) {
				scores[j] = scores[j - 1];
				chosen[j] = chosen[j - 1];
				j--;
			}
			scores[at] = s;
			chosen[at] = light;
		}
		var index = choiceCount++;
		var at = index * (DRAW_LIGHTS + 1);
		if (choices.length < at + DRAW_LIGHTS + 1)
			choices.resize(at + DRAW_LIGHTS + 1);
		choices[at] = n;
		for (i in 0...n)
			choices[at + 1 + i] = chosen[i];
		return index;
	}

	// How much a light reaches box: its brightness, through its falloff at the nearest point and a spot light's cone toward the box; 0
	// for a light that can't reach it.
	static function score(light:Int):Float {
		var at = light * LIGHT_VALUES;
		var s = values[at + 10];
		var kind = Std.int(values[at]);
		if (s <= 0 || kind == DIRECTIONAL)
			return s;
		var px = values[at + 1], py = values[at + 2], pz = values[at + 3];
		var nx = clamp(px, box[0], box[3]) - px,
			ny = clamp(py, box[1], box[4]) - py,
			nz = clamp(pz, box[2], box[5]) - pz;
		var d2 = nx * nx + ny * ny + nz * nz, range = values[at + 11];
		if (d2 >= range * range)
			return 0;
		// The shaders' falloff: inverse square (from 0.1 out, for the score), faded to zero at the range.
		var q2 = d2 / (range * range), fade = clamp(1 - q2 * q2, 0, 1);
		s *= fade * fade / (d2 > 0.01 ? d2 : 0.01);
		if (kind == SPOT) {
			// The cone toward the box's sphere: the angle from the cone's middle to its center, less the angle its radius covers, so a
			// spot over part of a wide floor reaches the floor; a light within the sphere reaches it whatever its cone.
			var tx = (box[0] + box[3]) / 2 - px,
				ty = (box[1] + box[4]) / 2 - py,
				tz = (box[2] + box[5]) / 2 - pz;
			var tl = Math.sqrt(tx * tx + ty * ty + tz * tz);
			var rx = (box[3] - box[0]) / 2,
				ry = (box[4] - box[1]) / 2,
				rz = (box[5] - box[2]) / 2;
			var radius = Math.sqrt(rx * rx + ry * ry + rz * rz);
			if (tl > radius) {
				var cosine = (tx * values[at + 4] + ty * values[at + 5] + tz * values[at + 6]) / tl;
				var angle = Math.acos(clamp(cosine, -1, 1)) - Math.asin(radius / tl);
				s *= cone(angle > 0 ? Math.cos(angle) : 1, values[at + 12], values[at + 13]);
			}
		}
		return s;
	}

	// A spot light's cone at a direction, as the shaders have it: 1 inside the inner angle, fading smoothly to 0 at the outer.
	static function cone(cosine:Float, inner:Float, outer:Float):Float {
		if (inner - outer <= 1e-6)
			return cosine >= outer ? 1 : 0;
		var t = clamp((cosine - outer) / (inner - outer), 0, 1);
		return t * t * (3 - 2 * t);
	}

	static inline function clamp(value:Float, least:Float, most:Float):Float
		return value < least ? least : value > most ? most : value;

	// A draw's lights written into a lit program: its choice's lights (the pass's hookChoice), and the hemisphere lights' sum once a
	// frame. False when the scene doesn't have any visible light, so the default sun and its ambient light the draw.
	static function write(pass:ModelPass, p:Program):Bool {
		if (lightCount == 0 && hemisphereCount == 0)
			return false;
		var choice = pass.hookChoice;
		var at = choice * (DRAW_LIGHTS + 1);
		var n = choice >= 0 && choice < choiceCount ? choices[at] : 0;
		var positions = p.blockOf("lightPositions"),
			positionsAt = p.offsetOf("lightPositions");
		var directions = p.blockOf("lightDirections"),
			directionsAt = p.offsetOf("lightDirections");
		var colors = p.blockOf("lightColors"),
			colorsAt = p.offsetOf("lightColors");
		var cones = p.blockOf("lightCones"),
			conesAt = p.offsetOf("lightCones");
		for (i in 0...n) {
			var v = choices[at + 1 + i] * LIGHT_VALUES, o = i * 16;
			var kind = Std.int(values[v]);
			positions.setFloat(positionsAt + o, values[v + 1]);
			positions.setFloat(positionsAt + o + 4, values[v + 2]);
			positions.setFloat(positionsAt + o + 8, values[v + 3]);
			positions.setFloat(positionsAt + o + 12, values[v + 11]);
			directions.setFloat(directionsAt + o, values[v + 4]);
			directions.setFloat(directionsAt + o + 4, values[v + 5]);
			directions.setFloat(directionsAt + o + 8, values[v + 6]);
			directions.setFloat(directionsAt + o + 12, kind - 1);
			colors.setFloat(colorsAt + o, values[v + 7]);
			colors.setFloat(colorsAt + o + 4, values[v + 8]);
			colors.setFloat(colorsAt + o + 8, values[v + 9]);
			colors.setFloat(colorsAt + o + 12, 1);
			cones.setFloat(conesAt + o, values[v + 12]);
			cones.setFloat(conesAt + o + 4, values[v + 13]);
			cones.setFloat(conesAt + o + 8, values[v + 14]);
		}
		p.blockOf("lightCount").setFloat(p.offsetOf("lightCount"), n);
		if (p.hemisphereFrame != frame) {
			p.hemisphereFrame = frame;
			ModelPass.writeVector(p, "skyLight", sky[0], sky[1], sky[2]);
			ModelPass.writeVector(p, "groundLight", ground[0], ground[1], ground[2]);
		}
		return true;
	}
}

/** The order of a run's parts by their indices: by their middles along the axis the run is split on (`SceneLights.middles`). */
@:noCompletion
@:allow(helix.gyre)
class MiddleOrder extends IndexSort {
	function new()
		super();

	override function before(a:Int, b:Int):Bool
		return SceneLights.middles[a] < SceneLights.middles[b];
}
