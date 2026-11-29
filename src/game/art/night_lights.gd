## Hands a room's painted night lights to the screen pass that keeps them lit (sprint 003, S3-A1,
## 2026-11-29): the storybook grade (post_art_room_grade.gdshader) in storybook rooms, or the night-
## lights pass (post_art_night_lights.gdshader) over rooms darkened by the whole-room tint.
## [codeblock]
## var overlay := NightLights.make_overlay(Vector2(1280, 720))   # once, in the grade's CanvasLayer
## NightLights.apply(overlay.material, stage.night_lights(room_id), stage.shown_night(), Vector2(1280, 720))
## [/codeblock]
class_name NightLights
extends RefCounted

const SHADER_PATH: String = "res://assets/shaders/post_art_night_lights.gdshader"
## Light slots in both shaders.
const SLOTS: Array[String] = ["lights_a", "lights_b"]


## The full-screen pass for tinted rooms (hidden until [method apply] finds lights to show).
static func make_overlay(size: Vector2) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = size
	rect.visible = false
	var material := ShaderMaterial.new()
	material.shader = load(SHADER_PATH)
	rect.material = material
	return rect


## Sets [param material]'s light slots from [param lights] ([mask, display rect] pairs, see
## RoomStage.night_lights) and how much they show; unused slots are cleared.
static func apply(material: ShaderMaterial, lights: Array, amount: float, screen: Vector2) -> void:
	material.set_shader_parameter(&"lights_amount", amount if not lights.is_empty() else 0.0)
	for i: int in SLOTS.size():
		var used: bool = i < lights.size()
		material.set_shader_parameter(SLOTS[i], lights[i][0] if used else null)
		material.set_shader_parameter(SLOTS[i] + "_rect", RoomStage.screen_uv_rect(lights[i][1], screen) if used else Vector4.ZERO)


## Shows the tinted-room pass over [param overlay] when the room has lights, is not graded and it is
## (at least partly) night; [param tint] is the room tint now on screen.
static func update_overlay(overlay: ColorRect, lights: Array, graded: bool, night: float, tint: Color) -> void:
	overlay.visible = not graded and not lights.is_empty() and night > 0.0
	if overlay.visible:
		apply(overlay.material, lights, night, overlay.size)
		(overlay.material as ShaderMaterial).set_shader_parameter(&"tint", tint)
