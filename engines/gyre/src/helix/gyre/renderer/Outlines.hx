package helix.gyre.renderer;

import helix.geometry.Aabb3d;
import helix.math.Matrix4;
import helix.platform.Blend;
import helix.platform.IGraphics;
import helix.services.shaders.Shader;

/** The outlines of the models (`Model3d.outlineColor`), drawn over a layer's finished image (`SceneImages`).

	Once the layer's image is drawn, its outlined models are drawn again into a mask, each in its color, with the parts of the scene that may be in
	front of them, clear, so what is behind a wall isn't in the mask. The parts are those the models' pass drew (`ModelPass`), posed as they were.
	The line is drawn around the mask's shapes as the image is drawn over the next one or the screen, after its effects, over the rectangle the
	models are in. Each width and opacity of line has a mask of its own.

	Installed by the first `outlineColor` set, so an application without outlines doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class Outlines {
	// The outlined models, in any layer: those whose color isn't clear.
	static final models:Array<Model3d> = [];
	static var installed:Null<Outlines> = null;

	final renderer:Renderer;
	final graphics:IGraphics;
	final settings:GraphicsSettings;
	// The masks, one for each width and opacity of line in the layer: each one's render target, with its size and its samples, and this frame's
	// width of line, in design pixels, its opacity, 0 to 255, and its rectangle, in pixels from the top left: left, top, right and bottom.
	final targets:Array<Int> = [];
	final targetWidths:Array<Int> = [];
	final targetHeights:Array<Int> = [];
	final targetSamples:Array<Int> = [];
	final widths:Array<Float> = [];
	final alphas:Array<Int> = [];
	final rectangles:Array<Float> = [];
	// The pixels a design pixel spans.
	var lineScale = 1.;
	var maskCount = 0;
	// The farthest the outlined models of a mask are, along the camera's view.
	var farthest = 0.;
	// A part's rectangle in the view, from -1 to 1, and how near and how far it is, as place writes them.
	var left = 0.;
	var top = 0.;
	var right = 0.;
	var bottom = 0.;
	var nearest = 0.;
	var furthest = 0.;
	// The shapes' programs and their pipelines: static, and mirrored; skinned, and mirrored.
	var program:Null<Program> = null;
	var skinnedProgram:Null<Program> = null;
	final pipelines = [0, 0, 0, 0];
	final line:ImageDraw;
	final buffers = [0, 0];
	final offsets = [0, 0];
	final skinBuffers = [0, 0, 0];
	final skinOffsets = [0, 0, 0];
	final noTextures:Array<Int> = [];
	final noSamplings:Array<helix.platform.Sampling> = [];
	final skinTextures = [0];
	final skinSamplings:Array<helix.platform.Sampling> = [new helix.platform.Sampling(Nearest, Clamp, Clamp)];

	// A model's outline set: listed while its color isn't clear.
	static function change(model:Model3d):Void {
		var listed = models.indexOf(model) >= 0,
			outlined = model.outlineColor >>> 24 != 0;
		if (outlined && !listed)
			models.push(model);
		else if (!outlined && listed)
			models.remove(model);
		if (Renderer.useOutlines == null) {
			Renderer.useOutlines = use;
			SceneImages.hasOutlines = has;
			SceneImages.prepareOutlines = (_, layer) -> installed.prepare(layer);
			SceneImages.drawOutlines = _ -> installed.draw();
		}
	}

	// Before a frame's images: the images and the outlines created at the first layer with an outlined model.
	static function use(renderer:Renderer, scene:Scene):Void {
		if (models.length == 0)
			return;
		var any = false;
		for (layer in scene.sceneLayers)
			any = any || has(layer);
		if (!any)
			return;
		var application = scene.owner;
		if (renderer.drawLayers == null)
			SceneImages.apply(renderer, application.graphicsSettings);
		if (installed == null || installed.renderer != renderer)
			installed = new Outlines(renderer, application.graphicsSettings);
	}

	// Whether a visible model of a layer is outlined.
	static function has(layer:SceneLayer):Bool {
		var i = models.length;
		while (i-- > 0) {
			var model = models[i];
			if (model.disposed) {
				models.splice(i, 1);
				continue;
			}
			if (!(model.outlineWidth > 0))
				continue;
			var node:Node3d = model;
			while (node.visible && node.parent != null)
				node = node.parent;
			if (node.visible && node.rootOf != null && node.rootOf == cast layer)
				return true;
		}
		return false;
	}

	function new(renderer:Renderer, settings:GraphicsSettings) {
		this.renderer = renderer;
		this.settings = settings;
		graphics = renderer.graphics;
		line = new ImageDraw(renderer, Shader.compile("shaders/scene_image.vert", "shaders/outline.frag"), Blend.ALPHA);
		renderer.restores.push(() -> for (i in 0...targets.length)
			targetWidths[i] = 0);
	}

	static function outlined(model:Null<Model3d>):Bool
		return model != null && model.outlineColor >>> 24 != 0 && model.outlineWidth > 0;

	// The masks of the layer whose image was just drawn, from the parts the models' pass drew.
	function prepare(layer:SceneLayer):Void {
		maskCount = 0;
		var pass = renderer.installedModelPass;
		if (pass == null)
			return;
		for (part in 0...pass.partCount) {
			var model = pass.partModels[part];
			if (!outlined(model))
				continue;
			var known = false;
			for (i in 0...maskCount)
				known = known || lined(pass, part, i);
			if (!known) {
				widths[maskCount] = model.outlineWidth;
				alphas[maskCount] = model.outlineColor >>> 24;
				if (targets.length == maskCount) {
					targets.push(0);
					targetWidths.push(0);
					targetHeights.push(0);
					targetSamples.push(0);
				}
				maskCount++;
			}
		}
		for (i in 0...maskCount)
			drawMask(pass, i, layer.scene.owner.window);
	}

	// A mask drawn: the models outlined in its width, and what may cover them.
	function drawMask(pass:ModelPass, mask:Int, window:helix.services.window.Window):Void {
		lineScale = window.scaleX;
		var x0 = 1., y0 = 1., x1 = -1., y1 = -1.;
		farthest = 0;
		for (part in 0...pass.partCount) {
			if (!lined(pass, part, mask))
				continue;
			place(pass, part);
			x0 = Math.min(x0, left);
			y0 = Math.min(y0, top);
			x1 = Math.max(x1, right);
			y1 = Math.max(y1, bottom);
			farthest = Math.max(farthest, furthest);
		}
		var width = renderer.frameWidth, height = renderer.frameHeight;
		fitTarget(mask, width, height);
		// The rectangle in pixels, with room for the line, within the layer's viewport.
		var room = widths[mask] * lineScale + 1, r = mask * 4;
		var across = window.viewportWidth / 2,
			down = window.viewportHeight / 2;
		rectangles[r] = Math.max(Math.ffloor(window.viewportX + (x0 + 1) * across - room), window.viewportX);
		rectangles[r + 1] = Math.max(Math.ffloor(window.viewportY + (y0 + 1) * down - room), window.viewportY);
		rectangles[r + 2] = Math.min(Math.fceil(window.viewportX + (x1 + 1) * across + room), window.viewportX + window.viewportWidth);
		rectangles[r + 3] = Math.min(Math.fceil(window.viewportY + (y1 + 1) * down + room), window.viewportY + window.viewportHeight);
		// The parts drawn, in the models' pass's order after its own: the opaque ones that may cover, or are outlined, then the blended ones outlined.
		var base = pass.opaqueCount, count = 0;
		for (k in 0...pass.opaqueCount) {
			var part = pass.order[k];
			if (!lined(pass, part, mask)) {
				place(pass, part);
				if (right < x0 || left > x1 || bottom < y0 || top > y1 || nearest > farthest)
					continue;
			}
			pass.order[base + count++] = part;
		}
		for (part in 0...pass.partCount)
			if (pass.materials[part].blendState > ModelPass.OPAQUE && lined(pass, part, mask))
				pass.order[base + count++] = part;
		graphics.beginTargetPass(targets[mask], 0, 0, 0, 0);
		var offset = pass.appendRecords(base, count);
		var before = renderer.passWidth, beforeHeight = renderer.passHeight;
		renderer.passWidth = width;
		renderer.passHeight = height;
		renderer.applyWindowViewport(window);
		var first = base, end = base + count;
		while (first < end) {
			var last = runEnd(pass, first, end, mask);
			drawRun(pass, first, last - first, first - base, offset, mask);
			first = last;
		}
		graphics.endTargetPass();
		renderer.passWidth = before;
		renderer.passHeight = beforeHeight;
	}

	// Whether a part's model is outlined by a mask's line.
	function lined(pass:ModelPass, part:Int, mask:Int):Bool {
		var model = pass.partModels[part];
		return outlined(model) && model.outlineWidth == widths[mask] && model.outlineColor >>> 24 == alphas[mask];
	}

	// The end of the run of one shape and one color that starts at an index of the pass's order.
	function runEnd(pass:ModelPass, first:Int, end:Int, mask:Int):Int {
		var order = pass.order,
			lead = order[first],
			color = colorOf(pass, lead, mask),
			last = first + 1;
		while (last < end) {
			var part = order[last];
			if (pass.meshKeys[part] != pass.meshKeys[lead]
				|| pass.programKeys[part] != pass.programKeys[lead]
				|| pass.materialKeys[part] != pass.materialKeys[lead]
				|| colorOf(pass, part, mask) != color)
				break;
			last++;
		}
		return last;
	}

	// A part's outline color, or 0 for one that only covers.
	function colorOf(pass:ModelPass, part:Int, mask:Int):Int
		return lined(pass, part, mask) ? pass.partModels[part].outlineColor : 0;

	// A run of one mesh drawn into the mask, through its surface shader's caster when that discards or moves a vertex.
	function drawRun(pass:ModelPass, first:Int, instances:Int, firstInstance:Int, offset:Int, mask:Int):Void {
		var lead = pass.order[first];
		var copy = pass.copies[lead],
			material = pass.materials[lead],
			kind = pass.programKeys[lead],
			color = colorOf(pass, lead, mask);
		var skinned = kind & ModelPass.SKINNED != 0,
			mirrored = kind & ModelPass.MIRRORED != 0;
		pass.meshesUpload(copy);
		var p:Program, pipeline:Int, textures = noTextures, samplings = noSamplings;
		if (kind & ModelPass.SURFACE_SHADER != 0 && ModelPass.castsBySurface(material)) {
			pass.hookKind = ModelPass.CASTER + (skinned ? ModelPass.SKINNED : 0);
			p = ModelPass.surfaceProgram(pass, material);
			var slot = mirrored ? 4 : 1;
			if (p.pipelines[slot] == 0)
				p.pipelines[slot] = pass.createPipeline(p, true, ModelPass.OPAQUE, mirrored, skinned, false);
			pipeline = p.pipelines[slot];
			pass.writeColor(p, material.color);
			ModelPass.writeVector(p, "surfaceMaterial", material.metallic, material.roughness, 0);
			ModelPass.writeVector(p, "cameraPosition", pass.cameraWorld.m12, pass.cameraWorld.m13, pass.cameraWorld.m14);
			ModelPass.writeSurface(pass, p, material);
			p.blockOf("gyreShadowPass").setFloat(p.offsetOf("gyreShadowPass"), 0);
			textures = p.textures;
			samplings = p.samplings;
			if (p.surfaceSlot >= 0)
				textures[p.surfaceSlot] = pass.partTextures[lead];
			if (skinned)
				textures[p.paletteSlot] = pass.paletteTexture;
		} else {
			p = useProgram(skinned);
			var slot = (skinned ? 2 : 0) + (mirrored ? 1 : 0);
			if (pipelines[slot] == 0)
				pipelines[slot] = createPipeline(p, skinned, mirrored);
			pipeline = pipelines[slot];
			if (skinned) {
				skinTextures[0] = pass.paletteTexture;
				textures = skinTextures;
				samplings = skinSamplings;
			}
		}
		pass.writeViewProjection(p, pass.viewProjection);
		ModelPass.writeFour(p, "gyreMask", ((color >> 16) & 0xff) / 255, ((color >> 8) & 0xff) / 255, (color & 0xff) / 255, color == 0 ? 0 : 1);
		var bound = skinned ? skinBuffers : buffers,
			at = skinned ? skinOffsets : offsets;
		bound[0] = copy.vertexBuffer;
		bound[1] = pass.buffer;
		at[1] = offset;
		if (skinned)
			bound[2] = copy.skinBuffer;
		graphics.draw(pipeline, bound, at, copy.indexBuffer, 0, copy.indexCount, firstInstance, instances, textures, samplings, p.uniforms);
		helix.gyre.Performance.countDraw(copy.indexCount, instances);
	}

	// The lines drawn over the pass, whose image was drawn first.
	function draw():Void {
		var p = line.program,
			across = renderer.passWidth / renderer.frameWidth,
			down = renderer.passHeight / renderer.frameHeight;
		for (mask in 0...maskCount) {
			var r = mask * 4;
			var x = Math.floor(rectangles[r] * across),
				y = Math.floor(rectangles[r + 1] * down);
			var width = Math.ceil(rectangles[r + 2] * across) - x,
				height = Math.ceil(rectangles[r + 3] * down) - y;
			if (width <= 0 || height <= 0)
				continue;
			line.textures[0] = targets[mask];
			ModelPass.writeFour(p, "outlineRectangle", x / renderer.passWidth, y / renderer.passHeight, width / renderer.passWidth,
				height / renderer.passHeight);
			ModelPass.writeFour(p, "outlineLine", 1 / renderer.frameWidth, 1 / renderer.frameHeight, widths[mask] * lineScale, alphas[mask] / 255);
			line.drawAt(x, renderer.passHeight - y - height, width, height);
		}
	}

	// A part's box in the view, its corners projected: the whole view for one that reaches behind the camera.
	function place(pass:ModelPass, part:Int):Void {
		var boxes = pass.partBoxes, b = part * 6, m = pass.viewProjection;
		left = top = nearest = Math.POSITIVE_INFINITY;
		right = bottom = furthest = Math.NEGATIVE_INFINITY;
		for (corner in 0...8) {
			var x = boxes[b + (corner & 1 != 0 ? 3 : 0)],
				y = boxes[b + (corner & 2 != 0 ? 4 : 1)],
				z = boxes[b + (corner & 4 != 0 ? 5 : 2)];
			var w = m.m3 * x + m.m7 * y + m.m11 * z + m.m15;
			nearest = Math.min(nearest, w);
			furthest = Math.max(furthest, w);
			if (w <= 1e-4) {
				left = top = -1;
				right = bottom = 1;
				continue;
			}
			var u = (m.m0 * x + m.m4 * y + m.m8 * z + m.m12) / w,
				v = -(m.m1 * x + m.m5 * y + m.m9 * z + m.m13) / w;
			left = Math.min(left, u);
			right = Math.max(right, u);
			top = Math.min(top, v);
			bottom = Math.max(bottom, v);
		}
		left = Math.max(left, -1);
		top = Math.max(top, -1);
		right = Math.min(right, 1);
		bottom = Math.min(bottom, 1);
	}

	// A mask's render target, created again as the window's size or the samples change: with 4 samples at least, where the GPU has them, so a
	// line is smooth on both its sides.
	function fitTarget(mask:Int, width:Int, height:Int):Void {
		var samples = settings.msaaSampleCount;
		if (samples < 4)
			samples = graphics.getMaxRenderTargetMsaaSampleCount(Rgba8) < 4 ? 1 : 4;
		if (targetWidths[mask] == width && targetHeights[mask] == height && targetSamples[mask] == samples)
			return;
		if (targets[mask] != 0)
			graphics.disposeTexture(targets[mask]);
		targets[mask] = graphics.createRenderTarget(width, height, Rgba8, Buffer, samples);
		targetWidths[mask] = width;
		targetHeights[mask] = height;
		targetSamples[mask] = samples;
	}

	// The shapes' program, static or skinned, created at its first draw: the shadow casters' vertices, and the mask's color.
	function useProgram(skinned:Bool):Program {
		if (skinned) {
			if (skinnedProgram == null)
				skinnedProgram = new Program(graphics, Shader.compile("shaders/caster_skinned.vert", "shaders/outline_mask.frag"));
			return skinnedProgram;
		}
		if (program == null)
			program = new Program(graphics, Shader.compile("shaders/caster.vert", "shaders/outline_mask.frag"));
		return program;
	}

	// A shape's pipeline: the models' pass's for an opaque part, with the mesh's positions alone.
	function createPipeline(p:Program, skinned:Bool, mirrored:Bool):Int {
		var s = p.shader;
		var instances:Array<helix.platform.VertexAttribute> = [
			{slot: s.getAttribute("instanceRow0").slot, format: Float4, offset: 0},
			{slot: s.getAttribute("instanceRow1").slot, format: Float4, offset: 16},
			{slot: s.getAttribute("instanceRow2").slot, format: Float4, offset: 32}
		];
		var from:Array<helix.platform.VertexBuffer> = [
			{
				stride: GpuMeshes.VERTEX_BYTES,
				instanced: false,
				attributes: [{slot: s.getAttribute("vertexPosition").slot, format: Float3, offset: 0}]
			},
			{stride: ModelPass.RECORD_BYTES, instanced: true, attributes: instances}
		];
		if (skinned) {
			instances.push({slot: s.getAttribute("instanceBone").slot, format: Float1, offset: 52});
			from.push({
				stride: GpuMeshes.SKIN_BYTES,
				instanced: false,
				attributes: [
					{slot: s.getAttribute("vertexJoints").slot, format: UShort4Norm, offset: 0},
					{slot: s.getAttribute("vertexWeights").slot, format: UShort4Norm, offset: 8}
				]
			});
		}
		return graphics.createPipeline({
			shader: p.handle,
			buffers: from,
			primitive: Triangles,
			indexed: true,
			blend: Blend.OPAQUE,
			depthTest: LessEqual,
			depthWrite: true,
			cull: Back,
			clockwise: mirrored,
			depthOnly: false,
			flip: ViewProjection,
			flipBlockSlot: p.placeOf("viewProjection").blockSlot,
			flipOffset: p.placeOf("viewProjection").offset
		});
	}
}
