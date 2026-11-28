class_name EnemyClasses
extends RefCounted

#Enemy classes read from Files/enemy_classes.csv (one row per class, `;` separated) and the choice of the class of each new enemy.
#Columns: id, name, min_wave (first wave it can appear), weight (draw weight among the special classes), speed,
#health_mult and damage_mult (applied to the base values of the current wave), attack_time (seconds between attacks), coins,
#knockback_mult (share of the push of a hit), attack ("melee" or "kiss"), ring_radius (distance of its slots from the target),
#max_alive (0 = no limit), placeholder_tint and placeholder_scale (the placeholder icon while the class has no sprites),
#frames (SpriteFrames of the class; empty = the base sprites, or the placeholder with placeholder_scale), attack_frame (flirt frame
#of the key gesture, shown at every attack; -1 = no sync), hair_tones and costume_tones (the three tones painted in the class
#sprite sheet, comma-separated hex; empty = the base atlas tones: they are what EnemyPalette recolours), kiss_from (where the
#flying kiss starts at attack_frame, one "x:y" pixel offset from the enemy origin per direction in DIRECTIONS order),
#hair_variants and costume_variants (EnemyPalette names a class with its own sprites can take besides its own colours, comma-separated),
#puff_scale (size of the dust puff over the fallen body; empty = 1), min_group (how many enemies of the class are born together:
#a class with 2 never appears alone, see `pick`).

const CATALOG_PATH = "res://Files/enemy_classes.csv"
const BASE_ID = "base"
#Chance that an enemy is of a special class: SPECIAL_CHANCE_FROM at SPECIAL_FROM_WAVE, rising linearly to SPECIAL_CHANCE_TO at SPECIAL_FULL_WAVE, then constant
const SPECIAL_FROM_WAVE = 5
const SPECIAL_FULL_WAVE = 15
const SPECIAL_CHANCE_FROM = 0.3
const SPECIAL_CHANCE_TO = 0.5
const INT_COLUMNS = ["min_wave", "coins", "max_alive", "attack_frame", "min_group"]
#Order of the per-direction columns (as the sprite sheet rows)
const DIRECTIONS = ["up", "down", "right", "left", "up_right", "up_left", "down_right", "down_left"]
const FLOAT_COLUMNS = ["weight", "speed", "health_mult", "damage_mult", "attack_time", "knockback_mult", "ring_radius", "placeholder_scale", "puff_scale"]

static var _catalog: Array = []

#Every class, base first, as read from the catalog (cached)
static func all() -> Array:
	if _catalog.is_empty():
		_catalog = _load()
	return _catalog

static func by_id(id: String) -> Dictionary:
	for entry in all():
		if entry.id == id:
			return entry
	push_error("EnemyClasses: classe sconosciuta '%s'" % id)
	return {}

static func base() -> Dictionary:
	return by_id(BASE_ID)

#Colours painted in the class sprite sheet as an EnemyPalette look; empty when the class uses the base atlas
static func atlas_look(entry: Dictionary) -> Dictionary:
	if entry.hair_tones.is_empty() or entry.costume_tones.is_empty():
		return {}
	return {"hair": {"name": entry.id, "tones": entry.hair_tones}, "costume": {"name": entry.id, "tones": entry.costume_tones}}

static func special_chance(wave: int) -> float:
	if wave < SPECIAL_FROM_WAVE:
		return 0.0
	var progress = clampf(float(wave - SPECIAL_FROM_WAVE) / (SPECIAL_FULL_WAVE - SPECIAL_FROM_WAVE), 0.0, 1.0)
	return lerpf(SPECIAL_CHANCE_FROM, SPECIAL_CHANCE_TO, progress)

#Class of the next enemy: `alive_counts` maps a class id to its living enemies. The first enemy of a wave is always the base;
#otherwise, with special_chance(wave), a special class already unlocked, under its max_alive and whose min_group fits in the
#`slots_left` enemies still to be born in the wave, drawn by weight
static func pick(wave: int, alive_counts: Dictionary, first_of_wave: bool, slots_left := 999) -> Dictionary:
	if first_of_wave or randf() >= special_chance(wave):
		return base()
	var choices = all().filter(func(entry): return entry.id != BASE_ID and entry.weight > 0.0 and entry.min_wave <= wave \
		and entry.min_group <= slots_left and (entry.max_alive == 0 or alive_counts.get(entry.id, 0) < entry.max_alive))
	if choices.is_empty():
		return base()
	var total = 0.0
	for entry in choices:
		total += entry.weight
	var roll = randf() * total
	for entry in choices:
		roll -= entry.weight
		if roll < 0.0:
			return entry
	return choices.back()

static func _load() -> Array:
	var file = FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if file == null:
		push_error("EnemyClasses: impossibile aprire %s" % CATALOG_PATH)
		return []
	var header = file.get_csv_line(";")
	header[0] = header[0].trim_prefix(char(0xFEFF))
	var rows = []
	while not file.eof_reached():
		var line = file.get_csv_line(";")
		if line.size() < header.size():
			continue
		var row = {}
		for i in header.size():
			var key: String = header[i]
			var value: String = line[i].strip_edges()
			if key in INT_COLUMNS:
				row[key] = value.to_int()
			elif key in FLOAT_COLUMNS:
				row[key] = value.to_float()
			elif key == "placeholder_tint":
				row[key] = Color(value) if value != "" else Color.WHITE
			elif key == "kiss_from":
				row[key] = Array(value.split(" ", false)).map(func(pair): return Vector2(pair.get_slice(":", 0).to_float(), pair.get_slice(":", 1).to_float()))
			elif key.ends_with("_variants"):
				row[key] = Array(value.split(",", false)).map(func(name): return name.strip_edges())
			elif key.ends_with("_tones"):
				row[key] = Array(value.split(",", false)).map(func(hex): return Color(hex.strip_edges()))
			else:
				row[key] = value
		rows.append(row)
	return rows
