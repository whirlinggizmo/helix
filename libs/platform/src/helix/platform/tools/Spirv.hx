package helix.platform.tools;

import haxe.io.Bytes;

/** Provides rewriting a SPIR-V module's resources: the descriptor set and binding of each texture and uniform block, and the names of
	textures, structs and their members. The module otherwise remains unchanged. */
@:noCompletion
class Spirv {
	static inline final MAGIC = 0x07230203;
	static inline final OP_NAME = 5;
	static inline final OP_MEMBER_NAME = 6;
	static inline final OP_TYPE_STRUCT = 30;
	static inline final OP_VARIABLE = 59;
	static inline final OP_DECORATE = 71;
	static inline final DECORATION_BINDING = 33;
	static inline final DECORATION_SET = 34;

	/** The storage class of a texture (a combined sampler). */
	public static inline final TEXTURES = 0;

	/** The storage class of a uniform block. */
	public static inline final BLOCKS = 2;

	/** The kind `rename` reports for a struct's member. */
	public static inline final MEMBERS = -1;

	/** Returns a copy of a module with its textures, its structs (a uniform block's type is one) and their members renamed.

		@param module  The module, as glslang wrote it.
		@param rename  Receives what a name belongs to (`TEXTURES`, `BLOCKS` for a struct, or `MEMBERS`) and the name, and returns its new
			name, or null to retain it.
		@return  The module renamed.
		@throws CommandException  The bytes aren't a SPIR-V module. */
	public static function rename(module:Bytes, rename:(kind:Int, name:String) -> Null<String>):Bytes {
		var kinds = new Map<Int, Int>();
		instructions(module, (op, at, count) -> {
			if (op == OP_TYPE_STRUCT)
				kinds.set(module.getInt32(at + 4), BLOCKS);
			else if (op == OP_VARIABLE && module.getInt32(at + 12) == TEXTURES)
				kinds.set(module.getInt32(at + 8), TEXTURES);
		});
		var out = new haxe.io.BytesBuffer();
		out.addBytes(module, 0, 20);
		instructions(module, (op, at, count) -> {
			var text = at + (op == OP_MEMBER_NAME ? 12 : 8),
				kind = op == OP_MEMBER_NAME ? MEMBERS : op == OP_NAME ? kinds.get(module.getInt32(at + 4)) : null;
			var name = kind == null ? null : rename(kind, terminated(module, text, at + count * 4));
			if (name == null) {
				out.addBytes(module, at, count * 4);
				return;
			}
			// The name's bytes, ended by a zero and filled with zeros to a whole word.
			var bytes = Bytes.ofString(name), words = (bytes.length >> 2) + 1;
			out.addInt32((((text - at) >> 2) + words) << 16 | op);
			out.addBytes(module, at + 4, text - at - 4);
			out.addBytes(bytes, 0, bytes.length);
			for (_ in bytes.length...words * 4)
				out.addByte(0);
		});
		return out.getBytes();
	}

	// The text from at to its zero byte.
	static function terminated(module:Bytes, at:Int, end:Int):String {
		var length = 0;
		while (at + length < end && module.get(at + length) != 0)
			length++;
		return module.getString(at, length);
	}

	// Calls with each instruction's operation, the byte it starts at and its length in words.
	static function instructions(module:Bytes, visit:(op:Int, at:Int, count:Int) -> Void):Void {
		if (module.length < 20 || module.length % 4 != 0 || module.getInt32(0) != MAGIC)
			throw new CommandException("shader: not a SPIR-V module");
		var at = 20;
		while (at < module.length) {
			var word = module.getInt32(at), count = word >>> 16;
			if (count == 0)
				throw new CommandException("shader: a SPIR-V instruction of zero words");
			visit(word & 0xffff, at, count);
			at += count * 4;
		}
	}

	/** Returns a copy of a module with its resources bound anew.

		@param module  The module, as glslang wrote it.
		@param bind  Receives a resource's storage class (`TEXTURES` or `BLOCKS`) and its binding, and returns its new set and binding, or
			null to retain it as it is.
		@return  The module rebound.
		@throws CommandException  The bytes aren't a SPIR-V module. */
	public static function rebind(module:Bytes, bind:(storage:Int, binding:Int) -> Null<{set:Int, binding:Int}>):Bytes {
		var out = module.sub(0, module.length);
		var storage = new Map<Int, Int>(),
			bindingAt = new Map<Int, Int>(),
			setAt = new Map<Int, Int>();
		instructions(module, (op, at, count) -> {
			if (op == OP_VARIABLE)
				storage.set(module.getInt32(at + 8), module.getInt32(at + 12));
			else if (op == OP_DECORATE) {
				var decoration = module.getInt32(at + 8);
				if (decoration == DECORATION_BINDING)
					bindingAt.set(module.getInt32(at + 4), at + 12);
				else if (decoration == DECORATION_SET)
					setAt.set(module.getInt32(at + 4), at + 12);
			}
		});
		for (id => position in bindingAt) {
			var kind = storage.get(id);
			if (kind != TEXTURES && kind != BLOCKS || !setAt.exists(id))
				continue;
			var moved = bind(kind, out.getInt32(position));
			if (moved == null)
				continue;
			out.setInt32(position, moved.binding);
			out.setInt32(setAt.get(id), moved.set);
		}
		return out;
	}
}
