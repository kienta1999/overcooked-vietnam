class_name StationArt extends Node3D
## Root of a station model. set_active(true) runs its cooking animation.

var _active: bool = false
var _time: float = 0.0
var _bubbles: Node3D
var _glow: Node3D
var _drip: Node3D
var _water: Node3D
var _steam: CPUParticles3D


func setup(model: Node3D, steam_at: Variant = null, steam_tint: Color = Color.WHITE) -> void:
	_bubbles = ArtLib.find(model, "Bubbles")
	_glow = ArtLib.find(model, "Glow")
	_drip = ArtLib.find(model, "Drip")
	_water = ArtLib.find(model, "Water")
	if steam_at != null:
		_steam = FxVisuals.steam_loop(steam_tint)
		_steam.position = steam_at
		add_child(_steam)
	_apply()


func _ready() -> void:
	_apply()


func set_active(on: bool) -> void:
	if on == _active:
		return
	_active = on
	_apply()


func _apply() -> void:
	set_process(_active)
	if _bubbles != null:
		_bubbles.visible = _active
	if _drip != null:
		_drip.visible = _active
	if _water != null:
		_water.visible = _active
	if _steam != null:
		if is_inside_tree():
			_steam.emitting = _active
	if _glow != null:
		_glow.visible = _active
		_glow.scale = Vector3.ONE


func _process(delta: float) -> void:
	_time += delta
	if _bubbles != null:
		var i: int = 0
		for b: Node in _bubbles.get_children():
			var t: float = fposmod(_time * 1.7 + i * 0.37, 1.0)
			(b as Node3D).scale = Vector3.ONE * (0.25 + sin(t * PI) * 1.05)
			(b as Node3D).position.y = t * 0.03
			i += 1
	if _glow != null:
		var f: float = 1.0 + sin(_time * 17.0) * 0.02 + sin(_time * 7.3) * 0.025
		_glow.scale = Vector3(1.0, f, 1.0)
	if _drip != null:
		var d: float = fposmod(_time * 1.6, 1.0)
		_drip.position.y = 1.31 - d * d * 0.25
		_drip.scale = Vector3.ONE * (0.5 + minf(d * 3.0, 0.5))
