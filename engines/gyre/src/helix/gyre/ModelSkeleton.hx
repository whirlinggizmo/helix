package helix.gyre;

import haxe.io.Bytes;
import helix.formats.gltf.GltfFile;
import helix.geometry.Animation3d;
import helix.geometry.AnimationTrack3d;
import helix.geometry.Skeleton3d;
import helix.math.Matrix4;
import helix.math.Quaternion;
import helix.math.Transform3d;
import helix.services.models.ModelData;

/** A model's skeleton as its layers pose it: the animations it may play (its data's, then those added), its layers, each bone's place in
	the model, the models bound to another's pose, the nodes that follow its bones, and the bone each of its file's meshes that isn't
	skinned is placed under.

	Created by the first call of a model's skeleton's members (`Model3d.animator`, `animations`, `skeleton`, `bindSkeleton`, ...),
	which installs the skinning: each frame, after the scene's update, every posed model in the current scene's layers is advanced by the
	game's seconds (the real seconds for a model whose mode is `Always`) and posed (`Application.advanceSkeletons`), and the renderer
	draws its skinned parts by its bones (`BonePalette`). A model whose skeleton is never read is drawn in its bind pose, without
	linking any of it.

	The parts only some applications use are installed by their own members, as hooks the skeleton calls: the nodes following bones by
	`createBoneNode`, the binding to another skeleton by `bindSkeleton`, the animations added by `addAnimations`, and the layers'
	masks by `createAnimationLayer` and `AnimationLayer3d.setBone`, and the bones' turns by `Animator3d.setBoneTurn`. An application playing a model's own animations doesn't link any of them. */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.gyre.Resources)
@:access(helix.gyre.Node)
@:access(helix.gyre.AnimationLayer3d)
class ModelSkeleton {
	// Every model's skeleton, in the order they were created, advanced each frame.
	static final posed:Array<ModelSkeleton> = [];
	// The poses a layer samples its animations into, shared: one model is posed at a time.
	static final layerPose:Array<Transform3d> = [];
	static final fromPose:Array<Transform3d> = [];
	// A blend space's animation sampled before it is blended with those before it (AnimationLayer3d.sampleOwn).
	static final mixPose:Array<Transform3d> = [];
	// A bone's place composed through, shared.
	static final scratch = new Matrix4();
	// The optional parts' hooks, each set by the member that first requires it. Without initial values, as the renderer's hooks:
	// the nodes following a skeleton's bones placed (createBoneNode); whether a bound skeleton still matches its owner, after either
	// changed (bind); and the animations added, by a step: ADDED_READ returns whether any was read again since, ADDED_LIST lists them,
	// ADDED_END ends their uses (addAnimations).
	static var placeNodes:Null<ModelSkeleton->Void>;
	static var keepsOwner:Null<ModelSkeleton->Bool>;
	static var addedStep:Null<(skeleton:ModelSkeleton, step:Int) -> Bool>;
	static inline final ADDED_READ = 0;
	static inline final ADDED_LIST = 1;
	static inline final ADDED_END = 2;

	// The bones' turns applied to a skeleton's pose (setBoneTurn). Without an initial value, as those above.
	static var turnBones:Null<ModelSkeleton->Void>;
	// A turned bone's parents' rotation in the model, and its inverse, shared.
	static final turnParent = new Quaternion();
	static final turnInverse = new Quaternion();

	// Installs the skinning: the advance of the posed models after each scene's update, and the renderer's bone palette.
	static function install():Void {
		if (Application.advanceSkeletons == null) {
			Application.advanceSkeletons = advanceAll;
			Model3d.posedBounds = addMeshBounds;
			helix.gyre.renderer.BonePalette.install();
		}
	}

	// A posed model's part's box in the world added to a box: a skinned part's from its bones' boxes in their pose, a part under a bone
	// at the bone's place. False for a part that isn't skinned or under a bone.
	static function addMeshBounds(model:Model3d, world:Matrix4, box:helix.geometry.Aabb3d):Bool {
		var index = Model3d.posedMesh;
		var skeleton:ModelSkeleton = cast model.posing;
		skeleton.refresh();
		if (skeleton.skeleton == null)
			return false;
		var part = model.meshes[index];
		var entry = ResourceTable.entryOf(part.meshHandle.toInt());
		var mesh:Null<helix.geometry.MeshData> = entry != null ? entry.resource : null;
		if (mesh == null)
			return false;
		var skin = skeleton.skinOf(index);
		if (skin >= 0 && mesh.jointIndices != null && mesh.weights != null) {
			if (entry.jointBoxesOf != mesh) {
				entry.jointBoxes = computeJointBoxes(mesh);
				entry.jointBoxesOf = mesh;
			}
			var local = localBounds.makeEmpty();
			if (!addSkinnedBox(entry.jointBoxes, skeleton.computeSkin(skin), local))
				return false;
			Model3d.addBox(local, world, box);
			return true;
		}
		var placed = skeleton.placePart(index, world);
		if (placed == null)
			return false;
		Model3d.addBox(Model3d.boundsOf(part.meshHandle), placed, box);
		return true;
	}

	// A posed part's box in the model's space, shared.
	static final localBounds = new helix.geometry.Aabb3d();

	// The posed models of the current scene's layers advanced, each by the frame's game seconds, or its real seconds for a model running
	// Always, then posed, then the nodes following their bones placed. A disposed model's skeleton is forgotten. The seconds are read
	// from the application, not passed, as a Float passed through a function value is boxed natively.
	static function advanceAll(scene:Scene):Void {
		var application = scene.owner;
		if (application == null)
			return;
		var delta = application.gameDelta,
			realDelta = application.frameTime.realDelta;
		var kept = 0;
		for (i in 0...posed.length) {
			var skeleton = posed[i];
			if (skeleton.model.disposed)
				skeleton.dispose();
			if (skeleton.disposed)
				continue;
			posed[kept++] = skeleton;
			if (skeleton.model.inScene(scene))
				skeleton.advance(skeleton.model.effectiveProcessMode() == Always ? realDelta : delta);
		}
		for (i in kept...posed.length)
			posed[i] = null;
		posed.resize(kept);
		if (placeNodes != null)
			for (i in 0...posed.length) {
				var skeleton = posed[i];
				if (!skeleton.disposed && skeleton.model.inScene(scene))
					placeNodes(skeleton);
			}
	}

	final model:Model3d;
	// The model's data and its skeleton, null until the data is ready or for data without a skeleton; version changes with them.
	var data:Null<ModelData> = null;
	var skeleton:Null<Skeleton3d> = null;
	var version = 0;
	// The animations the model may play and their names: the data's, then those added, an animation added replacing one of its name.
	final animations:Array<Animation3d> = [];
	final animationNames:Array<String> = [];
	// Each listed animation's sampler, beside it, null until its first sample; and the sampler of the last animation sampled that isn't
	// listed.
	final samplers:Array<Null<AnimationSampler3d>> = [];
	var unlistedSampler:Null<AnimationSampler3d> = null;
	// The animations added, and each one's resource as it was last read (null until it is ready).
	final added:Array<ResourceHandle<AnimationData>> = [];
	final addedRead:Array<Null<AnimationData>> = [];
	// The layers: the one posing every bone, created with the skeleton, and those created after.
	var baseLayer:Null<AnimationLayer3d> = null;
	final layers:Array<AnimationLayer3d> = [];
	// The pose (each bone relative to its parent), each bone's place in the model, and each bone's place at rest inverted. The places are
	// replaced by those drawn while a model posed in the fixed steps is drawn (PosedSteps).
	final pose:Array<Transform3d> = [];
	var worlds:Array<Matrix4> = [];
	final restInverses:Array<Matrix4> = [];
	// Whether the pose has been computed since the skeleton changed.
	var posedOnce = false;
	// The sampler whose pose the last pose was, alone (the fast path), so the places of the bones its animation doesn't move are its
	// own: null after the layers were blended, the rest pose or another skeleton's places.
	var placedBy:Null<AnimationSampler3d> = null;
	// Each bone's turn over the layers' pose, about the model's axes, by bone (null for a bone without one), and how many there are.
	final turns:Array<Null<Quaternion>> = [];
	var turnCount = 0;
	// The skeleton followed (bindSkeleton), its version when this model's bones were matched to it, and each of this model's bones'
	// bone there by name (-1 for one it doesn't have).
	var owner:Null<ModelSkeleton> = null;
	var ownerVersion = -1;
	final ownerBones:Array<Int> = [];
	// The nodes following bones, and each one's bone.
	final boneNodes:Array<Node3d> = [];
	final boneNodeBones:Array<Int> = [];
	// The bone each of the data's meshes is placed under in its file, by the mesh's index (-1 for one that isn't under a bone, or is skinned), null
	// while the file is read again for them, and the read's abort.
	var meshBones:Null<Array<Int>> = null;
	var readingBones:Null<Void->Void> = null;
	// Each skin's matrices, computed once a frame as the renderer draws the model (computeSkin), and the place in the world of each
	// part under a bone and each rigid part.
	final skinnings:Array<Array<Matrix4>> = [];
	final meshWorlds:Array<Matrix4> = [];
	// The renderer's frame each skin's matrices were last written to the bone palette in, and their first bone there, by skin.
	final paletteFrames:Array<Int> = [];
	final paletteOffsets:Array<Int> = [];
	// The renderer's frame the skins' matrices were last computed in (poseSkins), and the data's version then.
	var skinFrame = -1;
	var skinVersion = -1;
	// What the renderer fitted the model's posed parts to (BonePalette.fitParts), by part: each one's mesh and its joint (a rigid part's
	// joint, or BonePalette's BLENDED, UNCOVERED or UNSKINNED). The box around the covered parts' joints, 8 numbers a joint: its skin,
	// its index in the skin and its box's least x, y and z and most, in the meshes' space. Each skin's least and most joint the blended
	// parts are moved by, written to the palette (-1 for a skin without one).
	final fittedMeshes:Array<Null<helix.geometry.MeshData>> = [];
	final fittedJoints:Array<Int> = [];
	final coarseBoxes:Array<Float> = [];
	final paletteLeast:Array<Int> = [];
	final paletteMost:Array<Int> = [];
	// The covered parts' box in the model's space, and the renderer's frame it was computed in (-1 after the parts were fitted again).
	final coarseLocal = new helix.geometry.Aabb3d();
	var coarseFrame = -1;
	var disposed = false;

	function new(model:Model3d) {
		this.model = model;
		posed.push(this);
		refresh();
	}

	// The model's data read again: data of another skeleton discards the layers, the animations added and the binding; data of the
	// same skeleton (its bones' names) retains them. An added animation that became ready or was replaced is added again.
	function refresh():Void {
		var handle = model.modelHandle;
		var next:Null<ModelData> = handle == ResourceHandle.none || !handle.ready ? null : handle.resource;
		var changed = false;
		if (next != data) {
			var same = next != null && data != null && sameBones(next.skeleton, skeleton);
			if (readingBones != null) {
				readingBones();
				readingBones = null;
			}
			data = next;
			skeleton = next != null ? next.skeleton : null;
			version++;
			posedOnce = false;
			meshBones = null;
			if (!same) {
				baseLayer = null;
				layers.resize(0);
				turns.resize(0);
				turnCount = 0;
				if (addedStep != null)
					addedStep(this, ADDED_END);
				owner = null;
			}
			fitSkeleton();
			changed = true;
		}
		if (addedStep != null && addedStep(this, ADDED_READ))
			changed = true;
		if (changed)
			collectAnimations();
		if (owner != null && !keepsOwner(this))
			owner = null;
	}

	// Whether two skeletons have the same bones, by name in order.
	static function sameBones(a:Null<Skeleton3d>, b:Null<Skeleton3d>):Bool {
		if (a == null || b == null || a.bones.length != b.bones.length)
			return false;
		for (i in 0...a.bones.length)
			if (a.bones[i].name != b.bones[i].name)
				return false;
		return true;
	}

	// The pose, the places and the rest places fitted to the skeleton, the layers' masks fitted, and the meshes' bones read when the
	// data has meshes that aren't skinned under its skeleton.
	function fitSkeleton():Void {
		if (skeleton == null)
			return;
		var count = skeleton.bones.length;
		fit(pose, count);
		for (scratch in [layerPose, fromPose, mixPose])
			if (scratch.length < count)
				fit(scratch, count);
		while (worlds.length < count)
			worlds.push(new Matrix4());
		worlds.resize(count);
		restPose(pose);
		placeBones(pose, worlds);
		placedBy = null;
		while (restInverses.length < worlds.length)
			restInverses.push(new Matrix4());
		restInverses.resize(worlds.length);
		for (i in 0...worlds.length)
			if (worlds[i].invert(restInverses[i]) == null)
				restInverses[i].makeIdentity();
		if (baseLayer != null && baseLayer.mask != null)
			AnimationLayer3d.fitMask(baseLayer);
		for (layer in layers)
			if (layer.mask != null)
				AnimationLayer3d.fitMask(layer);
		var rigid = false;
		for (skin in data.meshSkinIndices)
			if (skin < 0)
				rigid = true;
		if (rigid)
			readMeshBones();
		else
			meshBones = [for (_ in data.meshes) -1];
	}

	// The animations listed again: the data's, then each one added once ready, matched to this skeleton's bones by name. A layer
	// playing one continues with the animation of its name, or stops when there isn't one any more.
	function collectAnimations():Void {
		animations.resize(0);
		animationNames.resize(0);
		samplers.resize(0);
		unlistedSampler = null;
		if (skeleton == null)
			return;
		for (animation in data.animations)
			list(animation);
		if (addedStep != null)
			addedStep(this, ADDED_LIST);
		if (baseLayer != null)
			baseLayer.relist();
		for (layer in layers)
			layer.relist();
	}

	// An animation listed, replacing one of its name.
	function list(animation:Animation3d):Void {
		var at = animationNames.indexOf(animation.name);
		if (at >= 0) {
			animations[at] = animation;
			samplers[at] = null;
		} else {
			animations.push(animation);
			animationNames.push(animation.name);
			samplers.push(null);
		}
	}

	// The animations added, by a step (addedStep, set by the first addAnimations): ADDED_READ reads each again and returns whether
	// any changed, ADDED_LIST lists those ready, retargeted to this skeleton's bones, and ADDED_END ends their uses.
	static function stepAdded(skeleton:ModelSkeleton, step:Int):Bool {
		var added = skeleton.added, addedRead = skeleton.addedRead;
		var changed = false;
		switch step {
			case ADDED_READ:
				for (i in 0...added.length) {
					var handle = added[i];
					var read:Null<AnimationData> = handle.ready ? handle.resource : null;
					if (read != addedRead[i]) {
						addedRead[i] = read;
						changed = true;
					}
				}
			case ADDED_LIST:
				for (read in addedRead)
					if (read != null)
						for (animation in read.animations)
							skeleton.list(skeleton.retarget(animation, read.boneNames));
			default:
				for (handle in added)
					Resources.endObjectUse(handle);
				added.resize(0);
				addedRead.resize(0);
		}
		return changed;
	}

	// An animation of another skeleton's bones moving this skeleton's bones of the same names; the tracks of a bone this skeleton
	// doesn't have are left out. It shares the other's events.
	function retarget(animation:Animation3d, names:Array<String>):Animation3d {
		var tracks = [];
		for (track in animation.tracks) {
			var bone = track.boneIndex >= 0 && track.boneIndex < names.length ? skeleton.findBone(names[track.boneIndex]) : -1;
			if (bone >= 0)
				tracks.push(bone == track.boneIndex ? track : new AnimationTrack3d(bone, track.property, track.interpolation, track.times, track.values));
		}
		return new Animation3d(animation.name, tracks, animation.events);
	}

	// The model's animation of a name, located as `AnimationData.findAnimation` locates one (`locate`).
	function findAnimation(name:String):Null<Animation3d>
		return locate(animations, name);

	// The animation of a name among animations. When the animations don't contain that name, the one whose name ends in "|" and that name (Blender's
	// "CharacterArmature|Run" located as "Run"), as long as only one name ends that way. Null when the animations don't contain one.
	static function locate(animations:Array<Animation3d>, name:String):Null<Animation3d> {
		if (name == null || name.length == 0)
			return null;
		for (animation in animations)
			if (animation.name == name)
				return animation;
		var found:Null<Animation3d> = null;
		for (animation in animations) {
			var full = animation.name, bar = full.lastIndexOf("|");
			if (bar >= 0 && full.length - bar - 1 == name.length && full.indexOf(name, bar + 1) == bar + 1) {
				if (found != null)
					return null;
				found = animation;
			}
		}
		return found;
	}

	// The index of a bone of a name, or -1.
	function findBone(name:String):Int
		return skeleton != null && name != null ? skeleton.findBone(name) : -1;

	// The count of bones.
	function boneCount():Int
		return skeleton != null ? skeleton.bones.length : 0;

	// Whether a bone is another (top) or under it.
	function isUnder(bone:Int, top:Int):Bool {
		var bones = skeleton.bones;
		while (bone >= 0) {
			if (bone == top)
				return true;
			bone = bones[bone].parentIndex;
		}
		return false;
	}

	// A pose's array fitted to a count of bones, its transforms retained.
	static function fit(pose:Array<Transform3d>, count:Int):Void {
		while (pose.length < count)
			pose.push(new Transform3d());
	}

	// The rest pose written into a pose: each bone's rest. Gyre's own, as helix-geometry's Skeleton3d.computeRestPose allocates
	// natively at each call (its generic fit wraps the array and creates a function).
	function restPose(out:Array<Transform3d>):Void {
		var bones = skeleton.bones;
		for (i in 0...bones.length)
			out[i].copyFrom(bones[i].rest);
	}

	// Each bone's place in the model for a pose, its transform after its parents', as Skeleton3d.computeWorld computes it, without
	// allocating.
	function placeBones(pose:Array<Transform3d>, out:Array<Matrix4>):Void
		for (i in 0...skeleton.bones.length)
			placeBone(i, pose, out);

	// A bone's place in the model for a pose: its transform after its parent's place.
	inline function placeBone(bone:Int, pose:Array<Transform3d>, out:Array<Matrix4>):Void {
		pose[bone].toMatrix(out[bone]);
		var parent = skeleton.bones[bone].parentIndex;
		if (parent >= 0)
			Matrix4.compose(out[bone], out[parent], out[bone]);
	}

	// An animation's pose at a time sampled into out, without allocating: the rest pose, with each track's part of its bone's transform
	// at that time, as helix-geometry's Animation3d.computePose samples it, but for the still tracks, retained at their first key
	// (AnimationSampler3d). The animation is prepared for this skeleton at its first sample, and again after the animations are listed
	// again.
	function sample(animation:Animation3d, time:Float, out:Array<Transform3d>):Array<Transform3d>
		return samplerOf(animation).sample(time, out);

	// An animation's sampler for this skeleton, prepared at its first sample: a listed animation's retained beside it, another's alone.
	function samplerOf(animation:Animation3d):AnimationSampler3d {
		for (i in 0...animations.length)
			if (animations[i] == animation) {
				var sampler = samplers[i];
				if (sampler == null)
					sampler = samplers[i] = prepare(animation);
				return sampler;
			}
		if (unlistedSampler == null || unlistedSampler.animation != animation || unlistedSampler.skeleton != skeleton)
			unlistedSampler = new AnimationSampler3d(skeleton, animation);
		return unlistedSampler;
	}

	// A listed animation's sampler: one of the data's own animations shares the sampler its data's resource retains, so the models
	// of one data share one, prepared once; an animation added (retargeted to this skeleton) has its own.
	function prepare(animation:Animation3d):AnimationSampler3d {
		var at = data != null && data.skeleton == skeleton ? data.animations.indexOf(animation) : -1;
		var entry = at >= 0 ? ResourceTable.entryOf(model.modelHandle.toInt()) : null;
		var held:Null<ModelData> = entry != null ? entry.resource : null;
		if (held == null || held != data)
			return new AnimationSampler3d(skeleton, animation);
		if (entry.samplersOf != data) {
			entry.samplers = [for (_ in data.animations) null];
			entry.samplersOf = data;
		}
		var shared:Null<AnimationSampler3d> = entry.samplers[at];
		if (shared == null)
			entry.samplers[at] = shared = new AnimationSampler3d(skeleton, animation);
		return shared;
	}

	// The layer posing every bone, created with the skeleton; null without one.
	function base():Null<AnimationLayer3d> {
		refresh();
		if (skeleton == null)
			return null;
		if (baseLayer == null)
			baseLayer = new AnimationLayer3d(this, null);
		return baseLayer;
	}

	// A layer posing a bone and those under it, after the others; null without a skeleton or the bone.
	function createAnimationLayer(bone:Null<String>):Null<AnimationLayer3d> {
		refresh();
		if (skeleton == null || bone != null && findBone(bone) < 0)
			return null;
		AnimationLayer3d.installMasks();
		var layer = new AnimationLayer3d(this, bone);
		AnimationLayer3d.fitMask(layer);
		layer.settleMask();
		layers.push(layer);
		return layer;
	}

	// An asset's animations added, retaining it, listed once it is ready.
	function addAnimations(handle:ResourceHandle<AnimationData>):Void {
		if (handle == ResourceHandle.none)
			return;
		addedStep = stepAdded;
		Resources.beginObjectUse(handle);
		added.push(handle);
		addedRead.push(null);
		refresh();
	}

	// The layers advanced by seconds, then the pose computed. A model bound to another isn't advanced: it follows the other's pose.
	function advance(seconds:Float):Void {
		refresh();
		if (skeleton == null)
			return;
		if (owner == null) {
			if (baseLayer != null)
				baseLayer.advance(seconds);
			var i = 0;
			while (i < layers.length)
				layers[i++].advance(seconds);
		}
		computePose();
	}

	// The pose computed and each bone's place in the model. When one layer replaces the whole pose (AnimationLayer3d.replacesPose) and
	// it is the only layer applied, without a bone's turn, its animation is sampled into the pose, and only the bones its animation moves are placed again
	// after a pose by the same sampler: the pose and the places the layers would compute, to the bit. Otherwise the layers are applied
	// over the rest pose and every bone is placed.
	function computePose():Void {
		if (skeleton == null)
			return;
		var sole = owner == null && turnCount == 0 ? soleLayer() : null;
		if (sole != null && sole.replacesPose()) {
			var sampler = samplerOf(sole.current);
			sampler.sample(sole.time, pose);
			if (placedBy == sampler) {
				var moved = sampler.movedBones;
				for (i in 0...moved.length)
					placeBone(moved[i], pose, worlds);
			} else {
				placeBones(pose, worlds);
				placedBy = sampler;
			}
		} else {
			poseLayers(pose);
			if (turnCount > 0 && owner == null)
				turnBones(this);
			placeBones(pose, worlds);
			placedBy = null;
		}
		posedOnce = true;
	}

	// The pose from the rest pose and the layers, in their order, written into out. A model bound to another is at rest.
	function poseLayers(out:Array<Transform3d>):Void {
		restPose(out);
		if (owner == null) {
			if (baseLayer != null)
				baseLayer.apply(out);
			for (layer in layers)
				layer.apply(out);
		}
	}

	// A bone's turn set, copied, or removed with null; false without a skeleton or the bone.
	function setBoneTurn(name:String, rotation:Null<Quaternion>):Bool {
		refresh();
		var bone = findBone(name);
		if (bone < 0)
			return false;
		while (turns.length <= bone)
			turns.push(null);
		var turn = turns[bone];
		if (rotation == null) {
			if (turn != null)
				turnCount--;
			turns[bone] = null;
			return true;
		}
		if (turn == null) {
			turnBones = applyTurns;
			turn = turns[bone] = new Quaternion();
			turnCount++;
		}
		rotation.normalize(turn);
		return true;
	}

	// The turns applied to a skeleton's pose, a parent's before those under it: each bone's rotation in the model turned about the
	// model's axes, then written relative to its parent, whose rotation is its own and its parents' composed.
	static function applyTurns(skeleton:ModelSkeleton):Void {
		var turns = skeleton.turns,
			pose = skeleton.pose,
			bones = skeleton.skeleton.bones;
		for (i in 0...turns.length) {
			var turn = turns[i];
			if (turn == null)
				continue;
			var parent = turnParent.makeIdentity(),
				above = bones[i].parentIndex;
			while (above >= 0) {
				Quaternion.compose(parent, pose[above].rotation, parent);
				above = bones[above].parentIndex;
			}
			var rotation = pose[i].rotation;
			Quaternion.compose(rotation, parent, rotation);
			Quaternion.compose(rotation, turn, rotation);
			Quaternion.compose(rotation, parent.invert(turnInverse), rotation);
		}
	}

	// The only layer that applies anything to the pose, or null unless exactly one layer does.
	function soleLayer():Null<AnimationLayer3d> {
		var sole = baseLayer != null && baseLayer.applies() ? baseLayer : null;
		for (layer in layers)
			if (layer.applies()) {
				if (sole != null)
					return null;
				sole = layer;
			}
		return sole;
	}

	// The pose computed once, for a model read before its first frame was drawn.
	function posedNow():Void
		if (!posedOnce)
			computePose();

	// A bone's place in the model, posed: its own pose's, or its bone's in the skeleton followed.
	function boneWorld(bone:Int):Matrix4 {
		if (owner != null) {
			var followed = ownerBones[bone];
			if (followed >= 0) {
				owner.posedNow();
				return owner.boneWorld(followed);
			}
		}
		posedNow();
		return worlds[bone];
	}

	// The nodes following a skeleton's bones placed at their bones, relative to the model (placeNodes, set by the first
	// createBoneNode). A disposed one is forgotten.
	static function placeBoneNodes(skeleton:ModelSkeleton):Void {
		var nodes = skeleton.boneNodes, bones = skeleton.boneNodeBones;
		var kept = 0;
		for (i in 0...nodes.length) {
			var node = nodes[i];
			if (node.disposed)
				continue;
			nodes[kept] = node;
			bones[kept++] = bones[i];
			if (skeleton.skeleton != null && bones[i] < skeleton.worlds.length)
				Transform3d.fromMatrix(skeleton.boneWorld(bones[i]), node.transform);
		}
		nodes.resize(kept);
		bones.resize(kept);
	}

	// A node following a bone, added under the model; null without a skeleton or the bone.
	function createBoneNode(bone:String):Null<Node3d> {
		refresh();
		var index = findBone(bone);
		if (index < 0)
			return null;
		placeNodes = placeBoneNodes;
		var node = model.add(new Node3d());
		node.name = bone;
		boneNodes.push(node);
		boneNodeBones.push(index);
		Transform3d.fromMatrix(boneWorld(index), node.transform);
		return node;
	}

	// This model bound to another's skeleton (null or itself unbinds it). False, the binding unchanged, when this model doesn't have
	// a skin or a mesh that isn't skinned under its skeleton, or the other's skeleton doesn't have a bone this model's skins name.
	function bind(other:Null<ModelSkeleton>):Bool {
		refresh();
		if (other == null || other == this) {
			owner = null;
			return true;
		}
		other.refresh();
		if (skeleton == null || other.skeleton == null)
			return false;
		var rigid = false;
		for (skin in data.meshSkinIndices)
			if (skin < 0)
				rigid = true;
		if (data.skins.length == 0 && !rigid)
			return false;
		keepsOwner = matchesOwner;
		if (!match(other))
			return false;
		owner = other;
		return true;
	}

	// Whether a bound skeleton still matches its owner (keepsOwner, set by the first bind): false once the owner's model is disposed,
	// and matched again by name after either's data changed.
	static function matchesOwner(skeleton:ModelSkeleton):Bool {
		var owner = skeleton.owner;
		if (owner.disposed || owner.model.disposed)
			return false;
		return owner.version == skeleton.ownerVersion || skeleton.match(owner);
	}

	// Each bone's match in another skeleton, reused by match.
	static final found:Array<Int> = [];

	// This model's bones matched to another's by name, its skins' bones required. False when the other doesn't have one of them, the
	// match unchanged.
	function match(other:ModelSkeleton):Bool {
		if (other.skeleton == null || skeleton == null)
			return false;
		var bones = skeleton.bones;
		found.resize(0);
		for (bone in bones)
			found.push(other.findBone(bone.name));
		for (skin in data.skins)
			for (bone in skin.boneIndices)
				if (found[bone] < 0)
					return false;
		ownerBones.resize(0);
		for (index in found)
			ownerBones.push(index);
		ownerVersion = other.version;
		return true;
	}

	// A skin's matrices from the bones' places: each bone's inverse bind, then its place, into the model's space, by an affine compose.
	function computeSkin(skinIndex:Int):Array<Matrix4> {
		var skin = data.skins[skinIndex];
		while (skinnings.length <= skinIndex)
			skinnings.push([]);
		var out = skinnings[skinIndex];
		var count = skin.boneIndices.length;
		while (out.length < count)
			out.push(new Matrix4());
		for (j in 0...count)
			composeAffine(skin.inverseBinds[j], boneWorld(skin.boneIndices[j]), out[j]);
		return out;
	}

	// One affine matrix followed by another, as Matrix4.compose computes it, the first's and the second's last rows read as 0, 0, 0, 1:
	// 36 products in place of 64. A glTF file's inverse binds have that last row, and a bone's place is a translation, a rotation and
	// a scale. The product's numbers are compose's, in the same order, for matrices with that last row. The out is a third matrix.
	static inline function composeAffine(a:Matrix4, b:Matrix4, out:Matrix4):Void {
		var a0 = a.m0, a1 = a.m1, a2 = a.m2, a4 = a.m4, a5 = a.m5, a6 = a.m6, a8 = a.m8, a9 = a.m9, a10 = a.m10, a12 = a.m12, a13 = a.m13, a14 = a.m14;
		var b0 = b.m0, b1 = b.m1, b2 = b.m2, b4 = b.m4, b5 = b.m5, b6 = b.m6, b8 = b.m8, b9 = b.m9, b10 = b.m10, b12 = b.m12, b13 = b.m13, b14 = b.m14;
		out.m0 = a0 * b0 + a1 * b4 + a2 * b8;
		out.m1 = a0 * b1 + a1 * b5 + a2 * b9;
		out.m2 = a0 * b2 + a1 * b6 + a2 * b10;
		out.m3 = 0;
		out.m4 = a4 * b0 + a5 * b4 + a6 * b8;
		out.m5 = a4 * b1 + a5 * b5 + a6 * b9;
		out.m6 = a4 * b2 + a5 * b6 + a6 * b10;
		out.m7 = 0;
		out.m8 = a8 * b0 + a9 * b4 + a10 * b8;
		out.m9 = a8 * b1 + a9 * b5 + a10 * b9;
		out.m10 = a8 * b2 + a9 * b6 + a10 * b10;
		out.m11 = 0;
		out.m12 = a12 * b0 + a13 * b4 + a14 * b8 + b12;
		out.m13 = a12 * b1 + a13 * b5 + a14 * b9 + b13;
		out.m14 = a12 * b2 + a13 * b6 + a14 * b10 + b14;
		out.m15 = 1;
	}

	// Each skin's matrices computed once in a renderer's frame (BonePalette.poseModel), and again when the data changed since; the
	// covered parts' box is computed again after them.
	function poseSkins(frame:Int):Void {
		if (skinFrame == frame && skinVersion == version)
			return;
		skinFrame = frame;
		skinVersion = version;
		coarseFrame = -1;
		var start = Performance.now();
		var counting = Performance.counting;
		for (skin in 0...data.skins.length) {
			computeSkin(skin);
			counting.boneCount += data.skins[skin].boneIndices.length;
		}
		counting.skinnedModelCount++;
		counting.skinningTime += Performance.now() - start;
	}

	// The matrix a part's place is written into, by its index among the model's parts: a part under a bone's, or a rigid part's.
	function partWorld(part:Int):Matrix4 {
		while (meshWorlds.length <= part)
			meshWorlds.push(new Matrix4());
		return meshWorlds[part];
	}

	// The skin of a part by its index among the model's parts, the data's mesh of that index; -1 for one that isn't skinned.
	function skinOf(part:Int):Int
		return data != null && part < data.meshSkinIndices.length ? data.meshSkinIndices[part] : -1;

	// Where a part placed under a bone is drawn: its file's place undone at the bone's rest, then the bone's posed place, then the
	// model's world. Null for a part that isn't under a bone; the world itself while the file is read again (meshBones null).
	function placePart(part:Int, world:Matrix4):Null<Matrix4> {
		if (meshBones == null || part >= meshBones.length || meshBones[part] < 0)
			return null;
		var bone = meshBones[part];
		var out = Matrix4.compose(restInverses[bone], boneWorld(bone), partWorld(part));
		return Matrix4.compose(out, world, out);
	}

	// Whether the meshes' bones are known: false while the file is read again for them.
	function bonesKnown():Bool
		return meshBones != null;

	// The file read again for the bone each of its meshes that isn't skinned is placed under, which the data doesn't retain. Until it
	// is read, those parts aren't drawn; when it can't be read, they are drawn at rest.
	function readMeshBones():Void {
		var reading = data;
		var entry = ResourceTable.entryOf(model.modelHandle.toInt());
		var assets = entry.registry.owner.useAssets();
		readingBones = assets.read(reading.path, bytes -> {
			readingBones = null;
			if (reading == data)
				meshBones = try boneOfMeshes(GltfFile.read(bytes, reading.path), reading) catch (e:Dynamic) [for (_ in reading.meshes) -1];
		}, null, why -> {
			readingBones = null;
			if (reading == data)
				meshBones = [for (_ in reading.meshes) -1];
		});
	}

	// The bone each of the data's meshes is placed under: the nearest node above its node in the file that is one of the skeleton's
	// bones, the meshes matched to their nodes in the scene's order by their transforms. -1 for a skinned mesh.
	static function boneOfMeshes(file:GltfFile, data:ModelData):Array<Int> {
		var nodes = file.nodes, skeleton = data.skeleton;
		var parents = new Map<Int, Int>();
		for (i in 0...nodes.length)
			for (child in nodes[i].childIndices)
				parents.set(child, i);
		// The skeleton's bones: every joint and the nodes above it, in the scene's order, as the models service reads them.
		var wanted = new Map<Int, Bool>();
		for (skin in file.skins)
			for (joint in skin.jointIndices) {
				var n:Null<Int> = joint;
				while (n != null && !wanted.exists(n)) {
					wanted.set(n, true);
					n = parents.get(n);
				}
			}
		var meshNodes:Array<Int> = [],
			meshWorlds:Array<Matrix4> = [],
			meshNodeBones:Array<Int> = [];
		var boneCount = 0;
		function visit(index:Int, parent:Matrix4, bone:Int):Void {
			var node = nodes[index];
			var world = Matrix4.compose(node.transform, parent);
			if (wanted.exists(index)) {
				var name = boneCount < skeleton.bones.length ? skeleton.bones[boneCount].name : null;
				bone = name == node.name ? boneCount : -1;
				boneCount++;
			}
			if (node.meshIndex >= 0) {
				meshNodes.push(index);
				meshWorlds.push(world);
				meshNodeBones.push(bone);
			}
			for (child in node.childIndices)
				visit(child, world, bone);
		}
		for (root in file.sceneNodeIndices)
			visit(root, new Matrix4(), -1);
		var bones = [];
		var at = 0;
		for (i in 0...data.meshes.length) {
			var transform = data.meshTransforms[i];
			var k = at;
			while (k < meshWorlds.length && !sameMatrix(meshWorlds[k], transform))
				k++;
			if (k < meshWorlds.length)
				at = k;
			bones.push(data.meshSkinIndices[i] >= 0 || k >= meshWorlds.length ? -1 : meshNodeBones[k]);
		}
		return bones;
	}

	// Whether two matrices are the same, within a float's rounding.
	static function sameMatrix(a:Matrix4, b:Matrix4):Bool {
		var x = a.toArray(), y = b.toArray();
		for (i in 0...16)
			if (Math.abs(x[i] - y[i]) > 1e-5)
				return false;
		return true;
	}

	// Each bone's box around the vertices of a skinned mesh it moves (a weight above 0), in the mesh's space: seven numbers a bone that
	// moves any, its index and its box's least x, y and z and most.
	static function computeJointBoxes(mesh:helix.geometry.MeshData):Array<Float> {
		var joints = mesh.jointIndices,
			weights = mesh.weights,
			positions = mesh.positions;
		var at = new Map<Int, Int>();
		var boxes:Array<Float> = [];
		for (v in 0...mesh.vertexCount) {
			var x = positions[v * 3],
				y = positions[v * 3 + 1],
				z = positions[v * 3 + 2];
			for (k in 0...4) {
				if (weights[v * 4 + k] <= 0)
					continue;
				var joint = joints[v * 4 + k];
				var b:Null<Int> = at.get(joint);
				if (b == null) {
					b = boxes.length;
					at.set(joint, b);
					boxes.push(joint);
					boxes.push(x);
					boxes.push(y);
					boxes.push(z);
					boxes.push(x);
					boxes.push(y);
					boxes.push(z);
					continue;
				}
				var o:Int = b;
				if (x < boxes[o + 1])
					boxes[o + 1] = x;
				if (y < boxes[o + 2])
					boxes[o + 2] = y;
				if (z < boxes[o + 3])
					boxes[o + 3] = z;
				if (x > boxes[o + 4])
					boxes[o + 4] = x;
				if (y > boxes[o + 5])
					boxes[o + 5] = y;
				if (z > boxes[o + 6])
					boxes[o + 6] = z;
			}
		}
		return boxes;
	}

	// The bones' boxes (computeJointBoxes) each moved by its skin matrix, added to a box in the model's space. Returns whether any was.
	static function addSkinnedBox(boxes:Array<Float>, matrices:Array<Matrix4>, out:helix.geometry.Aabb3d):Bool {
		var added = false;
		var b = 0;
		while (b < boxes.length) {
			var joint = Std.int(boxes[b]);
			if (joint < matrices.length) {
				var m = matrices[joint];
				for (corner in 0...8) {
					var x = boxes[b + (corner & 1 == 0 ? 1 : 4)],
						y = boxes[b + (corner & 2 == 0 ? 2 : 5)],
						z = boxes[b + (corner & 4 == 0 ? 3 : 6)];
					out.expand(m.m0 * x + m.m4 * y + m.m8 * z + m.m12, m.m1 * x + m.m5 * y + m.m9 * z + m.m13, m.m2 * x + m.m6 * y + m.m10 * z + m.m14);
				}
				added = true;
			}
			b += 7;
		}
		return added;
	}

	// The skeleton's uses ended, as its model is disposed: the animations added, the file's read stopped.
	function dispose():Void {
		if (disposed)
			return;
		disposed = true;
		if (addedStep != null)
			addedStep(this, ADDED_END);
		if (readingBones != null) {
			readingBones();
			readingBones = null;
		}
	}
}
