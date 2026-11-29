## The ghost's recoveries after being caught (sprint 003, task S3-B2; user decision D1, 2026-11-28).
## A catch is a deep contact (seen up close, found in a hiding spot, the spot used). The ghost has
## [code]max_respawns[/code] recoveries (ghost.json, 3): catches 1..max return it to the back yard,
## the next catch ends the game.
##
## [br]- One catch event counts once: two people catching the ghost in the same game minute
##   ([param stamp], a running minute count from the stealth system) use one recovery.
## [br]- Peripheral notice is never a catch. Nothing resets the count during a run; a loaded save
##   brings its own count, an older save starts with every recovery left.
##
## [codeblock]
## var respawns := GhostRespawns.new(JsonData.read("res://assets/data/ghost/ghost.json"))
## match respawns.register_catch(stamp):
##     GhostRespawns.Result.GAME_OVER: end_the_game()
##     _: return_the_ghost()
## [/codeblock]
class_name GhostRespawns
extends RefCounted

## What a catch leads to.
enum Result {
	RESPAWN,     ## a recovery was used: return the ghost
	SAME_CATCH,  ## the catch already counted this minute: return the ghost, nothing used
	GAME_OVER,   ## no recovery left: the game ends, the ghost stays where it is
}

const DEFAULT_MAX: int = 3

## Recoveries used so far.
var used: int = 0

var _max: int
var _exhausted: bool = false
var _last_stamp: int = -1
var _last_result: Result = Result.RESPAWN


func _init(config: Dictionary) -> void:
	_max = maxi(0, int(config.get("max_respawns", DEFAULT_MAX)))


## Recoveries left (0 means the next catch ends the game).
func left() -> int:
	return maxi(0, _max - used)


## The configured number of recoveries.
func max_count() -> int:
	return _max


## True once a catch came with no recovery left.
func is_exhausted() -> bool:
	return _exhausted


## A catch at running minute [param stamp]; uses a recovery unless this minute's catch already did.
func register_catch(stamp: int) -> Result:
	if _exhausted:
		return Result.GAME_OVER
	if stamp == _last_stamp:
		return Result.SAME_CATCH if _last_result != Result.GAME_OVER else Result.GAME_OVER
	_last_stamp = stamp
	if used < _max:
		used += 1
		_last_result = Result.RESPAWN
	else:
		_exhausted = true
		_last_result = Result.GAME_OVER
	return _last_result


## The recoveries used and the last catch, for a save game ([method load_state]).
func save_state() -> Dictionary:
	return {"used": used, "exhausted": _exhausted, "last_stamp": _last_stamp, "last_result": int(_last_result)}


## Restores [method save_state]'s data; an empty dictionary (a save from before sprint 003) leaves
## every recovery.
func load_state(data: Dictionary) -> void:
	used = clampi(int(data.get("used", 0)), 0, _max)
	_exhausted = bool(data.get("exhausted", false))
	_last_stamp = int(data.get("last_stamp", -1))
	_last_result = int(data.get("last_result", Result.RESPAWN)) as Result
