package helix.gyre.renderer;

import helix.gyre.LightVolume3d;
import helix.math.Matrix4;
import helix.services.shaders.Shader;

/** The light volumes (`LightVolume3d`): their bakes computed a few milliseconds a frame (`LightBake`), and the lit surfaces and particles inside
	them drawn through programs that read their cells (`lights.glsl`).

	As a layer is walked, the baked volumes that are visible in it are found. A light baked into one is left out of the light table, unless
	something lit is drawn that isn't wholly inside a volume: the table then has the baked lights, each group's last, and a pixel inside a
	volume passes over them. A part is drawn with the volume its box's middle is in, or else the first its box touches.

	Linked by `LightVolume3d` alone, and installed by the first bake, so other layers' lit surfaces are drawn through the programs they had. */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.Application)
class LightVolumes {
	// The milliseconds of a frame a bake is computed for.
	static inline final BUDGET = .008;

	// Every volume baked, and those of the layer walked now that light it.
	static final volumes:Array<LightVolume3d> = [];
	static final found:Array<LightVolume3d> = [];
	// Whether something lit is outside the volumes, or partly, in the layer walked now.
	static var outside = false;
	// The programs of the parts of Gyre's own materials: for few casting lights, static and skinned, then the mapped ones, then those
	// with decals, which are drawn for more casting lights too, then the first four for one casting light.
	static final programs:Array<Null<Program>> = [for (_ in 0...10) null];
	static var owner:Null<Renderer> = null;
	// The applications whose frames compute the bakes.
	static final polled:Array<Application> = [];
	static final baking:Array<LightVolume3d> = [];

	static function install():Void {
		if (SceneLights.startVolumes != null)
			return;
		SceneLights.startVolumes = start;
		SceneLights.isBaked = isBaked;
		SceneLights.readsBaked = () -> outside;
		ModelPass.placeInVolume = placePart;
		ModelPass.volumeProgram = pass -> program(pass, pass.hookKind);
		ModelPass.writeVolume = (pass, p) -> write(pass.renderer, p, pass.hookPart);
		EmitterDraws.noteLit = noteEmitter;
		EmitterDraws.inVolume = world -> find(world.m12, world.m13, world.m14) > 0;
		EmitterDraws.createVolumeLit = emitterShader;
		EmitterDraws.writeVolume = writeEmitter;
	}

	// A volume's bake started again.
	static function bake(volume:LightVolume3d, completed:Null<Void->Void>):Void {
		var node:Node3d = volume;
		while (node.parent != null)
			node = node.parent;
		var layer:Null<SceneLayer3d> = cast node.rootOf;
		var application = layer != null && layer.scene != null ? layer.scene.owner : null;
		if (application == null)
			throw 'light volume: bake requires the volume to be in a layer of a scene that is played';
		install();
		volume.baking = new LightBake(volume, layer, completed);
		if (!baking.contains(volume))
			baking.push(volume);
		if (!polled.contains(application)) {
			polled.push(application);
			application.polls.push(() -> poll(application));
			application.disposals.push(() -> polled.remove(application));
		}
	}

	// The bakes of an application's layers computed for a part of a frame, and those done lighting their boxes.
	static function poll(application:Application):Void {
		if (baking.length == 0)
			return;
		var until = haxe.Timer.stamp() + BUDGET;
		for (volume in baking.copy()) {
			var bake = volume.baking;
			if (bake == null || bake.application != application)
				continue;
			if (!bake.compute(until))
				continue;
			baking.remove(volume);
			volume.baking = null;
			finish(volume, bake);
			if (bake.completed != null)
				bake.completed();
		}
	}

	// A bake done: its lights are the volume's, and its cells are uploaded at the next draw.
	static function finish(volume:LightVolume3d, bake:LightBake):Void {
		forgetLights(volume);
		retire(volume);
		volume.done = bake;
		for (light in bake.lights) {
			if (light.volumes == null)
				light.volumes = [];
			light.volumes.push(volume);
		}
		if (!volumes.contains(volume))
			volumes.push(volume);
	}

	// A volume disposed, or its bake replaced.
	static function forget(volume:LightVolume3d):Void {
		volume.baking = null;
		baking.remove(volume);
		if (volume.done == null)
			return;
		forgetLights(volume);
		retire(volume);
		volume.done = null;
		volumes.remove(volume);
	}

	static function forgetLights(volume:LightVolume3d):Void
		if (volume.done != null)
			for (light in volume.done.lights)
				if (light.volumes != null)
					light.volumes.remove(volume);

	// A volume's texture disposed at the next frame's start, as this frame's draws may read it.
	static function retire(volume:LightVolume3d):Void {
		if (volume.texture != 0 && owner != null)
			owner.useModelPass().retiredTextures.push(volume.texture);
		volume.texture = 0;
	}

	// The volumes that light the layer walked now, found as its lights start.
	static function start():Void {
		found.resize(0);
		outside = false;
		var layer = SceneWalk.walked;
		for (volume in volumes)
			if (isIn(volume, layer)) {
				volume.walk = SceneLights.frame;
				found.push(volume);
			}
	}

	// Whether a volume is visible in a layer.
	static function isIn(volume:LightVolume3d, layer:SceneLayer3d):Bool {
		var node:Node3d = volume;
		while (node.visible) {
			if (node.parent == null)
				return node.rootOf == layer;
			node = node.parent;
		}
		return false;
	}

	// Whether a light is baked into a volume that lights the layer walked now.
	static function isBaked(light:helix.gyre.Light3d):Bool {
		if (light.volumes != null)
			for (volume in light.volumes)
				if (volume.walk == SceneLights.frame)
					return true;
		return false;
	}

	// The volume a place is in, by its number among those found from 1, or 0.
	static function find(x:Float, y:Float, z:Float):Int {
		for (i in 0...found.length) {
			var b = found[i].done;
			if (x >= b.lowX && x <= b.highX && y >= b.lowY && y <= b.highY && z >= b.lowZ && z <= b.highZ)
				return i + 1;
		}
		return 0;
	}

	// The volume of the lit part at the pass's hookPart.
	static function placePart(pass:ModelPass):Void {
		if (found.length == 0)
			return;
		var part = pass.hookPart, boxes = pass.partBoxes, at = part * 6;
		var x0 = boxes[at],
			y0 = boxes[at + 1],
			z0 = boxes[at + 2],
			x1 = boxes[at + 3],
			y1 = boxes[at + 4],
			z1 = boxes[at + 5];
		var number = find((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
		if (number == 0)
			for (i in 0...found.length) {
				var b = found[i].done;
				if (x1 >= b.lowX && x0 <= b.highX && y1 >= b.lowY && y0 <= b.highY && z1 >= b.lowZ && z0 <= b.highZ) {
					number = i + 1;
					break;
				}
			}
		var kind = pass.programKeys[part];
		pass.hookKind = kind;
		if (number > 0 && kind & ModelPass.SURFACE_SHADER != 0 && !ModelPass.readsVolume(pass, pass.materials[part]))
			number = 0;
		pass.partVolumes[part] = number;
		if (number == 0) {
			outside = true;
			return;
		}
		var b = found[number - 1].done;
		if (x0 < b.lowX || x1 > b.highX || y0 < b.lowY || y1 > b.highY || z0 < b.lowZ || z1 > b.highZ)
			outside = true;
	}

	// A lit emitter outside every volume.
	static function noteEmitter(world:Matrix4):Void
		if (found.length > 0 && find(world.m12, world.m13, world.m14) == 0)
			outside = true;

	static function writeEmitter(draws:EmitterDraws, p:Program):Void {
		var world = draws.drawn.drawnWorld;
		write(draws.renderer, p, find(world.m12, world.m13, world.m14));
	}

	// A volume, by its number, written into a program, and its cells bound.
	static function write(renderer:Renderer, p:Program, number:Int):Void {
		var volume = found[number - 1], b = volume.done;
		useRenderer(renderer);
		if (volume.texture == 0)
			volume.texture = renderer.graphics.createTexture(b.width, b.height, [b.texels], Rgba16f);
		p.textures[p.volumeSlot] = volume.texture;
		if (p.volumeTexture == volume.texture)
			return;
		p.volumeTexture = volume.texture;
		ModelPass.writeFour(p, "lightVolumeCorner", b.lowX, b.lowY, b.lowZ, 1 / volume.cellSize);
		ModelPass.writeFour(p, "lightVolumeCells", volume.across, volume.up, volume.deep, 0);
		ModelPass.writeFour(p, "lightVolumeTiles", b.tiles, 1 / b.tiles, 1 / b.width, 1 / b.height);
	}

	// The renderer that draws the volumes: another application's starts with programs and textures of its own.
	static function useRenderer(renderer:Renderer):Void {
		if (owner == renderer)
			return;
		owner = renderer;
		for (i in 0...programs.length)
			programs[i] = null;
		for (volume in volumes)
			volume.texture = 0;
		renderer.restores.push(() -> if (owner == renderer) for (volume in volumes)
			volume.texture = 0);
	}

	// The program of a part of one of Gyre's own materials, by its key, created at its first draw.
	static function program(pass:ModelPass, kind:Int):Program {
		useRenderer(pass.renderer);
		var skinned = kind & ModelPass.SKINNED != 0;
		var index = kind & ModelPass.DECALED != 0
			|| ModelPass.shadows == ModelPass.MANY_SHADOWS ? 4 : (kind & ModelPass.MAPPED != 0 ? 2 : 0) + (ModelPass.shadows == ModelPass.ONE_SHADOW ? 6 : 0);
		if (skinned)
			index++;
		var p = programs[index];
		if (p == null) {
			p = programs[index] = new Program(pass.graphics, shaderOf(index));
			p.findSlots();
		}
		return p;
	}

	static function shaderOf(index:Int):Shader
		return switch index {
			case 0: Shader.compile("shaders/lit.vert", "shaders/lit_shadowed.frag", {defines: ["GYRE_FEW_SHADOWS", "GYRE_LIGHT_VOLUME"]});
			case 1: Shader.compile("shaders/lit_skinned.vert", "shaders/lit_shadowed.frag", {defines: ["GYRE_FEW_SHADOWS", "GYRE_LIGHT_VOLUME"]});
			case 2: Shader.compile("shaders/lit.vert", "shaders/lit_mapped_shadowed.frag", {defines: ["GYRE_FEW_SHADOWS", "GYRE_LIGHT_VOLUME"]});
			case 3: Shader.compile("shaders/lit_skinned.vert", "shaders/lit_mapped_shadowed.frag", {defines: ["GYRE_FEW_SHADOWS", "GYRE_LIGHT_VOLUME"]});
			case 4: Shader.compile("shaders/lit.vert", "shaders/lit_decals.frag", {defines: ["GYRE_LIGHT_VOLUME"]});
			case 5: Shader.compile("shaders/lit_skinned.vert", "shaders/lit_decals.frag", {defines: ["GYRE_LIGHT_VOLUME"]});
			case 6: Shader.compile("shaders/lit.vert", "shaders/lit_shadowed.frag", {defines: ["GYRE_FEW_SHADOWS", "GYRE_ONE_SHADOW", "GYRE_LIGHT_VOLUME"]});
			case 7: Shader.compile("shaders/lit_skinned.vert", "shaders/lit_shadowed.frag",
					{defines: ["GYRE_FEW_SHADOWS", "GYRE_ONE_SHADOW", "GYRE_LIGHT_VOLUME"]});
			case 8: Shader.compile("shaders/lit.vert", "shaders/lit_mapped_shadowed.frag",
					{defines: ["GYRE_FEW_SHADOWS", "GYRE_ONE_SHADOW", "GYRE_LIGHT_VOLUME"]});
			default: Shader.compile("shaders/lit_skinned.vert", "shaders/lit_mapped_shadowed.frag",
					{defines: ["GYRE_FEW_SHADOWS", "GYRE_ONE_SHADOW", "GYRE_LIGHT_VOLUME"]});
		}

	static function emitterShader():Shader
		return Shader.compile("shaders/lit_particle.vert", "shaders/particle.frag", {defines: ["GYRE_LIGHT_VOLUME"]});
}
