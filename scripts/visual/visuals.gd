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


static func environment(level: LevelConfig) -> Node3D:
	return EnvironmentVisuals.make(level)


static func icon(recipe_id: String) -> Texture2D:
	return FoodVisuals.icon(recipe_id)


static func part_icon(key: String) -> Texture2D:
	return FoodVisuals.part_icon(key)


static func fx(fx_name: StringName, parent: Node3D, at: Vector3) -> void:
	FxVisuals.play(fx_name, parent, at)
