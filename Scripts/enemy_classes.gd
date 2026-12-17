class_name EnemyClasses
extends RefCounted

#Enemy classes read from Files/enemy_classes.csv (one row per class, `;` separated) and the choice of the class of each new enemy.
#Columns: id, name, min_wave (first wave it can appear; also the guard of `wave_counts`), speed,
#health_mult and damage_mult (applied to the base values of the current wave), attack_time (seconds between attacks), coins,
#knockback_mult (share of the push of a hit), attack ("melee" or "kiss"), ring_radius (distance of its slots from the target),
#max_alive (0 = no limit), placeholder_tint and placeholder_scale (the placeholder icon while the class has no sprites),
#frames (SpriteFrames of the class; empty = the base sprites, or the placeholder with placeholder_scale), attack_frame (flirt frame
#of the key gesture, shown at every attack; -1 = no sync), hair_tones and costume_tones (the three tones painted in the class
#sprite sheet, comma-separated hex; empty = the base atlas tones: they are what EnemyPalette recolours), kiss_from (where the
#flying kiss starts at attack_frame, one "x:y" pixel offset from the enemy origin per direction in DIRECTIONS order; a burst class can
#list N blocks of 8, heart i using block i),
#hair_variants and costume_variants (EnemyPalette names a class with its own sprites can take besides its own colours, comma-separated),
#puff_scale (size of the dust puff over the fallen body; empty = 1), boss (1 = a boss: never in the wave mix, see `pick_boss`; she is the Caposquadra),
#attack_intro_anim (group played once when she starts attacking, before the attack loop; empty = none), attack_anim (animation group of the attack; empty = "flirt") and attack_frames (frames of that group where one heart flies, comma-separated;
#empty = no burst), dead_kiss_frame (frame of `dead_<dir>` where her last, harmless kiss flies at the target; empty or -1 = none),
#dead_kiss_from (8 "x:y" offsets like kiss_from: her hand in that frame) and dead_linger (seconds she lies on the sand before the puff;
#empty or 0 = the default of enemy.gd), lose_anim (animation group of the game-over scene when she is not the one who kisses the boyfriend; empty = "sad") and
#lose_hold_anim (a looping group that replaces it once lose_anim, which does not loop, has finished; empty = none), lose_wait_anim (a looping group
#she plays from the start of the game-over scene, while the boyfriend kisses the winner; lose_anim starts when his kiss starts; empty = idle until
#the couple leaves, then lose_anim), lose_dir (fixed direction name, e.g. "up", of lose_anim and lose_hold_anim; empty = she faces the
#boyfriend), win_react_anim (group she plays
#when the boyfriend's heart reaches her in the game-over scene; empty = "blush"), win_kiss_anim (group of her kiss, which she gives after walking up to him: empty = the
#classic scene where he walks up to her) and win_walk_anim (group she walks out with, holding his hand; empty = "walk"), win_ready_anim (the standing pose she turns on the spot with, hand in hand, between
#the kiss and the walk; empty = none), win_take_anim (group, played once, in which she takes his hand and lifts it before the walk; empty = none), aura_speed, aura_damage and aura_rate (multipliers of walking speed, attack damage and attack rate that this class gets while a boss
#is alive; 1 = none) ability_percent_mult (share of the percentage damage of the abilities that hurts her; 1 = all) and shield_mult (shield she is born with, as a multiple of her health; 0 = none: damage takes the shield first, which does not regenerate).

const CATALOG_PATH = "res://Files/enemy_classes.csv"
const BASE_ID = "base"
const INT_COLUMNS = ["min_wave", "coins", "max_alive", "attack_frame", "boss"]
#Order of the per-direction columns (as the sprite sheet rows)
const DIRECTIONS = ["up", "down", "right", "left", "up_right", "up_left", "down_right", "down_left"]
const FLOAT_COLUMNS = ["speed", "health_mult", "damage_mult", "attack_time", "knockback_mult", "ring_radius", "placeholder_scale", "puff_scale", "aura_speed", "aura_damage", "aura_rate", "ability_percent_mult", "shield_mult", "dead_linger"]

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

#Wave mix: Files/wave_mix.csv has one row per wave and one column per class (or family of classes: `lifeguard` covers
#lifeguard_melee and lifeguard_ranged) with its share, in percent, of the wave's enemies that are not bosses; 0 = none of
#that class in that wave. The base class has no column: it takes whatever the others leave.
const MIX_PATH = "res://Files/wave_mix.csv"
#Classes whose count is always rounded up; the others are rounded up too until one of these appears in the mix, then down
const ROUND_UP_IDS = ["surfer", "milf", "lifeguard"]

static var _mix: Dictionary = {}

#Share (percent) of each mix column in the wave; the last row stands for every later wave. Empty when the file is missing
static func mix_shares(wave: int) -> Dictionary:
	if _mix.is_empty():
		_mix = _load_mix()
	if _mix.is_empty():
		return {}
	return _mix[clampi(wave, 1, _mix.size())]

static func _load_mix() -> Dictionary:
	var file = FileAccess.open(MIX_PATH, FileAccess.READ)
	if file == null:
		push_error("EnemyClasses: impossibile aprire %s" % MIX_PATH)
		return {}
	var header = file.get_csv_line(";")
	var rows = {}
	while not file.eof_reached():
		var line = file.get_csv_line(";")
		if line.size() < header.size() or line[0].strip_edges() == "":
			continue
		var shares = {}
		for i in range(1, header.size()):
			shares[header[i].strip_edges()] = line[i].strip_edges().to_float()
		rows[line[0].strip_edges().to_int()] = shares
	return rows

#From this wave on the base never grows; before strong classes appear, it is capped at half the non-boss wave
const BASE_FALLS_FROM_WAVE = 16
const BASE_MAX_FROM_WAVE = 6
const BASE_MAX_SHARE = 0.5
#From this wave on the base is capped at BASE_LATE_MAX, and the cap falls to none at BASE_GONE_FROM_WAVE
const BASE_LATE_FROM_WAVE = 20
const BASE_LATE_MAX = 2
const BASE_GONE_FROM_WAVE = 25

#Enemies of each mix column for a wave of `total` non-boss enemies, as {column: count} (only the columns with some) with the base under
#BASE_ID, given the counts of the previous wave (`previous`, {} for the first). Each share is rounded up for the ROUND_UP_IDS classes, which
#never have fewer enemies than in the previous wave. The other classes round up and never lose enemies until a ROUND_UP_IDS class is in
#the mix; from then on they never gain any and lose one at a time (one class per wave) when their share asks for fewer. A class with no share
#in the wave has none. The base takes the rest, subject to the 50% cap before strong classes appear and, from BASE_FALLS_FROM_WAVE,
#the previous wave's count. Extra enemies go to classes that may grow (by the biggest gap between their share and count). If counts exceed the total, the surplus is taken
#one by one from the class with most enemies above its minimum
static func wave_counts(wave: int, total: int, previous := {}) -> Dictionary:
	var shares = mix_shares(wave)
	var active = []
	for column in shares:
		if shares[column] > 0.0 and not _family(column, wave).is_empty():
			active.append(column)
	var strong_in = active.any(func(column): return column in ROUND_UP_IDS)
	var strong_before = ROUND_UP_IDS.any(func(id): return previous.get(id, 0) > 0)
	var exact = {}
	var counts = {}
	var minimum = {}
	var used = 0
	for column in active:
		exact[column] = snappedf(shares[column] / 100.0 * total, 0.000001)
		var count: int
		if column in ROUND_UP_IDS or not strong_in:
			minimum[column] = previous.get(column, 0)
			count = maxi(ceili(exact[column]), minimum[column])
		else:
			minimum[column] = 0
			count = previous[column] if previous.has(column) else floori(exact[column])
		if count > 0:
			counts[column] = count
			used += count
	if strong_in and strong_before:
		var lose = ""
		for column in counts:
			if column in ROUND_UP_IDS or floori(exact[column]) >= counts[column]:
				continue
			if lose == "" or counts[column] - exact[column] > counts[lose] - exact[lose]:
				lose = column
		if lose != "":
			counts[lose] -= 1
			used -= 1
	while used > total:
		var biggest = ""
		for column in counts:
			if biggest == "" or _above_minimum(counts, minimum, column) >= _above_minimum(counts, minimum, biggest):
				biggest = column
		counts[biggest] -= 1
		used -= 1
	var base_count = total - used
	var base_cap = total
	if wave >= BASE_MAX_FROM_WAVE and not strong_in:
		base_cap = floori(total * BASE_MAX_SHARE)
	if wave >= BASE_FALLS_FROM_WAVE and previous.has(BASE_ID):
		base_cap = mini(base_cap, previous[BASE_ID])
	if wave >= BASE_LATE_FROM_WAVE:
		base_cap = mini(base_cap, ceili(BASE_LATE_MAX * float(BASE_GONE_FROM_WAVE - wave) / (BASE_GONE_FROM_WAVE - BASE_LATE_FROM_WAVE)) if wave < BASE_GONE_FROM_WAVE else 0)
	if base_count > base_cap:
		var may_grow = active.filter(func(column): return column in ROUND_UP_IDS or not strong_in)
		if not may_grow.is_empty():
			for i in base_count - base_cap:
				var gain = may_grow[0]
				for column in may_grow:
					if exact[column] - counts.get(column, 0) > exact[gain] - counts.get(gain, 0):
						gain = column
				counts[gain] = counts.get(gain, 0) + 1
			base_count = base_cap
	counts[BASE_ID] = base_count
	return counts

static func _above_minimum(counts: Dictionary, minimum: Dictionary, column: String) -> int:
	return counts[column] - minimum[column]

#Non-boss classes of a mix column that can already appear in the wave: the class with that id and, for a family, the ones whose id starts with "<column>_"
static func _family(column: String, wave: int) -> Array:
	return all().filter(func(entry): return entry.boss == 0 and entry.min_wave <= wave and (entry.id == column or entry.id.begins_with(column + "_")))

#Draws the class of the next enemy from `counts` (the columns still to be born, see wave_counts) and takes it out of them. Columns with
#every class of the family at its max_alive (`alive_counts` maps a class id to its living enemies) are skipped, as the draw is weighted
#by what is left of each column; with a family the class is random among the ones under their limit. Empty if nobody can be born now.
#`born_share` is the share of the wave already born: a column faster than the base waits for it (see `_release_share`), so the fast
#enemies come last. When only held-back columns are left the wait is dropped, unless a released one is just waiting for its limit
static func draw(counts: Dictionary, alive_counts: Dictionary, wave: int, allow_ranged := true, born_share := 1.0) -> Dictionary:
	var options = {}
	var total = 0
	var melee_remaining := false
	var held_back := false
	var limited := false
	var release := _release_shares(counts, wave)
	for column in counts:
		if counts[column] <= 0:
			continue
		var family := _family(column, wave)
		if family.any(func(entry): return entry.attack == "melee"):
			melee_remaining = true
		if release.get(column, 0.0) > born_share:
			held_back = true
			continue
		var allowed = family.filter(func(entry): return allow_ranged or entry.attack == "melee")
		var open = allowed.filter(func(entry): return entry.max_alive == 0 or alive_counts.get(entry.id, 0) < entry.max_alive)
		if not open.is_empty():
			options[column] = open
			total += counts[column]
		elif not allowed.is_empty():
			limited = true
	if options.is_empty():
		if held_back and not limited:
			return draw(counts, alive_counts, wave, allow_ranged)
		if not allow_ranged and not melee_remaining:
			for column in counts:
				if counts[column] > 0:
					counts[column] -= 1
					return base()
		return {}
	var roll = randi() % total
	for column in options:
		roll -= counts[column]
		if roll < 0:
			counts[column] -= 1
			return options[column][randi() % options[column].size()]
	return {}

#Share of the wave that must be born before the fastest class of the wave may be drawn; a class faster than the base is released
#in proportion to how much faster it is (the base and the slower ones are free from the start)
const FASTEST_RELEASE_SHARE = 0.6

#The base speed is the reference while a class as slow as the base is left; otherwise the slowest left class is, so one is always free
static func _release_shares(counts: Dictionary, wave: int) -> Dictionary:
	var speeds := {}
	var slowest := INF
	for column in counts:
		var family := _family(column, wave)
		if counts[column] > 0 and not family.is_empty():
			speeds[column] = family[0].speed
			slowest = minf(slowest, speeds[column])
	var reference: float = base().speed if slowest <= base().speed else slowest
	var fastest := reference
	for entry in all():
		if entry.boss == 0 and entry.min_wave <= wave:
			fastest = maxf(fastest, entry.speed)
	var shares := {}
	for column in speeds:
		shares[column] = 0.0 if fastest <= reference else FASTEST_RELEASE_SHARE * clampf((speeds[column] - reference) / (fastest - reference), 0.0, 1.0)
	return shares

#A boss every BOSS_EVERY waves from the first one; from DOUBLE_BOSS_FROM on the wave has two, each of a random type (two of the same or one each)
const BOSS_EVERY = 5
const DOUBLE_BOSS_FROM = 20

static func boss_count(wave: int) -> int:
	if wave < BOSS_EVERY or wave % BOSS_EVERY != 0:
		return 0
	return 2 if wave >= DOUBLE_BOSS_FROM else 1

#A boss class chosen at random: her way of attacking (close or from her ring) is decided here, when she is born
static func pick_boss(wave: int, allow_ranged := true) -> Dictionary:
	var choices = all().filter(func(entry): return entry.boss > 0 and entry.min_wave <= wave and (allow_ranged or entry.attack == "melee"))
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

