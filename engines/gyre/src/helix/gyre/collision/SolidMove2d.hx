package helix.gyre.collision;

/** How a solid moved in a step: a collider, or a solid tile layer. Its world matrix at the last step, and the move from that matrix to
	its matrix now, which a place of the layer moved with it is transformed by. */
@:noCompletion
@:allow(helix.gyre)
class SolidMove2d {
	// Whether the matrix at the last step is known: false until the solid's first step in its layer.
	var known = false;
	// The world matrix at the last step.
	var lastA = 1.;
	var lastB = 0.;
	var lastC = 0.;
	var lastD = 1.;
	var lastTx = 0.;
	var lastTy = 0.;
	// Whether the solid moved in the step executing, and how: from its matrix before to its matrix now.
	var moved = false;
	var a = 1.;
	var b = 0.;
	var c = 0.;
	var d = 1.;
	var tx = 0.;
	var ty = 0.;

	function new() {}

	// The matrix at the last step forgotten, so the next step doesn't move anything.
	function forget():Void {
		known = false;
		moved = false;
	}

	// The move since the last step, from the world matrix now: not moved when the matrix at the last step isn't known, or the solid
	// isn't tested.
	function follow(a:Float, b:Float, c:Float, d:Float, tx:Float, ty:Float, tested:Bool):Void {
		moved = false;
		var oldA = lastA, oldB = lastB, oldC = lastC, oldD = lastD;
		var oldTx = lastTx, oldTy = lastTy;
		var determinant = oldA * oldD - oldB * oldC;
		if (known && tested && determinant != 0 && (a != oldA || b != oldB || c != oldC || d != oldD || tx != oldTx || ty != oldTy)) {
			moved = true;
			if (a == oldA && b == oldB && c == oldC && d == oldD) {
				// Moved without a turn: exactly.
				this.a = this.d = 1;
				this.b = this.c = 0;
				this.tx = tx - oldTx;
				this.ty = ty - oldTy;
			} else {
				this.a = (a * oldD - c * oldB) / determinant;
				this.b = (b * oldD - d * oldB) / determinant;
				this.c = (c * oldA - a * oldC) / determinant;
				this.d = (d * oldA - b * oldC) / determinant;
				this.tx = tx - this.a * oldTx - this.c * oldTy;
				this.ty = ty - this.b * oldTx - this.d * oldTy;
			}
		}
		lastA = a;
		lastB = b;
		lastC = c;
		lastD = d;
		lastTx = tx;
		lastTy = ty;
		known = true;
	}

	// A place's x moved with the solid.
	inline function moveX(x:Float, y:Float):Float
		return a * x + c * y + tx;

	// A place's y moved with the solid.
	inline function moveY(x:Float, y:Float):Float
		return b * x + d * y + ty;
}
