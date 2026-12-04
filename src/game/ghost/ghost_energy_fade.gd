## How solid the ghost looks for his energy (user decision 2026-12-04; Demo Specification §8.10):
## the less energy, the more transparent. A multiplier on his body and halo opacity, applied on
## top of the rig's own "look" opacity and glow. Numbers from [code]ghost.json[/code]
## [code]energy_opacity[/code]: [code]min_alpha[/code] at 0 energy, 1 at full, and
## [code]exponent[/code] shaping the curve in between (1: linear; above 1 he fades sooner).
##
## [codeblock]
## var fade := GhostEnergyFade.new(JsonData.read(GhostEnergyFade.GHOST_PATH))
## var a: float = fade.alpha(GhostEnergyFade.fraction_of(energy))
## [/codeblock]
class_name GhostEnergyFade
extends RefCounted

const GHOST_PATH: String = "res://assets/data/ghost/ghost.json"

## The multiplier at 0 energy (1 without config: no fading).
var min_alpha: float = 1.0
## Shape of the curve from empty to full.
var exponent: float = 1.0


func _init(ghost_config: Dictionary) -> void:
	var cfg: Dictionary = ghost_config.get("energy_opacity", {})
	min_alpha = clampf(float(cfg.get("min_alpha", 1.0)), 0.0, 1.0)
	exponent = maxf(float(cfg.get("exponent", 1.0)), 0.01)


## The opacity multiplier for [param fraction] of full energy (clamped to 0..1): min_alpha..1,
## never decreasing as energy rises.
func alpha(fraction: float) -> float:
	return lerpf(min_alpha, 1.0, pow(clampf(fraction, 0.0, 1.0), exponent))


## [param energy]'s share of its maximum; 1 (full) without energy or with no maximum.
static func fraction_of(energy: GhostEnergy) -> float:
	if energy == null or energy.max_value() <= 0.0:
		return 1.0
	return energy.value / energy.max_value()
