import helix.raylib.*;
import helix.raylib.internal.Frame;
import helix.raylib.internal.Runtime;

/** The Haxe side of a value suite (engines/raylib/parity/README.md): what helix-raylib returns, a line at a time, each led by its case's
	name, as shared/parity.h prints raylib's; `save` writes them to the file the command line names. tools/test_raylib_parity.py compares
	the two. */
@:access(helix.raylib.internal.Frame)
class Parity {
	static final out = new StringBuf();

	/** Whether a drawn vertex's z is printed: 2D vertices store rlgl's batch depth in raylib, draw order in helix-raylib. */
	public static var depth = true;

	public static function V2(x:Float, y:Float):Vector2
		return new Vector2(x, y);

	public static function V3(x:Float, y:Float, z:Float):Vector3
		return new Vector3(x, y, z);

	public static function R(x:Float, y:Float, w:Float, h:Float):Rectangle
		return new Rectangle(x, y, w, h);

	/** A line of output. */
	public static function line(s:String):Void
		out.add(s + "\n");

	/** helix-raylib drawing into a frame of its own, on graphics that don't retain anything, for `shape` to read back. */
	public static function open():Void {
		Raylib.SetTraceLogLevel(Raylib.LOG_NONE);
		var g = new StubGraphics();
		Runtime.graphics = g;
		Runtime.frame = new Frame(g);
	}

	/** What was drawn since the last shape, as parity.h's shape prints rlgl's batch: the batch flushed into the frame's pass, and the
		pass's immediate vertices read back; the frame is drawn after. */
	public static function shape(name:String):Void {
		var f = Runtime.frame, lines = [];
		f.flush();
		for (d in f.pass.draws) {
			if (d.buffers != null)
				continue;
			if (d.sprite) {
				// A sprite run: each record's quad as rlgl's batch stores it, its two triangles' corners 0 1 2 and 0 2 3, flat, without
				// a normal, the rectangle's u0, v0 then u0, v1 then u1, v1 then u1, v0.
				for (i in d.firstInstance...d.firstInstance + d.instances) {
					var at = i * 52;
					for (c in [0, 1, 2, 0, 2, 3]) {
						var u = f.spriteData.getFloat(at + (c < 2 ? 32 : 40)),
							v = f.spriteData.getFloat(at + (c == 0 || c == 3 ? 36 : 44));
						// Flat, with the normal rlgl's batch would store, the frame's.
						var v8 = [
							f.spriteData.getFloat(at + c * 8),
							f.spriteData.getFloat(at + c * 8 + 4),
							0.,
							u,
							v,
							f.nx,
							f.ny,
							f.nz
						];
						var values = [for (k in 0...8) if (depth || k != 2) Std.string(v8[k])];
						var color = [for (k in 0...4) Std.string(f.spriteData.get(at + 48 + k))];
						lines.push('$name T ' + values.concat(color).join(" "));
					}
				}
				continue;
			}
			for (k in d.first...d.first + d.count) {
				// Quads drawn through their indices, each one's four corners as two triangles, 0 1 2 and 0 2 3.
				var i = d.indices == 0 ? k : Std.int(k / 6) * 4 + [0, 1, 2, 0, 2, 3][k % 6];
				// raylib's 36-byte batch vertex: eight floats, then the color's four bytes.
				var at = i * 36;
				var v = [for (k in 0...8) if (depth || k != 2) Std.string(f.data.getFloat(at + k * 4))];
				var c = [for (k in 0...4) Std.string(f.data.get(at + 32 + k))];
				lines.push('$name ${d.primitive == Lines ? "L" : "T"} ' + v.concat(c).join(" "));
			}
		}
		line('$name drawn ${lines.length}');
		for (l in lines)
			line(l);
		f.draw(64, 64, true);
	}

	static function floats(name:String, label:String, v:Null<Array<Float>>, n:Int):Void
		line('$name $label ${v == null ? -1 : n}' + (v == null ? "" : [for (i in 0...n) " " + v[i]].join("")));

	/** A mesh's counts, then its vertices, texture coordinates, normals, tangents and indices (-1 for one it hasn't). */
	public static function mesh(name:String, m:Mesh):Void {
		line('$name mesh ${m.vertexCount} ${m.triangleCount}');
		floats(name, "vertices", m.vertices, m.vertexCount * 3);
		floats(name, "texcoords", m.texcoords, m.vertexCount * 2);
		floats(name, "normals", m.normals, m.vertexCount * 3);
		floats(name, "tangents", m.tangents, m.vertexCount * 4);
		line('$name indices ${m.indices == null ? -1 : m.triangleCount * 3}'
			+ (m.indices == null ? "" : [for (i in 0...m.triangleCount * 3) " " + m.indices[i]].join("")));
	}

	public static function hit(name:String, c:RayCollision):Void
		line('$name hit ${c.hit ? 1 : 0} ${c.distance} ${c.point.x} ${c.point.y} ${c.point.z} ${c.normal.x} ${c.normal.y} ${c.normal.z}');

	public static function flag(name:String, b:Bool):Void
		line('$name flag ${b ? 1 : 0}');

	public static function num(name:String, x:Float):Void
		line('$name num $x');

	public static function vec2(name:String, v:Vector2):Void
		line('$name vec2 ${v.x} ${v.y}');

	public static function rect(name:String, r:Rectangle):Void
		line('$name rect ${r.x} ${r.y} ${r.width} ${r.height}');

	public static function color(name:String, c:Color):Void
		line('$name color ${c.r} ${c.g} ${c.b} ${c.a}');

	/** An image's size, format and mipmaps, then its first level's bytes in hex, 48 to a line, as parity.h's image prints them. */
	public static function image(name:String, m:Image):Void {
		var size = m.data == null ? 0 : Raylib.GetPixelDataSize(m.width, m.height, m.format);
		line('$name image ${m.width} ${m.height} ${m.format} ${m.mipmaps} $size');
		var i = 0;
		while (i < size) {
			var hex = new StringBuf();
			for (k in i...(i + 48 < size ? i + 48 : size))
				hex.add(StringTools.hex(m.data.get(k), 2).toLowerCase());
			line('$name data #$hex');
			i += 48;
		}
	}

	/** Text: its UTF-8 bytes' count and the bytes in hex ("-" when there aren't any), or NULL, as parity.h's str prints raylib's. */
	public static function str(name:String, s:Null<String>):Void {
		if (s == null) {
			line('$name str NULL');
			return;
		}
		var bytes = haxe.io.Bytes.ofString(s, UTF8);
		line('$name str ${bytes.length} ${bytes.length == 0 ? "-" : bytes.toHex()}');
	}

	public static function box(name:String, b:BoundingBox):Void
		line('$name box ${b.min.x} ${b.min.y} ${b.min.z} ${b.max.x} ${b.max.y} ${b.max.z}');

	/** Writes the lines to the file the command line names. */
	public static function save():Void {
		#if js
		js.Syntax.code("require('fs').writeFileSync(process.argv[2], {0})", out.toString());
		#else
		sys.io.File.saveContent(Sys.args()[0], out.toString());
		#end
	}
}
