## Which way a floor change goes from the order and timing of its two keys (user request
## 2026-12-04): the change-floor key (Space) and a direction key (W up, S down) in either order —
## W/S held then Space (stage 5e, as before), Space then W/S, both at once, or one tapped after the
## other within [member window_s] seconds. Pure logic with the time passed in, so it is unit-tested
## (tests/unit/ghost/floor_input_buffer_test.gd); HouseGame feeds it key presses.
##
## [codeblock]
## var buffer := FloorInputBuffer.new(0.4)
## buffer.press_floor(now, w_held, s_held)   # Space: 1 up / -1 down / 0 waiting for W or S
## buffer.press_direction(now, 1)            # W pressed: 1 if a Space is waiting, else 0
## buffer.take_unanswered_floor(now)          # true once when a lone Space ran out of time
## [/codeblock]
class_name FloorInputBuffer
extends RefCounted

## Seconds the second key may follow the first (ghost.json: floor_key_window_s).
var window_s: float = 0.4

# When Space was pressed with no direction (-1.0: none waiting).
var _floor_at: float = -1.0
# The last direction key tapped (1 up, -1 down; 0 none) and when.
var _direction: int = 0
var _direction_at: float = -1.0


func _init(window_seconds: float = 0.4) -> void:
	window_s = maxf(0.0, window_seconds)


## Space pressed at [param now] (seconds). Returns the floor change to make: the held direction
## (W 1, S -1; both or neither count as none), else a direction key tapped within the window, else 0
## and the press waits for a direction key. A change uses up both keys.
func press_floor(now: float, up_held: bool, down_held: bool) -> int:
	var direction: int = GhostNavigator.floor_direction(up_held, down_held)
	if direction == 0 and _direction != 0 and now - _direction_at <= window_s:
		direction = _direction
	if direction != 0:
		clear()
		return direction
	_floor_at = now
	return 0


## A direction key pressed at [param now] ([param direction]: 1 up, -1 down). Returns that direction
## when a Space is waiting within the window (the change to make, both keys used up), else 0 and the
## tap is remembered for a Space that follows.
func press_direction(now: float, direction: int) -> int:
	if direction == 0:
		return 0
	if _floor_at >= 0.0 and now - _floor_at <= window_s:
		clear()
		return direction
	_floor_at = -1.0
	_direction = direction
	_direction_at = now
	return 0


## True once when a Space has waited longer than the window with no direction key (for the
## "how to change floor" hint); the press is then forgotten.
func take_unanswered_floor(now: float) -> bool:
	if _floor_at >= 0.0 and now - _floor_at > window_s:
		_floor_at = -1.0
		return true
	return false


## True while a Space is waiting for a direction key.
func is_waiting(now: float) -> bool:
	return _floor_at >= 0.0 and now - _floor_at <= window_s


## Forgets every waiting key.
func clear() -> void:
	_floor_at = -1.0
	_direction = 0
	_direction_at = -1.0
