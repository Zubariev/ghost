## Where each value of a JSON text sits (character offsets), so a tool can replace one entry
## and leave every other byte of the file as it was (prop layout editor, 2026-12-06).
## A node is {s: start, e: end (exclusive)} plus "keys" (object: key -> node) or "items"
## (array: nodes). Assumes valid JSON (parse it with [JSON] first).
##
## [codeblock]
## var root: Dictionary = JsonSpans.scan(text)
## var entry: Dictionary = root["keys"]["rooms"]["keys"]["kitchen"]["items"][3]
## var new_text: String = text.substr(0, entry["s"]) + replacement + text.substr(entry["e"])
## [/codeblock]
class_name JsonSpans
extends RefCounted

var _text: String
var _at: int = 0


## The span tree of [param text] (its top-level value).
static func scan(text: String) -> Dictionary:
	var scanner := JsonSpans.new()
	scanner._text = text
	return scanner._value()


## The node at [param path] (keys and indices) under [param root], or {} when absent.
static func at(root: Dictionary, path: Array) -> Dictionary:
	var node: Dictionary = root
	for step: Variant in path:
		if typeof(step) == TYPE_STRING and node.has("keys") and (node["keys"] as Dictionary).has(step):
			node = node["keys"][step]
		elif typeof(step) == TYPE_INT and node.has("items") and int(step) < (node["items"] as Array).size():
			node = node["items"][step]
		else:
			return {}
	return node


func _value() -> Dictionary:
	_skip_space()
	var start: int = _at
	var c: String = _text[_at]
	if c == "{":
		var keys: Dictionary = {}
		_at += 1
		_skip_space()
		if _text[_at] == "}":
			_at += 1
			return {"s": start, "e": _at, "keys": keys}
		while true:
			_skip_space()
			var key: String = _string()
			_skip_space()
			_at += 1   # :
			keys[key] = _value()
			_skip_space()
			_at += 1   # , or }
			if _text[_at - 1] == "}":
				break
		return {"s": start, "e": _at, "keys": keys}
	if c == "[":
		var items: Array = []
		_at += 1
		_skip_space()
		if _text[_at] == "]":
			_at += 1
			return {"s": start, "e": _at, "items": items}
		while true:
			items.append(_value())
			_skip_space()
			_at += 1   # , or ]
			if _text[_at - 1] == "]":
				break
		return {"s": start, "e": _at, "items": items}
	if c == "\"":
		_string()
		return {"s": start, "e": _at}
	while _at < _text.length() and not ",}] \t\r\n".contains(_text[_at]):
		_at += 1
	return {"s": start, "e": _at}


## Reads a string at the cursor and returns its (unescaped) text.
func _string() -> String:
	var start: int = _at
	_at += 1
	while _text[_at] != "\"":
		_at += 2 if _text[_at] == "\\" else 1
	_at += 1
	return str(JSON.parse_string(_text.substr(start, _at - start)))


func _skip_space() -> void:
	while _at < _text.length() and " \t\r\n".contains(_text[_at]):
		_at += 1
