## The tricycle push capture (`tools/play.sh push-test`, user request 2026-12-06, [PropPush]): the
## ghost glides into the back yard's tricycle from the left (it rolls right, facing right), then
## from the right (it rolls back left, facing left), then once with reduced motion. Saves PNGs to
## the directory it is given; never used in play. Started through the props-test entry
## ("--props-test --push-test") so the game class does not grow.
class_name PushCaptures
extends RefCounted

const ROOM := "back_yard"

var g: HouseGame


func _init(game: HouseGame) -> void:
	g = game


func run_push_test(dir: String) -> void:
	g._hud._time = GameHud.HELP_FIRST_SECONDS + 1.0
	g._hud.tick(0.0)
	var home: Vector2 = g._stage.layout.kind_uv(ROOM, "tricycle_toy")
	var size: Vector2 = g._stage.layout.size(ROOM)
	var side: float = 0.9 / size.x   # the ghost starts 0.9 m to the side, out of reach
	await g._show(dir, "t00-parked", "10:00", ROOM, home + Vector2(-side, 0.02))
	# from the left: glide right until it touches, then watch it roll
	await _glide_to_touch(Vector2(1.0, 0.0), home + Vector2(-side, 0.02))
	await g._frames(dir, "t01-left-touch-0.1s", 0.1, 0.0)
	await g._frames(dir, "t02-left-rolling-0.4s", 0.3, 0.0)
	await g._frames(dir, "t03-left-stopped", 0.8, 0.0)
	# from the right: the ghost goes round to its right side and pushes it back
	var now: Vector2 = _trike_uv()
	g._navigator.place(ROOM, Vector2(minf(now.x + side, 0.98), now.y + 0.02))
	await g._frames(dir, "t04-right-of-it", 0.2, 0.0)
	await _glide_to_touch(Vector2(-1.0, 0.0), g._navigator.uv)
	await g._frames(dir, "t05-right-touch-0.1s", 0.1, 0.0)
	await g._frames(dir, "t06-right-rolling-0.4s", 0.3, 0.0)
	await g._frames(dir, "t07-right-stopped", 0.8, 0.0)
	# reduced motion: one short slide
	g._stage.reduced_motion = true
	now = _trike_uv()
	g._navigator.place(ROOM, Vector2(maxf(now.x - side, 0.02), now.y + 0.02))
	await g._frames(dir, "t08-reduced-left-of-it", 0.2, 0.0)
	await _glide_to_touch(Vector2(1.0, 0.0), g._navigator.uv)
	await g._frames(dir, "t09-reduced-after", 0.3, 0.0)
	g._stage.reduced_motion = false


## Where the tricycle is drawn now.
func _trike_uv() -> Vector2:
	for piece: Dictionary in g._stage.layout.pieces(ROOM):
		if String(piece["kind"]) == "tricycle_toy":
			var shown: Dictionary = g._stage.prop_push.posed(ROOM, piece)
			return Vector2(float(shown["u"]), float(shown["v"]))
	return Vector2(-1, -1)


## Moves the ghost from [param from] along [param direction] at about walking pace until the
## tricycle starts to roll (or a few seconds pass).
func _glide_to_touch(direction: Vector2, from: Vector2) -> void:
	var at: Vector2 = from
	var start: Vector2 = _trike_uv()
	var left: float = 4.0
	while left > 0.0 and _trike_uv().is_equal_approx(start):
		at += g._stage.layout.to_uv(ROOM, direction * 1.5 * 0.016)
		g._navigator.place(ROOM, at)
		g._update_view()
		await g.get_tree().process_frame
		left -= 0.016
