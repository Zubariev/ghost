// Night lights for tinted rooms — Ghost vs. Humans (written by Claude for the project, 2026-11-29,
// sprint 003, S3-A1). Purpose: rooms not yet in the storybook grade (the front yard) are darkened at
// night by a whole-room tint (CanvasModulate). This pass brings their painted lights back: where
// the screen, un-tinted, still shows a light mask's colour (a lit window, a lantern), the pixel
// returns to that warm colour; anything in front of the light (leaves, the ghost) does not match
// and stays tinted. Storybook rooms do the same inside post_art_room_grade.gdshader.
// Target: Godot 4.7, Forward+ (also Mobile/Compatibility), PC at 1280x720.
// Budget: one screen-texture sample and two mask samples per fragment; a full-screen ColorRect in
// the grade's CanvasLayer, shown only while a room with lights is tinted for the night.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

group_uniforms night_lights;
/** Lit parts of a painting (rgb: their colour, a: how lit), placed by lights_a_rect. */
uniform sampler2D lights_a : filter_linear, repeat_disable;
/** Where lights_a lies on screen: x, y, width, height in screen UV (0 size: unused). */
uniform vec4 lights_a_rect = vec4(0.0);
uniform sampler2D lights_b : filter_linear, repeat_disable;
uniform vec4 lights_b_rect = vec4(0.0);
/** 0..1: how much the lights come back (the night amount). */
uniform float lights_amount : hint_range(0.0, 1.0) = 0.0;
/** The room tint now on screen (CanvasModulate colour), to undo before matching. */
uniform vec3 tint : source_color = vec3(1.0);
group_uniforms;

// How close (rgb distance) the un-tinted pixel must be to the mask's colour, and how bright a
// returned light is drawn.
const float LIGHT_MATCH_FULL = 0.08;
const float LIGHT_MATCH_NONE = 0.22;
const float LIGHT_GAIN = 1.08;
// The darkest tint channel divided by, so a near-black tint cannot blow up the colour.
const float TINT_MIN = 0.05;

// How much of the light mask at [rect] covers this screen point and still matches colour [c].
float light_at(sampler2D mask, vec4 rect, vec2 uv, vec3 c) {
	vec2 local = (uv - rect.xy) / max(rect.zw, vec2(1e-5));
	float inside = step(0.0, local.x) * step(local.x, 1.0) * step(0.0, local.y) * step(local.y, 1.0) * step(1e-5, rect.z);
	vec4 m = texture(mask, clamp(local, vec2(0.0), vec2(1.0)));
	float match = 1.0 - smoothstep(LIGHT_MATCH_FULL, LIGHT_MATCH_NONE, distance(c, m.rgb));
	return inside * m.a * match;
}

void fragment() {
	vec3 shown = texture(screen_tex, SCREEN_UV).rgb;
	vec3 base = clamp(shown / max(tint, vec3(TINT_MIN)), 0.0, 1.0);
	float lit = max(light_at(lights_a, lights_a_rect, SCREEN_UV, base), light_at(lights_b, lights_b_rect, SCREEN_UV, base));
	COLOR = vec4(mix(shown, base * LIGHT_GAIN, lit * lights_amount), 1.0);
}
