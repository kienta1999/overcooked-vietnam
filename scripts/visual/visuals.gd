class_name Visuals extends RefCounted
## The only door through which game code gets models, icons and effects.


static func item(key: String) -> Node3D:
	return FoodVisuals.item(key)


static func dish(vessel: String, parts: Array[String], dirty: bool) -> Node3D:
	return FoodVisuals.dish(vessel, parts, dirty)


static func station(code: String) -> Node3D:
	return StationVisuals.make(code)


static func character(index: int) -> CharacterVisual:
	return CharacterVisual.new(index)


## &"train", &"scooter" (variant 0..3) or &"boat" (has a Top marker). Front +Z, origin on the floor.
static func hazard(kind: StringName, variant: int = 0) -> Node3D:
	return HazardVisuals.make(kind, variant)


## Preview of a throw in the player's colour: show_path(from, to, kind) and hide_path().
static func throw_marker(color: Color) -> Node3D:
	return ThrowMarker.new(color)


## Fire on a station, to stand at its Top marker: set_strength(0..1), eased inside.
static func fire() -> Node3D:
	return FireVisual.new()


## The fire extinguisher, about 0.55 m high, origin at its foot, nozzle towards +Z.
static func extinguisher() -> Node3D:
	return ArtLib.model("stations/extinguisher")


## Foam along +Z from hand height, to stand at the cook's feet: set_active(on).
static func spray() -> Node3D:
	return SprayVisual.new()


static func environment(level: LevelConfig) -> Node3D:
	return EnvironmentVisuals.make(level)


static func icon(recipe_id: String) -> Texture2D:
	return FoodVisuals.icon(recipe_id)


static func part_icon(key: String) -> Texture2D:
	return FoodVisuals.part_icon(key)


static func fx(fx_name: StringName, parent: Node3D, at: Vector3) -> void:
	FxVisuals.play(fx_name, parent, at)
