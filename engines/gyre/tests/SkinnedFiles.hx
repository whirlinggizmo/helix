import haxe.io.BytesOutput;

/** glTF files of a small skinned model for Gyre's skinning tests, written as JSON with an embedded buffer.

	The model's armature has a root bone, Root, at the origin, and Arm above it at (0, 1, 0). Its skinned mesh, Body, is a quad two
	units high, its lower vertices on Root and its upper ones on Arm. A rigid mesh, Sword, is placed under Arm half a unit along x. Its
	animations: Wave turns Arm a quarter turn about z over a second, and Lift moves Root up 2 units over a second. */
class SkinnedFiles {
	/** Returns the model: its armature, Body, and with sword Sword under Arm, and the animations Wave and Lift.

		@param sword  Whether Sword is placed under Arm.
		@param extraBone  Whether a bone named Extra precedes Root, so the bones' indices differ from the model's.
		@param animated  Whether the file has the animations.
		@param meshes  Whether the file has the meshes: an animations-only file doesn't.
		@param waveName  The name of the animation turning Arm. "Wave" by default.
		@param liftName  The name of the animation lifting Root. "Lift" by default.
		@return  The glTF's JSON. */
	public static function model(sword = true, extraBone = false, animated = true, meshes = true, waveName = "Wave", liftName = "Lift"):String {
		var b = new BytesOutput();
		var views:Array<Dynamic> = [], accessors:Array<Dynamic> = [];
		// Adds floats as a view and an accessor; returns the accessor's index.
		function floats(values:Array<Float>, type:String, ?min:Array<Float>, ?max:Array<Float>):Int {
			var start = b.length;
			for (v in values)
				b.writeFloat(v);
			views.push({buffer: 0, byteOffset: start, byteLength: values.length * 4});
			var size = switch type {
				case "SCALAR": 1;
				case "VEC2": 2;
				case "VEC3": 3;
				case "VEC4": 4;
				case _: 16;
			};
			var accessor:Dynamic = {
				bufferView: views.length - 1,
				componentType: 5126,
				count: Std.int(values.length / size),
				type: type
			};
			if (min != null) {
				accessor.min = min;
				accessor.max = max;
			}
			accessors.push(accessor);
			return accessors.length - 1;
		}
		function bytes(values:Array<Int>):Int {
			var start = b.length;
			for (v in values)
				b.writeByte(v);
			while (b.length % 4 != 0)
				b.writeByte(0);
			views.push({buffer: 0, byteOffset: start, byteLength: values.length});
			accessors.push({
				bufferView: views.length - 1,
				componentType: 5121,
				count: Std.int(values.length / 4),
				type: "VEC4"
			});
			return accessors.length - 1;
		}
		function shorts(values:Array<Int>):Int {
			var start = b.length;
			for (v in values)
				b.writeUInt16(v);
			while (b.length % 4 != 0)
				b.writeByte(0);
			views.push({buffer: 0, byteOffset: start, byteLength: values.length * 2});
			accessors.push({
				bufferView: views.length - 1,
				componentType: 5123,
				count: values.length,
				type: "SCALAR"
			});
			return accessors.length - 1;
		}
		// The nodes: 0 the armature, then the bones, then the meshes.
		var nodes:Array<Dynamic> = [{name: "Armature", children: []}];
		var extra = -1;
		if (extraBone) {
			extra = nodes.length;
			nodes.push({name: "Extra"});
			nodes[0].children.push(extra);
		}
		var root = nodes.length;
		nodes.push({name: "Root", children: []});
		nodes[0].children.push(root);
		var arm = nodes.length;
		nodes.push({name: "Arm", translation: [0, 1, 0], children: []});
		nodes[root].children.push(arm);
		var meshList:Array<Dynamic> = [];
		var joints = extraBone ? [extra, root, arm] : [root, arm];
		var offset = extraBone ? 1 : 0;
		if (meshes) {
			var body = nodes.length;
			nodes.push({name: "Body", mesh: meshList.length, skin: 0});
			nodes[0].children.push(body);
			var positions = floats([0., 0, 0, 1, 0, 0, 0, 2, 0, 1, 2, 0], "VEC3", [0, 0, 0], [1, 2, 0]);
			var normals = floats([0., 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1], "VEC3");
			var jointIndices = bytes([offset, 0, 0, 0, offset, 0, 0, 0, offset + 1, 0, 0, 0, offset + 1, 0, 0, 0]);
			var weights = floats([1., 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0], "VEC4");
			var indices = shorts([0, 1, 2, 1, 3, 2]);
			meshList.push({
				primitives: [
					{
						attributes: {
							POSITION: positions,
							NORMAL: normals,
							JOINTS_0: jointIndices,
							WEIGHTS_0: weights
						},
						indices: indices
					}
				]
			});
			if (sword) {
				var blade = nodes.length;
				nodes.push({name: "Sword", mesh: meshList.length, translation: [.5, 0, 0]});
				nodes[arm].children.push(blade);
				meshList.push({
					primitives: [
						{attributes: {POSITION: floats([0., 0, 0, .1, 0, 0, 0, .1, 0], "VEC3", [0, 0, 0], [.1, .1, 0])}}
					]
				});
			}
		}
		// Each joint's inverse bind: its place at rest undone.
		var inverse = [];
		for (joint in joints)
			inverse = inverse.concat([1., 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, joint == arm ? -1 : 0, 0, 1]);
		var skins:Array<Dynamic> = [{joints: joints, inverseBindMatrices: floats(inverse, "MAT4")}];
		var animations:Array<Dynamic> = [];
		if (animated) {
			var times = floats([0., 1], "SCALAR", [0], [1]);
			var turn = floats([0., 0, 0, 1, 0, 0, Math.sqrt(.5), Math.sqrt(.5)], "VEC4");
			var lift = floats([0., 0, 0, 0, 2, 0], "VEC3");
			animations.push({
				name: waveName,
				channels: [{sampler: 0, target: {node: arm, path: "rotation"}}],
				samplers: [{input: times, output: turn}]
			});
			animations.push({
				name: liftName,
				channels: [{sampler: 0, target: {node: root, path: "translation"}}],
				samplers: [{input: times, output: lift}]
			});
		}
		var data = b.getBytes();
		var document:Dynamic = {
			asset: {version: "2.0"},
			scene: 0,
			scenes: [{nodes: [0]}],
			nodes: nodes,
			meshes: meshList,
			skins: skins,
			animations: animations,
			buffers: [
				{byteLength: data.length, uri: "data:application/octet-stream;base64," + haxe.crypto.Base64.encode(data)}
			],
			bufferViews: views,
			accessors: accessors
		};
		if (meshList.length == 0)
			Reflect.deleteField(document, "meshes");
		return haxe.Json.stringify(document);
	}
}
