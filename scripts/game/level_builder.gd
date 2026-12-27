class_name LevelBuilder extends RefCounted
## Turns the text layout into stations, collision and spawn points.


static func build(session: GameSession) -> void:
	var level: LevelConfig = session.level
	var size: Vector2i = level.size()
	for row: int in size.y:
		for col: int in size.x:
			var c: String = level.layout[row][col]
			var tile := Vector2i(col, row)
			var pos: Vector3 = level.tile_position(col, row)
			if "1234".contains(c):
				session.spawns[int(c) - 1] = pos
			if c == "~":
				session.wet_tiles[tile] = true
			if LevelValidator.is_floor(c):
				continue
			_add_wall(session, pos, Vector3(1, 2, 1))
			if c == LevelValidator.WATER_CHAR:
				continue
			if c == "#":
				var block: Node3D = Visuals.station(c)
				block.position = pos
				session.add_child(block)
				continue
			var station: Station = _make_station(c)
			station.position = pos
			station.setup(session, c, tile)
			station.model.rotation.y = _facing(level, tile)
			session.add_child(station)
			session.stations.append(station)
			session.station_grid[tile] = station
	if String(level.hazard.get("id", "")) == "boat":
		_add_boats(session)
	# Invisible walls around the map.
	var w: float = size.x
	var h: float = size.y
	_add_wall(session, Vector3(0, 0, -h / 2.0 - 0.5), Vector3(w + 2, 2, 1))
	_add_wall(session, Vector3(0, 0, h / 2.0 + 0.5), Vector3(w + 2, 2, 1))
	_add_wall(session, Vector3(-w / 2.0 - 0.5, 0, 0), Vector3(1, 2, h))
	_add_wall(session, Vector3(w / 2.0 + 0.5, 0, 0), Vector3(1, 2, h))


## One boat per row, starting on opposite banks.
static func _add_boats(session: GameSession) -> void:
	var rows: Array = session.level.hazard.rows
	for i: int in rows.size():
		var row: int = int(rows[i])
		var line: String = session.level.layout[row]
		var boat := BoatStation.new()
		boat.setup_boat(session, Vector2i(line.find(LevelValidator.WATER_CHAR), row),
				Vector2i(line.rfind(LevelValidator.WATER_CHAR), row), i % 2, session.level.hazard)
		session.add_child(boat)
		session.stations.append(boat)
		session.station_grid[boat.tile] = boat


## Stations on the side walls turn toward the kitchen.
static func _facing(level: LevelConfig, tile: Vector2i) -> float:
	if tile.y > 0 and tile.y < level.size().y - 1:
		if tile.x == 0:
			return PI / 2.0
		if tile.x == level.size().x - 1:
			return -PI / 2.0
	return 0.0


static func _add_wall(session: GameSession, pos: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = pos + Vector3(0, size.y / 2.0, 0)
	session.walls.add_child(col)


static func _make_station(c: String) -> Station:
	if GameData.HEATERS.has(c):
		var heater := HeaterStation.new()
		heater.kind = GameData.HEATERS[c]
		return heater
	if GameData.STOCKS.has(c):
		var stock := StockStation.new()
		stock.liquid = GameData.STOCKS[c]
		return stock
	var prep: Variant = GameData.PREPS.find_key(c)
	if prep != null:
		var board := BoardStation.new()
		board.kind = prep
		return board
	match c:
		"T":
			return CounterStation.new()
		"K":
			return PhinStation.new()
		"R":
			return RollStation.new()
		"B", "D", "L":
			return StackStation.new()
		"V":
			return ServeStation.new()
		"U":
			return ReturnStation.new()
		"W":
			return SinkStation.new()
		"X":
			return TrashStation.new()
		"M":
			return StandStation.new()
	return CrateStation.new()
