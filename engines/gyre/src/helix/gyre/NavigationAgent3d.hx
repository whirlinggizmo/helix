package helix.gyre;

import helix.gyre.collision.CollisionSteps;
import helix.gyre.collision.StepPart;
import helix.math.Vector3;
import helix.recast.NavigationCrowd;
import helix.recast.NavigationPath3d;

/** Moves a body to a place along a path, around the level's walls and the other agents: one of a pack chasing the hero.

	```haxe
	var agent = new NavigationAgent3d(navigation, monster);
	agent.speed = 3;
	agent.arriveDistance = 1.8;
	agent.onArrive = () -> monster.attack();

	// In the scene's fixedUpdate, a few times a second:
	agent.goTo(hero.transform.position);
	```

	While it moves, it sets the x and z of its body's velocity in each fixed step, after `Scene.fixedUpdate`. The body then moves as any
	other, so walls stop it and steps are climbed. It doesn't turn the body. While it doesn't move, the velocity is the application's.

	Agents of one navigation mesh go around each other. One that isn't moving is avoided too, so the hero has an agent although the
	player moves it. An agent whose body is disabled (`Collider3d.enabled`), such as a dead monster's, isn't in the way. Agents may still
	touch where there isn't room: set `Body3d.pushable` for them to part. An agent the others leave without a way on stands for a
	second or two, still `moving`, and then tries again. It is disposed with its body. */
@:allow(helix.gyre)
class NavigationAgent3d {
	/** Creates an agent that isn't moving.

		@param navigation  The navigation mesh its paths are found on, built for a body of this one's size.
		@param body  The body it moves. */
	public function new(navigation:NavigationMesh3d, body:Body3d) {
		this.navigation = navigation;
		this.body = body;
		if (steps == null) {
			steps = new AgentSteps();
			CollisionSteps.addPart(steps);
		}
		turn = created++;
		live.push(this);
	}

	/** Gets or sets the speed it moves at, in world units a second, 0 or more, clamped. 4 by default. It eases into it over a fraction of
		a second, and is slower only while it steers around others or stands. */
	public var speed(default, set):Float = 4;

	/** Gets or sets how near its path's end the agent arrives, in world units along the path, 0 or more, clamped. 0.1 by default. For a
		pack, it is the distance they attack from, as they can't all stand at one place. */
	public var arriveDistance(default, set):Float = .1;

	/** Gets or sets a value indicating whether it steers around the other agents. True by default. When false, it follows its path alone,
		and the others still go around it. */
	public var avoidsAgents:Bool = true;

	/** Gets or sets the function called when it arrives, once for each `goTo`: at the place, or at the reachable place nearest it
		(`path.isPartial`). It is called in the fixed step, once the agent has stopped. It isn't called after `stop`. Null by default. */
	public var onArrive:Null<Void->Void> = null;

	/** Gets a value indicating whether it moves toward its place. False once it arrives, after `stop`, and until the first `goTo`. */
	public var moving(default, null):Bool = false;

	/** Gets the path it follows, without corners until the first `goTo` computes one. It isn't to be written to. */
	public final path:NavigationPath3d = new NavigationPath3d();

	/** Computes a path to a place and moves along it, in place of the last. The path is found during the call, so for a place that moves,
		call it a few times a second, not each step, and at different steps for different agents.

		@param place  The place, in world units, moved to the nearest ground as `NavigationMesh3d.findPath` does.
		@return  True when a path was found. False before the navigation mesh is built, or when the body isn't near the ground: it then
			continues as it was. */
	public function goTo(place:Vector3):Bool {
		if (body.disposed || !find(place))
			return false;
		target.copyFrom(place);
		// Standing until the next step, when it is called from onArrive.
		desired.set(0, 0, 0);
		if (!moving) {
			waits = blockedCount = 0;
			isDue = true;
			check();
		}
		moving = true;
		return true;
	}

	/** Stops it, with the body's velocity across the ground set to 0. The velocity is the application's from then on. */
	public function stop():Void {
		moving = false;
		body.velocity.x = 0;
		body.velocity.z = 0;
	}

	// The agents whose bodies aren't disposed, in the order they were created, and their part of each fixed step, added by the first one.
	static final live:Array<NavigationAgent3d> = [];
	static var steps:Null<AgentSteps> = null;
	static var created = 0;

	// How near a corner is reached, against the body's radius; how far off its path the agent is before it computes another, against it; and
	// the least steps between two such searches.
	static inline final REACH = .4;
	static inline final ASTRAY = 2.;
	static inline final SEARCH_STEPS = 15;
	// An agent that, over so many steps, moved less than this share of the distance its speed covers is blocked. It then stands for so
	// many steps and as many more as its turn among the agents adds, unless its place moves further than FOLLOWED units meanwhile.
	static inline final CHECK_STEPS = 24;
	static inline final BLOCKED_SHARE = .25;
	static inline final WAIT_STEPS = 45;
	static inline final WAIT_TURNS = 45;
	// Each time in a row it is blocked it stands as long again, up to this many times.
	static inline final MOST_WAITS = 3;
	static inline final FOLLOWED = 1.;
	// The seconds in which an agent's velocity may turn from its speed one way to a stand.
	static inline final EASE_SECONDS = .15;
	// How often an agent chooses its way around the others, a second: it moves toward the last chosen meanwhile. The agents choose by
	// turns, about as many in each step.
	static inline final CHOICES = 30;

	// Vectors shared by every agent, which one step uses at a time.
	static final place = new Vector3();
	static final from = new Vector3();
	static final corner = new Vector3();

	final navigation:NavigationMesh3d;
	final body:Body3d;
	// The place requested, and the corner of the path it walks to.
	final target = new Vector3();
	final found = new NavigationPath3d();
	var next = 0;
	var searchedAgo = 0;
	// Where it was when its way was last checked, and how many steps ago; the steps it still stands, blocked, and the place it was
	// blocked on the way to.
	var checkedX = 0.;
	var checkedZ = 0.;
	var checkedAgo = 0;
	var waits = 0;
	var blockedCount = 0;
	final waitedFor = new Vector3();
	final turn:Int;
	// The velocity it would have without the others, in this step.
	final desired = new Vector3();
	// The velocity around the others last chosen, and whether it is to choose in the next step whatever its turn, as it sets off.
	final chosen = new Vector3();
	var isDue = true;

	function set_speed(value:Float):Float
		return speed = value > 0 && value < Math.POSITIVE_INFINITY ? value : 0;

	function set_arriveDistance(value:Float):Float
		return arriveDistance = value > 0 ? value : 0;

	// A path to a place found, and the path followed replaced by it only when there is one.
	function find(to:Vector3):Bool {
		searchedAgo = 0;
		if (!navigation.findPath(body.computeWorldPosition(place), to, found))
			return false;
		path.copyFrom(found);
		next = 1;
		return true;
	}

	// The velocity along the path for this step written into desired. False when the agent has arrived.
	function follow(seconds:Float):Bool {
		body.computeWorldPosition(place);
		var radius = navigation.options.radius;
		searchedAgo++;
		while (next < path.cornerCount) {
			path.getCorner(next, corner);
			path.getCorner(next - 1, from);
			var dx = corner.x - place.x, dz = corner.z - place.z;
			var distance = Math.sqrt(dx * dx + dz * dz);
			var alongX = corner.x - from.x, alongZ = corner.z - from.z;
			var length = Math.sqrt(alongX * alongX + alongZ * alongZ);
			var last = next == path.cornerCount - 1;
			// Pushed past a corner by the others, it continues from there.
			var passed = length > 0 && dx * alongX + dz * alongZ <= 0 && distance < ASTRAY * radius;
			if (!last && (distance <= REACH * radius || passed)) {
				next++;
				continue;
			}
			// Beside the path further than it steers around others by, a wall may stand between, so it computes another.
			var aside = length > 0 ? Math.abs(dx * alongZ - dz * alongX) / length : distance;
			if (aside > ASTRAY * radius && searchedAgo >= SEARCH_STEPS && find(target))
				continue;
			if (Math.abs(corner.y - place.y) < navigation.options.height || !last) {
				var rest = distance;
				for (i in next...path.cornerCount - 1) {
					if (rest > arriveDistance)
						break;
					path.getCorner(i, from);
					path.getCorner(i + 1, corner);
					rest += corner.distance(from);
				}
				if (rest <= arriveDistance || rest == 0)
					return false;
				path.getCorner(next, corner);
			}
			var rate = distance > 0 && !blocked(seconds) ? speed / distance : 0;
			desired.set(dx * rate, 0, dz * rate);
			return true;
		}
		return false;
	}

	// Whether the others or a wall leave it without a way on, so it stands rather than turns about on the spot. The place is where it is.
	function blocked(seconds:Float):Bool {
		if (waits > 0) {
			waits--;
			if (waits > 0 && target.distance(waitedFor) <= FOLLOWED)
				return true;
			waits = 0;
			check();
			return false;
		}
		if (++checkedAgo < CHECK_STEPS)
			return false;
		var dx = place.x - checkedX, dz = place.z - checkedZ;
		var most = BLOCKED_SHARE * speed * CHECK_STEPS * seconds;
		check();
		if (dx * dx + dz * dz >= most * most) {
			blockedCount = 0;
			return false;
		}
		blockedCount = blockedCount < MOST_WAITS ? blockedCount + 1 : MOST_WAITS;
		waits = blockedCount * WAIT_STEPS + (turn * 17) % WAIT_TURNS;
		waitedFor.copyFrom(target);
		return true;
	}

	// Its way is checked from where it is now.
	function check():Void {
		body.computeWorldPosition(place);
		checkedX = place.x;
		checkedZ = place.z;
		checkedAgo = 0;
	}

	// Whether the agent's body is in a scene and in the others' way.
	function takesPart(scene:Scene):Bool
		return body.enabled && body.inScene(scene);
}

/** The agents' part of each fixed step, before the bodies': those that arrived, or whose navigation mesh was
	disposed, stopped, and the arrived ones' functions called, then every moving
	one's velocity computed, all of a navigation mesh's in one call. */
@:noCompletion
@:allow(helix.gyre)
class AgentSteps extends StepPart {
	// The agents of the step, as a function called may create or dispose of others.
	final running:Array<NavigationAgent3d> = [];
	final crowded:Array<NavigationAgent3d> = [];

	function new()
		super(1);

	override function step(scene:Scene, seconds:Float, paused:Bool):Void {
		var live = NavigationAgent3d.live;
		var i = live.length;
		while (--i >= 0)
			if (live[i].body.disposed)
				live.splice(i, 1);
		running.resize(0);
		for (agent in live)
			if (agent.moving && agent.takesPart(scene) && runs(agent, paused))
				running.push(agent);
		for (agent in running)
			if (agent.moving && !agent.body.disposed && (!agent.navigation.ready || !agent.follow(seconds))) {
				agent.stop();
				if (agent.onArrive != null && agent.navigation.ready)
					agent.onArrive();
			}
		for (navigation in NavigationMesh3d.live)
			compute(navigation, scene, seconds, paused);
		running.resize(0);
	}

	// Whether an agent's body moves in this step: while the scene is paused, only one that runs Always.
	static function runs(agent:NavigationAgent3d, paused:Bool):Bool
		return !paused || agent.body.effectiveProcessMode() == Always;

	// The velocities of a navigation mesh's agents.
	function compute(navigation:NavigationMesh3d, scene:Scene, seconds:Float, paused:Bool):Void {
		crowded.resize(0);
		var any = false;
		for (agent in NavigationAgent3d.live)
			if (agent.navigation == navigation && !agent.body.disposed && agent.takesPart(scene)) {
				crowded.push(agent);
				any = any || agent.moving && runs(agent, paused);
			}
		if (!any)
			return;
		navigation.movedCount++;
		var crowd = navigation.useCrowd();
		if (crowd == null)
			return;
		crowd.bodyCount = crowded.length;
		var radius = navigation.options.radius;
		// The steps between an agent's choices: 2 at 60 steps a second.
		var turns = Math.round(1 / (NavigationAgent3d.CHOICES * seconds));
		if (turns < 1)
			turns = 1;
		for (i in 0...crowded.length) {
			var agent = crowded[i], velocity = agent.body.velocity;
			// One that stood doesn't have a velocity to continue at.
			agent.isDue = agent.isDue || (navigation.movedCount + agent.turn) % turns == 0 || agent.chosen.x == 0 && agent.chosen.z == 0;
			crowd.setBody(i, agent.body.computeWorldPosition(NavigationAgent3d.place), velocity, agent.moving ? agent.desired : velocity, radius, agent.moving
				&& agent.avoidsAgents && agent.isDue);
		}
		crowd.computeVelocities();
		for (i in 0...crowded.length) {
			var agent = crowded[i];
			if (!agent.moving || !runs(agent, paused))
				continue;
			// One that doesn't avoid the others, or stands, has the velocity its path requires in each step.
			var to = agent.chosen;
			if (agent.isDue || !agent.avoidsAgents || agent.desired.x == 0 && agent.desired.z == 0)
				crowd.getVelocity(i, to);
			agent.isDue = false;
			// Eased toward it, so a body among others doesn't tremble.
			var v = agent.body.velocity;
			var dx = to.x - v.x, dz = to.z - v.z;
			var change = Math.sqrt(dx * dx + dz * dz),
				most = agent.speed * seconds / NavigationAgent3d.EASE_SECONDS;
			var part = change > most ? most / change : 1;
			v.x += dx * part;
			v.z += dz * part;
		}
		crowded.resize(0);
	}
}
