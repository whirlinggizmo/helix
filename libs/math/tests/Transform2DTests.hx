import helix.math.Matrix3;
import helix.math.Transform2D;
import helix.math.Trig;
import helix.math.Vector2;

/** Checks Transform2D with the library alone: created, copied and reset, each returning itself; its forward and right; moved along them
	and toward a point (stopping short of it); turned, turned to face a point at once or by a step, and swung around one; points
	transformed and its matrix, pinned to plain 3 x 3 algebra computed apart from Haxe; each result into a new value or the one provided,
	alike, even when the one provided is its own position; and recovered from a matrix. */
class Transform2DTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float):Bool
		return Math.abs(a - b) < 1e-9;

	static function at(p:Vector2, x:Float, y:Float):Bool
		return near(p.x, x) && near(p.y, y);

	static function is(m:Matrix3, values:Array<Float>):Bool
		return near(m.a, values[0]) && near(m.b, values[1]) && near(m.c, values[2]) && near(m.d, values[3]) && near(m.tx, values[4]) && near(m.ty, values[5]);

	static function sample():Transform2D {
		var t = new Transform2D();
		t.position.set(3, -4);
		t.rotation = .9;
		t.scale.set(2, .5);
		return t;
	}

	// Runs a result into a new vector and into one provided, and into the transform's own position: the same each way.
	static function twoWays(op:(Transform2D, Null<Vector2>) -> Vector2, message:String):Vector2 {
		var t = sample();
		var result = op(t, null), given = new Vector2();
		check(op(sample(), given) == given && given.equals(result) && t.position.equals(sample().position), '$message: into a new vector or the one provided');
		var own = sample();
		check(op(own, own.position) == own.position && own.position.equals(result), '$message: into its own position');
		return result;
	}

	static function main():Void {
		var t = new Transform2D();
		check(t.position.x == 0 && t.position.y == 0 && t.rotation == 0 && t.scale.x == 1 && t.scale.y == 1, "created at the origin, facing +x, at scale 1");
		check(at(t.computeForward(), 1, 0) && at(t.computeRight(), 0, 1), "facing +x, its right +y");
		var s = sample();
		check(t.copyFrom(s) == t && t.position.equals(s.position) && t.rotation == .9 && t.scale.equals(s.scale) && t.position != s.position,
			"copied, returning itself");
		check(t.makeIdentity() == t && t.position.x == 0 && t.rotation == 0 && t.scale.y == 1, "reset, returning itself");

		// Pinned: plain 3 x 3 algebra in Python, apart from Haxe and Trig.
		check(is(sample().toMatrix(), [
			1.2432199365413288,
			1.5666538192549668,
			-0.3916634548137417,
			0.3108049841353322,
			3,
			-4
		]), "its matrix scales, turns and moves: pinned");
		var m = new Matrix3();
		check(sample().toMatrix(m) == m && is(m, [
			1.2432199365413288,
			1.5666538192549668,
			-0.3916634548137417,
			0.3108049841353322,
			3,
			-4
		]), "its matrix, into the one provided");
		var point = twoWays((t, out) -> t.transformPoint(1.5, 2, out), "transformPoint");
		check(at(point, 4.081502995184509, -1.0284093028468853), "a point transformed: pinned");
		check(point.equals(sample().toMatrix().transformPoint(1.5, 2)), "a point transformed as its matrix transforms it");
		check(at(twoWays((t, out) -> t.computeForward(out), "computeForward"), 0.6216099682706644, 0.7833269096274834), "its forward: pinned");
		check(at(twoWays((t, out) -> t.computeRight(out), "computeRight"), -0.7833269096274834, 0.6216099682706644), "its right: pinned");

		s = sample();
		check(s.moveForward(2) == s
			&& s.moveRight(-1) == s
			&& at(s.position, 5.026546846168812, -3.054956149015698), "moved forward 2 and left 1: pinned");
		check(s.lookAt(10, 7) == s && near(s.rotation, 1.1114563205061627), "turned to face a point: pinned");
		check(s.lookAt(s.position.x, s.position.y) == s
			&& near(s.rotation, 1.1114563205061627), "with a point at its position, it faces as it was");
		check(s.orbit(1, 1, .6) == s && at(s.position, 6.612852986733994, -0.07314035621791559) && near(s.rotation, 1.7114563205061626),
			"swung around a point, still facing the same way past it: pinned");
		check(s.rotate(-.6) == s && near(s.rotation, 1.1114563205061627), "turned back");

		var walker = new Transform2D();
		walker.position.set(3, 4);
		check(walker.moveToward(0, 0, 2) == walker && at(walker.position, 1.8, 2.4), "moved toward a point");
		walker.moveToward(0, 0, 100);
		check(near(walker.position.length, .001), "stopped short of the point, the nearest distance away");
		walker.moveToward(0, 0, 1);
		check(near(walker.position.length, .001), "not nearer once there");
		walker.moveToward(0, 0, -1, 0);
		check(near(walker.position.length, 1.001), "moved away");
		walker.position.set(0, 0);
		check(walker.moveToward(0, 0, 1) == walker && walker.position.x == 0 && walker.position.y == 0, "at the point, it stays");

		// Back from a matrix: what formed it, or the matrix again.
		for (made in [
			sample(),
			{
				var u = sample();
				u.rotation = -2.8;
				u.scale.set(-.5, 3);
				u;
			},
			{var u = sample(); u.scale.set(0, 2); u;}
		]) {
			var matrix = made.toMatrix(),
				back = Transform2D.fromMatrix(matrix);
			check(is(back.toMatrix(), [matrix.a, matrix.b, matrix.c, matrix.d, matrix.tx, matrix.ty]), "back from its matrix, the same matrix");
		}
		var back = Transform2D.fromMatrix(sample().toMatrix(), t);
		check(back == t && at(t.position, 3, -4) && near(t.rotation, .9) && at(t.scale, 2, .5), "back from its matrix into the one provided: what formed it");
		var mirrored = Transform2D.fromMatrix(Matrix3.fromScale(1, -1));
		check(mirrored.rotation == 0 && at(mirrored.scale, 1, -1), "a mirroring matrix: y's scale less than 0");
		var sheared = Transform2D.fromMatrix(new Matrix3().set(2, 0, 1, 3, 0, 0));
		check(sheared.rotation == 0 && at(sheared.scale, 2, 3), "a shearing matrix: its x axis preserved, the shear lost");

		// Turned toward a point by a step.
		var turret = new Transform2D();
		turret.position.set(2, 1);
		check(turret.rotateToward(2, 5, .5) == turret && near(turret.rotation, .5), "turned toward a point by a step");
		turret.rotateToward(2, 5, .5).rotateToward(2, 5, .5);
		check(near(turret.rotation, 1.5), "and again, a step at a time");
		check(turret.rotateToward(2, 5, .5).rotation == Trig.atan2(4, 0), "within a step: facing the point exactly");
		check(turret.rotateToward(2, 1, .5).rotation == Trig.atan2(4, 0), "with a point at its position, it remains as it is");
		check(turret.rotateToward(9, 1, 0).rotation == Trig.atan2(4, 0) && turret.rotateToward(9, 1, -1).rotation == Trig.atan2(4, 0),
			"with a step of 0 or less, it remains as it is");
		turret.rotation = 3;
		check(near(turret.rotateToward(1, 0, .25).rotation, 3.25), "the short way round, past pi");
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
