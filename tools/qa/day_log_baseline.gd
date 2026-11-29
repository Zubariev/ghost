## Writes the family's day-log baseline (dev tool, sprint 003 P0): the fixture the day-log guard
## test compares with. Re-run only when a simulation change is intended, and say so in the log.
##   godot --headless --path . --script tools/qa/day_log_baseline.gd
extends SceneTree

const OUT: String = "res://tests/unit/fixtures/day_log_baseline.txt"
const DAYS: int = 3


func _initialize() -> void:
	var lines: PackedStringArray = DayLog.record(DAYS)
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("wrote %s (%d lines)" % [OUT, lines.size()])
	quit()
