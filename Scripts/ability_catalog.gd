extends RefCounted
class_name AbilityCatalog

const PATH := "res://Files/abilities.csv"
const LEVELS_PATH := "res://Files/ability_levels.csv"
const LEVEL_COUNT := 3

static func load_definitions() -> Dictionary:
	var definitions := {}
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		push_error("Impossibile aprire " + PATH)
		return definitions
	file.get_csv_line(";")
	while not file.eof_reached():
		var columns := file.get_csv_line(";")
		if columns.is_empty() or columns[0].is_empty():
			continue
		if columns.size() != 6 or definitions.has(columns[0]) \
				or columns[1] not in ["attack", "support"] or float(columns[3]) <= 0.0:
			push_error("Definizione di abilità non valida: " + columns[0])
			continue
		definitions[columns[0]] = {
			"group": columns[1],
			"cost": int(columns[2]),
			"cooldown": float(columns[3]),
			"upgrade_price": int(columns[4]),
			"description": columns[5],
			"levels": [null, null, null],
		}

	var levels_file := FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if levels_file == null:
		push_error("Impossibile aprire " + LEVELS_PATH)
		return {}
	levels_file.get_csv_line(";")
	while not levels_file.eof_reached():
		var columns := levels_file.get_csv_line(";")
		if columns.is_empty() or columns[0].is_empty():
			continue
		if columns.size() != 7 or not definitions.has(columns[0]):
			push_error("Livello di abilità non valido: " + columns[0])
			continue
		var level := int(columns[1])
		var levels: Array = definitions[columns[0]]["levels"]
		if level < 1 or level > LEVEL_COUNT or levels[level - 1] != null:
			push_error("Livello di abilità duplicato o fuori intervallo: " + columns[0])
			continue
		levels[level - 1] = {
			"damage_percent": int(columns[2]),
			"projectile_count": int(columns[3]),
			"duration": float(columns[4]),
			"slow_fraction": _fraction(columns[5]),
			"area_fraction": _fraction(columns[6]),
		}

	for id in definitions.keys():
		if definitions[id]["levels"].has(null):
			push_error("Livelli mancanti per l'abilità: " + id)
			definitions.erase(id)
	return definitions

static func _fraction(value: String) -> float:
	var parts := value.split("/")
	if parts.size() == 2 and float(parts[1]) != 0.0:
		return float(parts[0]) / float(parts[1])
	return float(value)

static func level_at(definition: Dictionary, level: int) -> Dictionary:
	var levels: Array = definition["levels"]
	return levels[clampi(level - 1, 0, levels.size() - 1)]

static func fatigue_cost(definition: Dictionary, level: int) -> int:
	return int(definition["cost"]) + 5 * (maxi(level, 1) - 1)

static func restore_coin_cost(level: int) -> int:
	return 50 + 25 * (maxi(level, 1) - 1)

static func slow_percent(level: Dictionary) -> int:
	return floori(level["slow_fraction"] * 100.0)

static func describe(definition: Dictionary, level: int) -> String:
	var values := level_at(definition, level)
	var description: String = TranslationServer.translate(definition["description"])
	return description.replace("{damage}", str(values["damage_percent"])) \
		.replace("{count}", str(values["projectile_count"])) \
		.replace("{duration}", str(int(values["duration"]))) \
		.replace("{slow}", str(slow_percent(values)))
