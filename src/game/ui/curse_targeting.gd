## The decisions behind placing curses by dragging them from the slot bar (sprint 004, S4-03;
## sprint-004.md curse rules 3 and 7; user decision 2026-12-05: drag and drop only, like the elixirs
## and the monocle — no slot keys, no E). Which drop places, which is refused and why, which spot is
## under the pointer, and when the one-time hint shows. Logic only, no nodes: [CurseUi] shows the
## result and [AnomalyHooks] does the placing.
##
## [codeblock]
## CurseTargeting.goes_on_ghost(system, item)                           # false for curses
## CurseTargeting.spot_under(screen_spots, pointer, radius)             # the hovered hide id, or ""
## CurseTargeting.drop_decision(system, curse, room, hide_id, in_reach) # "" = place, else a reason key
## CurseTargeting.hint_due(system, hints_seen, bar_items)               # show the drag hint now?
## CurseTargeting.refusal_text(system, curse, reason)                   # the player-facing warning
## [/codeblock]
class_name CurseTargeting
extends RefCounted

## A drop on no hiding spot: the drag snaps back, nothing spent (not shown as a refusal).
const CANCEL: String = "CURSE_CANCELLED"
## The spot is valid but the ghost is too far from it (strings.csv key).
const OUT_OF_RANGE: String = "CURSE_REFUSED_RANGE"
## The [member GameSettings.hints_seen] id of the one-time "drag a curse onto furniture" hint.
const HINT_ID: String = "curse_drag"


## True when [param item_id] may be dropped on (used by) the ghost: curses go on furniture only.
static func goes_on_ghost(system: AnomalySystem, item_id: String) -> bool:
	return not system.is_curse(item_id)


## The warning shown for refusal [param reason] (a REFUSED_* key) of [param curse_id], in player
## terms (user decision 2026-12-05): a missing target, activity or working thing (the computer) also
## says what the curse needs
## ([code]CURSE_NEEDS_<anomaly>[/code], e.g. "Бабуся має куховарити на кухні.").
static func refusal_text(system: AnomalySystem, curse_id: String, reason: String) -> String:
	var text: String = TranslationServer.translate(reason)
	if reason in [AnomalySystem.REFUSED_ABSENT, AnomalySystem.REFUSED_ACTIVITY, AnomalySystem.REFUSED_OBJECT]:
		text = fill(text, TranslationServer.translate("CURSE_NEEDS_" + system.anomaly_for_curse(curse_id)))
	return text


## [param template] with its [code]%s[/code] replaced by [param value]; without one (no translation
## loaded: the bare key) the value is appended, so a missing string never breaks the formatting.
static func fill(template: String, value: String) -> String:
	return template % value if template.contains("%s") else template + " " + value


## Letting [param curse_id] go over [param hide_id] ("" = no spot) by a ghost in [param room_id]:
## "" places it, [constant CANCEL] snaps it back, anything else is the refusal key. The same check
## as the drop itself ([method AnomalySystem.can_place]: room, spot, fired today, someone there, the
## target(s) present doing the activity, energy) comes first, then the reach.
static func drop_decision(system: AnomalySystem, curse_id: String, room_id: String, hide_id: String, in_reach: bool) -> String:
	if hide_id.is_empty():
		return CANCEL
	var refusal: String = system.can_place(curse_id, room_id, hide_id)
	if not refusal.is_empty():
		return refusal
	return "" if in_reach else OUT_OF_RANGE


## The spot of [param spots] ([{id, at}], screen points) nearest [param point] within
## [param radius] px; "" for none.
static func spot_under(spots: Array[Dictionary], point: Vector2, radius: float) -> String:
	var best: String = ""
	var best_distance: float = radius
	for spot: Dictionary in spots:
		var distance: float = point.distance_to(spot["at"])
		if distance <= best_distance:
			best = String(spot["id"])
			best_distance = distance
	return best


## True when the one-time drag hint should show: a curse is in the bar ([param bar_items], item ids)
## and [constant HINT_ID] is not in [param hints_seen] yet.
static func hint_due(system: AnomalySystem, hints_seen: Array[String], bar_items: Array[String]) -> bool:
	if HINT_ID in hints_seen:
		return false
	for item: String in bar_items:
		if system.is_curse(item):
			return true
	return false
