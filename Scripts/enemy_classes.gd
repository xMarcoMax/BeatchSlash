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
#flying kiss starts at attack_frame, one "x:y" pixel offset from the enemy origin per direction in DIRECTIONS order; a burst class can
#list N blocks of 8, heart i using block i),
#hair_variants and costume_variants (EnemyPalette names a class with its own sprites can take besides its own colours, comma-separated),
#puff_scale (size of the dust puff over the fallen body; empty = 1), min_group (how many enemies of the class are born together:
#a class with 2 never appears alone, see `pick`), boss (1 = a boss: never drawn by `pick`, see `pick_boss`; she is the Caposquadra),
#attack_intro_anim (group played once when she starts attacking, before the attack loop; empty = none), attack_anim (animation group of the attack; empty = "flirt") and attack_frames (frames of that group where one heart flies, comma-separated;
#empty = no burst), dead_kiss_frame (frame of `dead_<dir>` where her last, harmless kiss flies at the target; empty or -1 = none),
#dead_kiss_from (8 "x:y" offsets like kiss_from: her hand in that frame) and dead_linger (seconds she lies on the sand before the puff;
#empty or 0 = the default of enemy.gd), lose_anim (animation group of the game-over scene when she is not the one who kisses the boyfriend; empty = "sad") and
#lose_hold_anim (a looping group that replaces it once lose_anim, which does not loop, has finished; empty = none), lose_wait_anim (a looping group
#she plays from the start of the game-over scene, while the boyfriend kisses the winner; lose_anim starts when his kiss starts; empty = idle until
#the couple leaves, then lose_anim), win_react_anim (group she plays
#when the boyfriend's heart reaches her in the game-over scene; empty = "blush"), win_kiss_anim (group of her kiss, which she gives after walking up to him: empty = the
#classic scene where he walks up to her) and win_walk_anim (group she walks out with, holding his hand; empty = "walk"), win_ready_anim (the standing pose she turns on the spot with, hand in hand, between
#the kiss and the walk; empty = none), win_take_anim (group, played once, in which she takes his hand and lifts it before the walk; empty = none), aura_speed, aura_damage and aura_rate (multipliers of walking speed, attack damage and attack rate that this class gets while a boss
#is alive; 1 = none) ability_percent_mult (share of the percentage damage of the abilities that hurts her; 1 = all) and shield_mult (shield she is born with, as a multiple of her health; 0 = none: damage takes the shield first, which does not regenerate).

const CATALOG_PATH = "res://Files/enemy_classes.csv"
const BASE_ID = "base"
#Chance that an enemy is of a special class: SPECIAL_CHANCE_FROM at SPECIAL_FROM_WAVE, rising linearly to SPECIAL_CHANCE_TO at SPECIAL_FULL_WAVE, then constant
const SPECIAL_FROM_WAVE = 5
const SPECIAL_FULL_WAVE = 15
const SPECIAL_CHANCE_FROM = 0.3
const SPECIAL_CHANCE_TO = 0.5
const INT_COLUMNS = ["min_wave", "coins", "max_alive", "attack_frame", "min_group", "boss"]
#Order of the per-direction columns (as the sprite sheet rows)
const DIRECTIONS = ["up", "down", "right", "left", "up_right", "up_left", "down_right", "down_left"]
const FLOAT_COLUMNS = ["weight", "speed", "health_mult", "damage_mult", "attack_time", "knockback_mult", "ring_radius", "placeholder_scale", "puff_scale", "aura_speed", "aura_damage", "aura_rate", "ability_percent_mult", "shield_mult", "dead_linger"]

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
#`slots_left` enemies still to be born in the wave, drawn by weight.
#The final wave (Formulas.FINAL_WAVE) never gives the base (not even first): special chance 1, the lifeguard weighs triple
static func pick(wave: int, alive_counts: Dictionary, first_of_wave: bool, slots_left := 999) -> Dictionary:
	var final_wave: bool = wave == Formulas.FINAL_WAVE
	if not final_wave and (first_of_wave or randf() >= special_chance(wave)):
		return base()
	var choices = all().filter(func(entry): return entry.id != BASE_ID and entry.boss == 0 and entry.weight > 0.0 and entry.min_wave <= wave \
		and entry.min_group <= slots_left and (entry.max_alive == 0 or alive_counts.get(entry.id, 0) < entry.max_alive))
	if choices.is_empty():
		return base()
	var total = 0.0
	for entry in choices:
		total += _weight(entry, final_wave)
	var roll = randf() * total
	for entry in choices:
		roll -= _weight(entry, final_wave)
		if roll < 0.0:
			return entry
	return choices.back()

#Draw weight; in the final wave the lifeguard rows (ids starting with LIFEGUARD_ID, if the catalog has them) weigh triple
const LIFEGUARD_ID = "lifeguard"
const LIFEGUARD_WEIGHT_MULT = 3.0

static func _weight(entry: Dictionary, final_wave: bool) -> float:
	return entry.weight * (LIFEGUARD_WEIGHT_MULT if final_wave and entry.id.begins_with(LIFEGUARD_ID) else 1.0)

#A boss every BOSS_EVERY waves from the first one; from DOUBLE_BOSS_FROM on the wave has two, each of a random type (two of the same or one each)
const BOSS_EVERY = 5
const DOUBLE_BOSS_FROM = 20

static func boss_count(wave: int) -> int:
	if wave < BOSS_EVERY or wave % BOSS_EVERY != 0:
		return 0
	return 2 if wave >= DOUBLE_BOSS_FROM else 1

#A boss class chosen at random: her way of attacking (close or from her ring) is decided here, when she is born
static func pick_boss(wave: int) -> Dictionary:
	var choices = all().filter(func(entry): return entry.boss > 0 and entry.min_wave <= wave)
	if choices.is_empty():
		return base()
	return choices[randi() % choices.size()]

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
			elif key == "attack_anim":
				row[key] = value if value != "" else "flirt"
			elif key == "lose_anim":
				row[key] = value if value != "" else "sad"
			elif key == "win_react_anim":
				row[key] = value if value != "" else "blush"
			elif key == "attack_frames":
				row[key] = Array(value.split(",", false)).map(func(n): return n.strip_edges().to_int())
			elif key == "placeholder_tint":
				row[key] = Color(value) if value != "" else Color.WHITE
			elif key == "dead_kiss_frame":
				row[key] = value.to_int() if value != "" else -1
			elif key == "kiss_from" or key == "dead_kiss_from":
				row[key] = Array(value.split(" ", false)).map(func(pair): return Vector2(pair.get_slice(":", 0).to_float(), pair.get_slice(":", 1).to_float()))
			elif key.ends_with("_variants"):
				row[key] = Array(value.split(",", false)).map(func(name): return name.strip_edges())
			elif key.ends_with("_tones"):
				row[key] = Array(value.split(",", false)).map(func(hex): return Color(hex.strip_edges()))
			else:
				row[key] = value
		rows.append(row)
	return rows

