package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.math.Matrix4;

/** The lights of a layer and the table its lit draws read them from: the walk collects each visible light at its drawn world matrix, and
	the layer's first lit draw writes them into a data texture with a list for each cell of the camera's view, so each pixel is lit by
	every light that reaches it, or by the brightest up to `GraphicsSettings.maxLightsPerPixel` (`lights.glsl`). The hemisphere lights are summed into one sky and one ground color.

	The view is divided into `ACROSS` by `UP` by `DEEP` cells. The slices of the depth cover the depths the point and spot lights reach,
	each deeper than the one before by one ratio. A light is listed in each cell its sphere touches: a point light's its range, a spot
	light's the least one around its cone. The cells above or below everything lit are left out. The spot lights and the point lights with shadows are listed first, then the other point lights, those
	with a specular intensity before the others, so neighbouring pixels compute their highlights together. The first directional light, the sun, is written in uniforms, and the others light every pixel and
	aren't listed. A light at an intensity of 0, or a black one, isn't written.

	Installed by the first light (`Light3d`, `HemisphereLight`), which sets the walk's and the pass's hooks, so an application without
	a light doesn't link it, and its lit surfaces are drawn under the default sun and its ambient (`ModelPass`). */
@:noCompletion
@:allow(helix.gyre)
class SceneLights {
	// The kinds, as Node3d.lightKind has them.
	static inline final DIRECTIONAL = 1;
	static inline final POINT = 2;
	static inline final SPOT = 3;
	static inline final HEMISPHERE = 4;

	// The cells of the view, as lights.glsl's GYRE_GRID, and their count.
	static inline final ACROSS = 24;
	static inline final UP = 14;
	static inline final DEEP = 24;
	static inline final CELLS = ACROSS * UP * DEEP;
	// The table's texels a row, and a light's, as lights.glsl's GYRE_LIGHT_ROW and GYRE_LIGHT_TEXELS.
	static inline final ROW = 1024;
	static inline final LIGHT_TEXELS = 4;
	// A shadows' caster's texels (ShadowPasses.writeCasters, and the last its light's place), as shadows.glsl's GYRE_CASTER_TEXELS.
	static inline final CASTER_TEXELS = 6;
	// The first slice reaches from the camera to at least this share of the farthest depth a light reaches: a nearer slice covers few
	// surfaces.
	static inline final FIRST_SLICE = 1 / 8;

	// The values collected for each light of the frame, LIGHT_VALUES of them by its index in the tree's order: its kind, its
	// place (3), the direction it shines (3), its color in linear light times its intensity (3), its brightness, its range (0 for a
	// directional light), a spot light's inner and outer cosines, its shadows' caster's index plus 1 (0 without shadows), its
	// specular intensity, its light mask, and 1 when it is baked into a light volume, or 0.
	static inline final LIGHT_VALUES = 18;
	static final values:Array<Float> = [];
	static var lightCount = 0;
	// The hemisphere lights summed: the sky's and the ground's colors in linear light, and how many were summed.
	static final sky:Array<Float> = [0, 0, 0];
	static final ground:Array<Float> = [0, 0, 0];
	static var hemisphereCount = 0;
	// The walks' number, from 1, the number of the walk whose table was built last, and a lit program's of the walk whose lights were
	// last written into it (Program.lightFrame): the table is built once a walk, and written once into each program.
	static var frame = 0;
	static var built = 0;
	// Whether the walk's table contains anything a draw reads.
	static var tabled = false;

	// The sun: the first directional light's index in the tree's order, written in uniforms, or -1.
	static var sun = -1;
	// The table: each other written light's index in the tree's order, by their groups (order); how many directional ones and placed ones there are,
	// and the first point light without shadows; how many entries the lists have; how many lights touch a cell, and where its next entry is written, or
	// its first for a ranked cell; and the least depth of each slice, with the last one's end.
	static final written:Array<Int> = [];
	static var directionalCount = 0;
	static var placedCount = 0;
	static var firstPoint = 0;
	// The first baked spot light and the first baked point light of the table, each at the end of its group (lights.glsl). They are written
	// only when a surface or an emitter is outside every light volume.
	static var firstBakedSpot = 0;
	static var firstBakedPoint = 0;
	static var entryCount = 0;
	static final cellCounts:Array<Int> = [for (_ in 0...CELLS) 0];
	static final cellNexts:Array<Int> = [for (_ in 0...CELLS) 0];
	static final depths:Array<Float> = [for (_ in 0...DEEP + 1) 0.];
	// The edges of the view's columns in each slice, in the camera's space: the least and the most of a cell's box across, by slice and
	// column.
	static final wests:Array<Float> = [for (_ in 0...DEEP * ACROSS) 0.];
	static final easts:Array<Float> = [for (_ in 0...DEEP * ACROSS) 0.];
	// The edges of its rows in the same way: the least and the most of a cell's box up, by slice and row.
	static final souths:Array<Float> = [for (_ in 0...DEEP * UP) 0.];
	static final norths:Array<Float> = [for (_ in 0...DEEP * UP) 0.];
	// The cells the lights touch, as rows of cells side by side, SPAN_VALUES of them a row in the lights' order: the light of the table, the first
	// cell of the view's row in its slice, the first and the last column, and the slice's first of wests and easts. And how far each row is from
	// its light up and ahead, squared.
	static inline final SPAN_VALUES = 5;
	static final spans:Array<Int> = [];
	static final spanAsides:Array<Float> = [];
	static var spanCount = 0;
	// The most lights a cell lists. A cell more lights touch is ranked: how many it lists so far; the brightness of each there, by its entry; and
	// once it is full, its dimmest one's place among them and brightness.
	static var most = 0;
	static final rankedCounts:Array<Int> = [for (_ in 0...CELLS) 0];
	static final brightnesses:Array<Float> = [];
	static final dimmests:Array<Int> = [for (_ in 0...CELLS) 0];
	static final leasts:Array<Float> = [for (_ in 0...CELLS) 0.];
	// Each placed light's place across in the camera's space, by its index in the table.
	static final placesX:Array<Float> = [];
	// The least and the most height in the world of what the layer's lights light, and whether each row of cells, by slice, reaches between them.
	// A light isn't listed in the other rows, which aren't read by any pixel.
	static var lowest = Math.NEGATIVE_INFINITY;
	static var highest = Math.POSITIVE_INFINITY;
	static final read:Array<Bool> = [for (_ in 0...DEEP * UP) true];
	// Added to the brightness of a light that casts shadows, and subtracted from a baked one's.
	static inline final CASTS = 1e9;
	// The most lights a cell lists without a limit, more than a layer has.
	static inline final MOST_LIGHTS = 1 << 24;
	// The depth the first slice's start counts as, instead of 0.
	static inline final NEAREST = 1e-9;
	// Half the view's width and height a unit of depth.
	static var halfWidth = 0.;
	static var halfHeight = 0.;
	// The depth's logarithm's scale and offset in slices, as lights.glsl reads them.
	static var sliceScale = 0.;
	static var sliceOffset = 0.;
	// The texels the shadows' casters start at, the cells do, and the entries do.
	static var firstCaster = 0;
	static var firstCell = 0;
	static var firstEntry = 0;
	// The table's bytes, whole rows of texels, which never shrink.
	static var table = Bytes.alloc(ROW * 16);
	static var rows = 1;
	#if js
	static var floats = new js.lib.Float32Array(table.getData());
	#end

	// The most lights whose shadows a pixel looks up, as shadows.glsl's GYRE_SHADOW_CASTERS, and how many of the walk's cast.
	static inline final MOST_LOOKED_UP = 8;
	static var casterCount = 0;

	// The shadows' hook, set by the first light whose castsShadows is set (ShadowPasses.install): a casting light collected, its values
	// the last written (at lightCount); returns its caster's index plus 1, or 0 when it is drawn without shadows. Without an initial
	// value, as the walk's hooks. The index isn't passed, as hxcpp boxes an integer past 255 passed through a function value.
	static var collectCaster:Null<helix.gyre.Light3d->Int>;
	// The shadows' casters written into the table from its texel firstCaster on. Set with collectCaster.
	static var writeCasters:Null<Void->Void>;
	// The casters' rows written into a program that reads them as uniforms. Set with collectCaster.
	static var writeFew:Null<Program->Void>;

	// The light volumes' hooks, set by the first bake (LightVolumes.install): the volumes of the layer walked found, as its lights start; whether a
	// light is baked into one of them; and whether something drawn is outside every one, and so is lit by the baked lights themselves.
	// Without initial values, as the walk's hooks.
	static var startVolumes:Null<Void->Void>;
	static var isBaked:Null<helix.gyre.Light3d->Bool>;
	static var readsBaked:Null<Void->Bool>;

	// The lit emitters' hook, set by the first one (EmitterLight.install): the heights their particles reach added. Without an initial value, as
	// the walk's hooks.
	static var reachEmitters:Null<Void->Void>;

	// Installs the lights' collection in the walk and their table in the models' pass, called by each light as it is created.
	static function install():Void {
		if (SceneWalk.collectLight == null) {
			SceneWalk.collectLight = collect;
			SceneWalk.startLights = start;
			ModelPass.writeLights = write;
		}
	}

	// The walk's lights forgotten, before the walk collects them again.
	static function start():Void {
		lightCount = 0;
		hemisphereCount = 0;
		frame++;
		if (startVolumes != null)
			startVolumes();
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
		var baked = light.baked && isBaked != null && isBaked(light);
		values[at + 17] = baked ? 1 : 0;
		values[at + 14] = !baked && light.castsShadows && light.shadowStrength > 0 && collectCaster != null ? collectCaster(light) : 0;
		values[at + 15] = light.specularIntensity;
		values[at + 16] = light.lightMask;
		lightCount++;
	}

	// A color's channels in linear light times an intensity, added to three values from an index.
	static function addColor(color:Int, intensity:Float, into:Array<Float>, at:Int):Void {
		into[at] += ModelPass.linear((color >> 16) & 0xff) * intensity;
		into[at + 1] += ModelPass.linear((color >> 8) & 0xff) * intensity;
		into[at + 2] += ModelPass.linear(color & 0xff) * intensity;
	}

	// The table built for the camera a layer is drawn by, from the lights collected: the lights written, listed by cell, and the lists.
	static function build(camera:Camera3d, settings:Null<helix.gyre.GraphicsSettings>):Void {
		built = frame;
		var limit = settings != null ? settings.maxLightsPerPixel : null;
		most = limit != null && limit > 0 ? limit : MOST_LIGHTS;
		order();
		tabled = directionalCount + placedCount > 0 || sun >= 0 && values[sun * LIGHT_VALUES + 14] > 0;
		entryCount = 0;
		firstCaster = firstCell = firstEntry = 0;
		if (!tabled)
			return;
		var lights = directionalCount + placedCount;
		firstCaster = lights * LIGHT_TEXELS;
		firstCell = firstCaster + (writeCasters != null ? ShadowPasses.MOST_CASTERS * CASTER_TEXELS : 0);
		firstEntry = firstCell + (placedCount > 0 ? CELLS >> 1 : 0);
		if (placedCount > 0)
			list(camera);
		fit(firstEntry + ((entryCount + 3) >> 2));
		for (i in 0...lights)
			writeLight(i * LIGHT_TEXELS * 4, written[i] * LIGHT_VALUES);
		if (writeCasters != null)
			writeCasters();
		if (sun >= 0)
			writeCasterLight(sun * LIGHT_VALUES);
		if (placedCount > 0)
			writeLists();
	}

	// The sun found, and the lights the table contains ordered: the other directional ones, the spot lights and the point lights with shadows, then the point
	// lights without shadows, those with a specular intensity first. The baked ones are last among the spot lights and among the point
	// lights, or left out while everything drawn is in a light volume.
	static function order():Void {
		var n = 0;
		sun = -1;
		casterCount = 0;
		var bakedRead = readsBaked != null && readsBaked();
		for (light in 0...lightCount)
			if (values[light * LIGHT_VALUES + 14] > 0)
				casterCount++;
		for (pass in 0...6) {
			for (light in 0...lightCount) {
				var at = light * LIGHT_VALUES;
				if (values[at + 10] <= 0)
					continue;
				var group = values[at] == DIRECTIONAL ? 0 : values[at] == SPOT
					|| values[at + 14] > 0
					|| values[at + 16] != -1 ? 1 : values[at + 15] > 0 ? 3 : 4;
				if (values[at + 17] > 0) {
					if (!bakedRead)
						continue;
					group = values[at] == SPOT ? 2 : 5;
				}
				if (group != pass)
					continue;
				if (group == 0 && sun < 0)
					sun = light;
				else
					written[n++] = light;
			}
			if (pass == 0)
				directionalCount = n;
			else if (pass == 1)
				firstBakedSpot = n;
			else if (pass == 2)
				firstPoint = n;
			else if (pass == 4)
				firstBakedPoint = n;
		}
		placedCount = n - directionalCount;
	}

	// The point and spot lights listed in the cells their spheres touch, in the camera's space: x right, y up, and the depth ahead.
	static function list(camera:Camera3d):Void {
		var view = camera.drawnViewProjection,
			projection = camera.drawnProjection;
		var first = directionalCount, last = first + placedCount;
		// The depths the lights reach, within the camera's.
		var least = camera.far, farthest = camera.near;
		for (i in first...last) {
			sphere(written[i] * LIGHT_VALUES);
			var depth = view.m3 * sphereX + view.m7 * sphereY + view.m11 * sphereZ + view.m15;
			if (depth + sphereRadius < camera.near || depth - sphereRadius > camera.far)
				continue;
			least = Math.min(least, depth - sphereRadius);
			farthest = Math.max(farthest, depth + sphereRadius);
		}
		farthest = clamp(farthest, camera.near, camera.far);
		var start = clamp(least, Math.max(farthest * FIRST_SLICE, camera.near), farthest);
		// The first slice starts at the camera, and the last one reaches past the farthest light.
		var ratio = Math.pow(farthest / start * 1.001, 1 / DEEP);
		sliceScale = 1 / Math.log(ratio);
		sliceOffset = -Math.log(start) * sliceScale;
		depths[0] = 0;
		for (z in 1...DEEP + 1)
			depths[z] = start * Math.pow(ratio, z);
		for (cell in 0...CELLS)
			cellCounts[cell] = 0;
		halfWidth = 1 / projection.m0;
		halfHeight = 1 / projection.m5;
		findEdges(ACROSS, halfWidth, wests, easts);
		findEdges(UP, halfHeight, souths, norths);
		findRead(view);
		spanCount = 0;
		for (i in first...last) {
			sphere(written[i] * LIGHT_VALUES);
			var x = (view.m0 * sphereX + view.m4 * sphereY + view.m8 * sphereZ + view.m12) * halfWidth,
				y = (view.m1 * sphereX + view.m5 * sphereY + view.m9 * sphereZ + view.m13) * halfHeight,
				depth = view.m3 * sphereX + view.m7 * sphereY + view.m11 * sphereZ + view.m15;
			listSphere(i, x, y, depth, sphereRadius, view);
		}
		for (cell in 0...CELLS)
			entryCount += cellCounts[cell] < most ? cellCounts[cell] : most;
	}

	// The edges of the view's columns or rows found in each slice: the least and the most of a cell's box, by slice and index.
	static function findEdges(count:Int, half:Float, leasts:Array<Float>, mosts:Array<Float>):Void {
		for (k in 0...DEEP)
			for (i in 0...count) {
				var least = edge(i, count, half),
					most = edge(i + 1, count, half);
				leasts[k * count + i] = least * (least < 0 ? depths[k + 1] : depths[k]);
				mosts[k * count + i] = most * (most < 0 ? depths[k] : depths[k + 1]);
			}
	}

	// The rows of cells found that reach between the lowest and the highest place lit. A row's heights are those of its corners, as the camera's
	// view is a pyramid. A place outside the view, as a particle's middle may be, reads the nearest cell, so the outer rows reach further out.
	static function findRead(view:Matrix4):Void {
		// How the height changes a unit right, up and ahead of the camera, and the camera's own.
		var rightY = view.m4 * halfWidth, upY = view.m5 * halfHeight;
		var ahead = view.m7;
		var height = -(rightY * view.m12 * halfWidth + upY * view.m13 * halfHeight + ahead * view.m15);
		// With multisampling, a pixel on a surface's edge is lit from a place past the edge, further away the further the surface is.
		var margin = depths[DEEP] / 100;
		var low = lowest - margin, high = highest + margin;
		var aside = Math.abs(rightY) * halfWidth * (1 + 2 / ACROSS);
		for (j in 0...UP) {
			var south = ahead + upY * edge(j == 0 ? -1 : j, UP, halfHeight),
				north = ahead + upY * edge(j == UP - 1 ? UP + 1 : j + 1, UP, halfHeight);
			var least = Math.min(south, north) - aside,
				most = Math.max(south, north) + aside;
			for (k in 0...DEEP)
				read[k * UP + j] = height + Math.max(most * depths[k], most * depths[k + 1]) >= low
					&& height + Math.min(least * depths[k], least * depths[k + 1]) <= high;
		}
	}

	// The heights of what the layer's lights light found: the lit parts' boxes, and where the lit particles are. They aren't limited when a part's
	// shader moves its vertices, as they may be outside its box.
	static function findHeights(pass:ModelPass):Void {
		lowest = Math.POSITIVE_INFINITY;
		highest = Math.NEGATIVE_INFINITY;
		var boxes = pass.partBoxes;
		for (part in 0...pass.partCount) {
			var material = pass.materials[part];
			if (material == null || !material.lit)
				continue;
			if (pass.programKeys[part] & ModelPass.SURFACE_SHADER != 0 && ModelPass.movesVertices(material)) {
				lowest = Math.NEGATIVE_INFINITY;
				highest = Math.POSITIVE_INFINITY;
				return;
			}
			reach(boxes[part * 6 + 1], boxes[part * 6 + 4]);
		}
		if (reachEmitters != null)
			reachEmitters();
	}

	// Heights the layer's lights light added to the lowest and the highest.
	static function reach(low:Float, high:Float):Void {
		if (low < lowest)
			lowest = low;
		if (high > highest)
			highest = high;
	}

	// The rows of cells a light's sphere touches found, and the light counted in each cell: each cell tested by its box around its corners. The cells
	// touched in a row are side by side, so the first and the last are computed.
	static function listSphere(light:Int, x:Float, y:Float, depth:Float, radius:Float, view:Matrix4):Void {
		// The light's place in the camera's space, which a spot light's sphere isn't around.
		var from = written[light] * LIGHT_VALUES;
		var worldX = values[from + 1],
			worldY = values[from + 2],
			worldZ = values[from + 3];
		var placeY = (view.m1 * worldX + view.m5 * worldY + view.m9 * worldZ + view.m13) * halfHeight,
			placeZ = view.m3 * worldX + view.m7 * worldY + view.m11 * worldZ + view.m15;
		placesX[light] = (view.m0 * worldX + view.m4 * worldY + view.m8 * worldZ + view.m12) * halfWidth;
		var counts = cellCounts, south = souths, north = norths, rows = read;
		for (k in 0...DEEP) {
			var near = depths[k], far = depths[k + 1];
			if (far < depth - radius || near > depth + radius)
				continue;
			var dz = outside(depth, near, far);
			var left = radius * radius - dz * dz;
			if (left <= 0)
				continue;
			var reach = Math.sqrt(left);
			var placeDz = outside(placeZ, near, far);
			// The columns and the rows a unit of length covers at the slice's start and at its end.
			var columnsNear = ACROSS / 2 / (halfWidth * (near > 0 ? near : NEAREST)),
				columnsFar = ACROSS / 2 / (halfWidth * far),
				rowsNear = UP / 2 / (halfHeight * (near > 0 ? near : NEAREST)),
				rowsFar = UP / 2 / (halfHeight * far);
			for (j in firstTouched(y - reach, rowsNear, rowsFar, UP)...lastTouched(y + reach, rowsNear, rowsFar, UP) + 1) {
				if (!rows[k * UP + j])
					continue;
				var below = south[k * UP + j], above = north[k * UP + j];
				var dy = outside(y, below, above);
				var rest = left - dy * dy;
				if (rest <= 0)
					continue;
				var across = Math.sqrt(rest);
				var first = firstTouched(x - across, columnsNear, columnsFar, ACROSS),
					last = lastTouched(x + across, columnsNear, columnsFar, ACROSS);
				if (first > last)
					continue;
				var row = (k * UP + j) * ACROSS, at = spanCount * SPAN_VALUES;
				spans[at] = light;
				spans[at + 1] = row;
				spans[at + 2] = first;
				spans[at + 3] = last;
				spans[at + 4] = k * ACROSS;
				var placeDy = outside(placeY, below, above);
				spanAsides[spanCount++] = placeDy * placeDy + placeDz * placeDz;
				for (cell in row + first...row + last + 1)
					counts[cell]++;
			}
		}
	}

	// A light listed in a ranked cell with room, or in place of the dimmest of a full one, which it is brighter than. The lights listed stay in order.
	static function rank(cell:Int, light:Int, brightness:Float):Void {
		var start = cellNexts[cell],
			count = rankedCounts[cell],
			entry = firstEntry * 4 + start,
			bright = brightnesses;
		if (count < most) {
			put(entry + count, light);
			bright[start + count] = brightness;
			rankedCounts[cell] = count + 1;
			if (count == 0 || brightness < leasts[cell]) {
				leasts[cell] = brightness;
				dimmests[cell] = count;
			}
			return;
		}
		// The ones after the dimmest are moved up, and the dimmest of those that remain is found on the way.
		var last = most - 1,
			removed = dimmests[cell],
			dimmest = last,
			least = brightness;
		for (n in 0...removed)
			if (bright[start + n] <= least) {
				least = bright[start + n];
				dimmest = n;
			}
		for (n in removed...last) {
			var next = bright[start + n + 1];
			bright[start + n] = next;
			put(entry + n, floatAt(entry + n + 1));
			if (next <= least) {
				least = next;
				dimmest = n;
			}
		}
		put(entry + last, light);
		bright[start + last] = brightness;
		dimmests[cell] = dimmest;
		leasts[cell] = least;
	}

	// An edge between the view's columns or rows, by its index, a unit of depth ahead.
	static inline function edge(index:Int, count:Int, half:Float):Float
		return (index * 2 / count - 1) * half;

	// The first column or row of a slice whose box reaches past a place, by how many of them a unit of length covers at the slice's start and at its
	// end. It may be `count`.
	static function firstTouched(place:Float, near:Float, far:Float, count:Int):Int {
		var at = place * (place < 0 ? near : far) + count / 2;
		return at <= 0 ? 0 : at >= count ? count : Std.int(at);
	}

	// The last column or row of a slice whose box starts before a place, which may be -1.
	static function lastTouched(place:Float, near:Float, far:Float, count:Int):Int {
		var at = place * (place < 0 ? far : near) + count / 2;
		return at <= 0 ? -1 : at >= count ? count - 1 : Std.int(at);
	}

	// How far a value is outside a range, 0 inside it.
	static inline function outside(value:Float, least:Float, most:Float):Float
		return value < least ? least - value : value > most ? value - most : 0;

	// The sphere sphere() computed: its middle in the world, and its radius.
	static var sphereX = 0.;
	static var sphereY = 0.;
	static var sphereZ = 0.;
	static var sphereRadius = 0.;

	// The sphere around where a point or spot light reaches, its values at an index: a point light's range around its place, and the
	// least around a spot light's cone, through its place and its rim at the range, or around the rim for a cone wider than a quarter turn.
	static function sphere(at:Int):Void {
		var range = values[at + 11], along = 0.;
		sphereRadius = range;
		if (values[at] == SPOT) {
			var cosine = values[at + 13];
			if (cosine * cosine > .5)
				along = sphereRadius = range / (2 * cosine);
			else {
				along = range * cosine;
				sphereRadius = range * Math.sqrt(1 - cosine * cosine);
			}
		}
		sphereX = values[at + 1] + values[at + 4] * along;
		sphereY = values[at + 2] + values[at + 5] * along;
		sphereZ = values[at + 3] + values[at + 6] * along;
	}

	// The table's bytes fitted to a count of texels, in whole rows, a quarter more than required as they grow.
	static function fit(texels:Int):Void {
		var needed = Math.ceil(texels / ROW);
		if (needed <= rows)
			return;
		rows = needed + (needed >> 2);
		table = Bytes.alloc(rows * ROW * 16);
		#if js
		floats = new js.lib.Float32Array(table.getData());
		#end
	}

	// A float of the table written, by its index.
	static inline function put(at:Int, value:Float):Void {
		#if js
		floats[at] = value;
		#else
		table.setFloat(at << 2, value);
		#end
	}

	// A float of the table read, by its index.
	static inline function floatAt(at:Int):Float
		return #if js floats[at] #else table.getFloat(at << 2) #end;

	// A light written into the table at a float's index, its values read from an index, as lights.glsl states them.
	static function writeLight(at:Int, from:Int):Void {
		for (k in 0...3) {
			put(at + k, values[from + 1 + k]);
			put(at + 4 + k, values[from + 7 + k]);
			put(at + 8 + k, values[from + 4 + k]);
		}
		var range = values[from + 11];
		put(at + 3, range > 0 ? 1 / (range * range) : 0);
		put(at + 7, values[from + 15]);
		var mask = Std.int(values[from + 16]);
		put(at + 11, values[from] - 1 + (mask != -1 ? 4 : 0) + 8 * values[from + 14]);
		put(at + 12, values[from + 12]);
		put(at + 13, values[from + 13]);
		put(at + 14, mask & 0xffff);
		put(at + 15, mask >>> 16);
		writeCasterLight(from);
	}

	// A casting light's place and range written into its caster's record, or the direction toward a directional light and 0.
	static function writeCasterLight(from:Int):Void {
		var caster = Std.int(values[from + 14]);
		if (caster > 0) {
			var own = (firstCaster + caster * CASTER_TEXELS) * 4 - 4;
			for (k in 0...3)
				put(own + k, values[from] == DIRECTIONAL ? -values[from + 4 + k] : values[from + 1 + k]);
			put(own + 3, values[from + 11]);
		}
	}

	// The cells and their lists written into the table, each list in the lights' order. A ranked cell lists its brightest lights: a light's brightness is
	// as lights.glsl dims it, at the cell's nearest point to it, and a light that casts shadows is brighter than any that doesn't. A baked one is
	// darker than any that isn't, as it lights what is outside the light volumes alone.
	static function writeLists():Void {
		var at = firstCell * 4, next = 0, full = most;
		var counts = cellCounts, nexts = cellNexts, ranked = rankedCounts, dim = leasts, west = wests, east = easts;
		for (cell in 0...CELLS) {
			var count = counts[cell];
			if (count > full) {
				count = full;
				ranked[cell] = 0;
			}
			put(at + cell * 2, next);
			put(at + cell * 2 + 1, count);
			nexts[cell] = next;
			next += count;
		}
		while (full < MOST_LIGHTS && brightnesses.length < next)
			brightnesses.push(0);
		at = firstEntry * 4;
		for (n in 0...spanCount) {
			var span = n * SPAN_VALUES;
			var light = spans[span],
				row = spans[span + 1],
				columns = spans[span + 4],
				aside = spanAsides[n];
			var from = written[light] * LIGHT_VALUES,
				x = placesX[light],
				range = values[from + 11];
			var bright = values[from + 7] + values[from + 8] + values[from + 9],
				added = values[from + 17] > 0 ? -CASTS : values[from + 14] > 0 ? CASTS : 0,
				fading = 1 / (range * range);
			for (i in spans[span + 2]...spans[span + 3] + 1) {
				var cell = row + i;
				if (counts[cell] <= full) {
					put(at + nexts[cell]++, light);
					continue;
				}
				var dx = outside(x, west[columns + i], east[columns + i]);
				var distance2 = dx * dx + aside, share = distance2 * fading;
				var fade = share < 1 ? 1 - share * share : 0.;
				// A light in the cell or beside it isn't brighter without limit.
				var brightness = added + bright * fade * fade / (distance2 > .01 ? distance2 : .01);
				if (ranked[cell] < full || brightness > dim[cell])
					rank(cell, light, brightness);
			}
		}
	}

	static inline function clamp(value:Float, least:Float, most:Float):Float
		return value < least ? least : value > most ? most : value;

	// The light layers the sun lights written into a lit program, beside those its draws' surfaces are in.
	static function writeSunMask(p:Program, mask:Int):Void {
		var block = p.blockOf("lightLayers"), at = p.offsetOf("lightLayers");
		block.setFloat(at, mask & 0xffff);
		block.setFloat(at + 4, mask >>> 16);
	}

	// The layer's lights written into a lit program, once a walk: the table built and uploaded by the walk's first draw, then where its
	// parts are, the camera's rows and the hemisphere lights' sum; and the table bound. False when the layer doesn't have any visible
	// light, so the default sun and its ambient light the draw.
	static function write(pass:ModelPass, p:Program):Bool {
		if (lightCount == 0 && hemisphereCount == 0)
			return false;
		if (built != frame) {
			findHeights(pass);
			build(pass.camera, pass.application.installedGraphicsSettings);
			if (tabled)
				pass.uploadLights(table, rows);
		}
		p.textures[p.lightSlot] = tabled ? pass.lightTexture : 0;
		if (p.lightFrame == frame)
			return true;
		p.lightFrame = frame;
		if (sun >= 0) {
			var at = sun * LIGHT_VALUES;
			ModelPass.writeFour(p, "sunDirection", -values[at + 4], -values[at + 5], -values[at + 6], values[at + 14]);
			ModelPass.writeFour(p, "sunColor", values[at + 7], values[at + 8], values[at + 9], values[at + 15]);
			writeSunMask(p, Std.int(values[at + 16]));
		} else {
			ModelPass.writeFour(p, "sunDirection", 0, 1, 0, 0);
			ModelPass.writeFour(p, "sunColor", 0, 0, 0, 0);
		}
		ModelPass.writeFour(p, "lightCounts", directionalCount, firstPoint, firstCell, firstEntry);
		var m = pass.viewProjection;
		ModelPass.writeFour(p, "lightViewX", m.m0, m.m4, m.m8, m.m12);
		ModelPass.writeFour(p, "lightViewY", m.m1, m.m5, m.m9, m.m13);
		ModelPass.writeFour(p, "lightViewW", m.m3, m.m7, m.m11, m.m15);
		ModelPass.writeFour(p, "lightSlices", sliceScale, sliceOffset, casterCount > MOST_LOOKED_UP ? 2 : (entryCount > 0 ? 1 : 0) + casterCount / 16,
			firstCaster);
		if (p.castersPlace != null && writeFew != null)
			writeFew(p);
		if (p.volumeSlot >= 0)
			ModelPass.writeFour(p, "lightVolumeLights", firstBakedSpot, firstBakedPoint, 0, 0);
		ModelPass.writeVector(p, "skyLight", sky[0], sky[1], sky[2]);
		ModelPass.writeVector(p, "groundLight", ground[0], ground[1], ground[2]);
		return true;
	}
}
