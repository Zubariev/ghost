## A piece can step out of the picture while someone uses it (user decision 2026-12-06): the hall's
## parked tricycle disappears while the daughter rides it ("hidden_during": activity ids).
extends GdUnitTestSuite


func _routine(activity_id: String) -> NpcRoutine:
	var house := HouseState.from_dict({"rooms": [{"id": "hall"}]})
	var schedule := Schedule.from_dict({"npc_id": "daughter", "start_room": "hall", "activities": [
		{"id": activity_id, "start": "00:00", "end": "23:59", "room": "hall", "animation": "stand"}]})
	var routine := NpcRoutine.new(schedule, house, 15)
	routine.current = schedule.activities[0]
	return routine


func test_the_parked_tricycle_is_hidden_while_she_rides_it() -> void:
	# Arrange
	var tricycle: Dictionary = {"kind": "tricycle", "u": 0.9, "v": 0.4, "decor": true, "hidden_during": ["daughter_tricycle"]}
	var riding: Array[NpcRoutine] = [_routine("daughter_tricycle")]
	var playing: Array[NpcRoutine] = [_routine("daughter_dolls_noon")]
	# Act / Assert
	assert_bool(RoomStage.hidden_while_used(tricycle, riding)).is_true()
	assert_bool(RoomStage.hidden_while_used(tricycle, playing)).is_false()


func test_a_piece_without_the_field_is_always_drawn() -> void:
	var riding: Array[NpcRoutine] = [_routine("daughter_tricycle")]
	assert_bool(RoomStage.hidden_while_used({"kind": "tricycle", "u": 0.9, "v": 0.4}, riding)).is_false()


func test_the_halls_tricycle_hides_during_the_ride_in_the_real_data() -> void:
	# The real hall tricycle names the daughter's ride, and that activity exists in her schedule.
	var furniture: Dictionary = JsonData.read(RoomLayout.FURNITURE_PATH)
	var hidden: Array = []
	for piece: Dictionary in furniture["rooms"]["hall"]:
		if String(piece["kind"]) == "tricycle":
			hidden = piece.get("hidden_during", [])
	assert_array(hidden).contains(["daughter_tricycle"])
	var ids: Array = []
	for activity: Dictionary in JsonData.read("res://assets/data/schedules/daughter.json")["activities"]:
		ids.append(String(activity["id"]))
	assert_array(ids).contains(["daughter_tricycle"])
