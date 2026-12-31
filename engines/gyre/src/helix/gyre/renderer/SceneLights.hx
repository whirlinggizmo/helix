package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.math.Matrix4;

/** The lights of a layer and the table its lit draws read them from: the walk collects each visible light at its drawn world matrix, and
	the layer's first lit draw writes them into a data texture with a list for each cell of the camera's view, so each pixel is lit by
	every light that reaches it, or by the brightest up to `GraphicsSettings.maxLightsPerPixel` (`lights.glsl`). The hemisphere lights are summed into one sky and one ground color.

	The view is divided into `ACROSS` by `UP` by `DEEP` cells. The slices of the depth cover the depths the point and spot lights reach,
	each deeper than the one before by one ratio. A light is listed in each cell its sphere touches: a point light's its range, a spot
	light's the least one around its cone. The spot lights and the point lights with shadows are listed first, then the other point lights, those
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
	// and the first point light without shadows; the lists' entries, each a cell and a light of the table, in the lights' order; how many a cell contains, then where
	// its next entry is written; and the least depth of each slice, with the last one's end.
	static final written:Array<Int> = [];
	static var directionalCount = 0;
	static var placedCount = 0;
	static var firstPoint = 0;
	// The first baked spot light and the first baked point light of the table, each at the end of its group (lights.glsl). They are written
	// only when a surface or an emitter is outside every light volume.
	static var firstBakedSpot = 0;
	static var firstBakedPoint = 0;
	static final entryCells:Array<Int> = [];
	static final entryLights:Array<Int> = [];
	static var entryCount = 0;
	static final cellCounts:Array<Int> = [for (_ in 0...CELLS) 0];
	static final cellNexts:Array<Int> = [for (_ in 0...CELLS) 0];
	static final depths:Array<Float> = [for (_ in 0...DEEP + 1) 0.];
	// The edges of the view's columns in each slice, in the camera's space: the least and the most of a cell's box across, by slice and
	// column.
	static final wests:Array<Float> = [for (_ in 0...DEEP * ACROSS) 0.];
	static final easts:Array<Float> = [for (_ in 0...DEEP * ACROSS) 0.];
	// The most lights a cell lists, 0 for all. With a most, each cell's lights and how bright each is there, `most` of them by its index, in the
	// lights' order; and once it is full, its dimmest one's place among them and brightness.
	static var most = 0;
	static final retained:Array<Int> = [];
	static final brightnesses:Array<Float> = [];
	static final dimmests:Array<Int> = [for (_ in 0...CELLS) 0];
	static final leasts:Array<Float> = [for (_ in 0...CELLS) 0.];
	// Added to the brightness of a light that casts shadows, and subtracted from a baked one's.
	static inline final CASTS = 1e9;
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
		most = limit != null ? limit : 0;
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
		for (k in 0...DEEP)
			for (i in 0...ACROSS) {
				var west = edge(i, ACROSS, halfWidth),
					east = edge(i + 1, ACROSS, halfWidth);
				wests[k * ACROSS + i] = west * (west < 0 ? depths[k + 1] : depths[k]);
				easts[k * ACROSS + i] = east * (east < 0 ? depths[k] : depths[k + 1]);
			}
		while (retained.length < CELLS * most) {
			retained.push(0);
			brightnesses.push(0);
		}
		for (i in first...last) {
			sphere(written[i] * LIGHT_VALUES);
			var x = (view.m0 * sphereX + view.m4 * sphereY + view.m8 * sphereZ + view.m12) * halfWidth,
				y = (view.m1 * sphereX + view.m5 * sphereY + view.m9 * sphereZ + view.m13) * halfHeight,
				depth = view.m3 * sphereX + view.m7 * sphereY + view.m11 * sphereZ + view.m15;
			listSphere(i, x, y, depth, sphereRadius, view);
		}
	}

	// A light of the table listed in each cell a sphere touches: each cell tested by its box around its corners. The cells touched in a row
	// are side by side, so the first and the last are computed.
	static function listSphere(light:Int, x:Float, y:Float, depth:Float, radius:Float, view:Matrix4):Void {
		// The light's place in the camera's space, which a spot light's sphere isn't around, and how it dims.
		var from = written[light] * LIGHT_VALUES;
		var placeX = 0., placeY = 0., placeZ = 0., bright = 0., added = 0., fading = 0.;
		if (most > 0) {
			var worldX = values[from + 1],
				worldY = values[from + 2],
				worldZ = values[from + 3],
				range = values[from + 11];
			placeX = (view.m0 * worldX + view.m4 * worldY + view.m8 * worldZ + view.m12) * halfWidth;
			placeY = (view.m1 * worldX + view.m5 * worldY + view.m9 * worldZ + view.m13) * halfHeight;
			placeZ = view.m3 * worldX + view.m7 * worldY + view.m11 * worldZ + view.m15;
			bright = values[from + 7] + values[from + 8] + values[from + 9];
			added = values[from + 17] > 0 ? -CASTS : values[from + 14] > 0 ? CASTS : 0;
			fading = 1 / (range * range);
		}
		var counts = cellCounts, dim = leasts, west = wests, east = easts, full = most;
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
			for (j in firstTouched(y - reach, near, far, halfHeight, UP)...lastTouched(y + reach, near, far, halfHeight, UP) + 1) {
				var below = edge(j, UP, halfHeight),
					above = edge(j + 1, UP, halfHeight);
				below *= below < 0 ? far : near;
				above *= above < 0 ? near : far;
				var dy = outside(y, below, above);
				var rest = left - dy * dy;
				if (rest <= 0)
					continue;
				var across = Math.sqrt(rest);
				var first = firstTouched(x - across, near, far, halfWidth, ACROSS),
					last = lastTouched(x + across, near, far, halfWidth, ACROSS);
				var row = (k * UP + j) * ACROSS;
				if (most == 0) {
					for (i in first...last + 1) {
						cellCounts[row + i]++;
						entryCells[entryCount] = row + i;
						entryLights[entryCount++] = light;
					}
					continue;
				}
				var placeDy = outside(placeY, below, above);
				var aside = placeDy * placeDy + placeDz * placeDz;
				for (i in first...last + 1) {
					var dx = outside(placeX, west[k * ACROSS + i], east[k * ACROSS + i]);
					var distance2 = dx * dx + aside,
						share = distance2 * fading;
					var fade = share < 1 ? 1 - share * share : 0.;
					// A light in the cell or beside it isn't brighter without limit.
					var brightness = added + bright * fade * fade / (distance2 > .01 ? distance2 : .01);
					if (counts[row + i] < full || brightness > dim[row + i])
						retain(row + i, light, brightness);
				}
			}
		}
	}

	// A light listed in a cell with room, or in place of the dimmest of a full one, which it is brighter than. The lights retained stay in order.
	// A light's brightness is as lights.glsl dims it, at the cell's nearest point to it, and a light that casts shadows is brighter than any
	// that doesn't. A baked one is darker than any that isn't, as it lights what is outside the light volumes alone.
	static function retain(cell:Int, light:Int, brightness:Float):Void {
		var start = cell * most, count = cellCounts[cell];
		if (count == most) {
			for (at in start + dimmests[cell]...start + most - 1) {
				retained[at] = retained[at + 1];
				brightnesses[at] = brightnesses[at + 1];
			}
			count--;
		} else {
			cellCounts[cell]++;
			entryCount++;
		}
		retained[start + count] = light;
		brightnesses[start + count] = brightness;
		if (count + 1 < most)
			return;
		var dimmest = 0, least = brightnesses[start];
		for (n in 1...most)
			if (brightnesses[start + n] < least) {
				least = brightnesses[start + n];
				dimmest = n;
			}
		dimmests[cell] = dimmest;
		leasts[cell] = least;
	}

	// An edge between the view's columns or rows, by its index, a unit of depth ahead.
	static inline function edge(index:Int, count:Int, half:Float):Float
		return (index * 2 / count - 1) * half;

	// The first column or row of a slice whose box reaches past a place, which may be `count`.
	static function firstTouched(place:Float, near:Float, far:Float, half:Float, count:Int):Int {
		if (place < 0 && near <= 0)
			return 0;
		return Std.int(clamp((place / ((place < 0 ? near : far) * half) + 1) * count / 2, 0, count));
	}

	// The last column or row of a slice whose box starts before a place, which may be -1.
	static function lastTouched(place:Float, near:Float, far:Float, half:Float, count:Int):Int {
		if (place >= 0 && near <= 0)
			return count - 1;
		return Math.ceil(clamp((place / ((place < 0 ? far : near) * half) + 1) * count / 2, 0, count)) - 1;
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

	// The cells and their lists written into the table, each list in the lights' order.
	static function writeLists():Void {
		var at = firstCell * 4, next = 0;
		for (cell in 0...CELLS) {
			var count = cellCounts[cell];
			put(at + cell * 2, next);
			put(at + cell * 2 + 1, count);
			cellNexts[cell] = next;
			next += count;
		}
		at = firstEntry * 4;
		if (most > 0) {
			for (cell in 0...CELLS)
				for (n in 0...cellCounts[cell])
					put(at + cellNexts[cell] + n, retained[cell * most + n]);
			return;
		}
		for (entry in 0...entryCount) {
			var cell = entryCells[entry];
			put(at + cellNexts[cell], entryLights[entry]);
			cellNexts[cell]++;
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
