@tool
class_name Perks
extends RefCounted
## Oggetti del negozio con effetto fisso (colonna `effect` = `perk` di `Files/item_list.csv`): il negozio ne registra il livello
## acquistato con `set_level` e le parti del gioco leggono qui, al momento di usarlo, i valori che li riguardano.
## I valori che cambiano per livello stanno in `Files/item_levels.csv` (`id;level;v1;v2`); quelli degli oggetti a livello unico
## (e dei patti) sono le costanti qui sotto. Lo stato vale per la partita: lo azzera il livello in `_ready`.

const LEVELS_PATH := "res://Files/item_levels.csv"
const COLUMN_COUNT := 4

## Colpi che possono essere critici (non il Telo e non i frammenti)
const CRIT_SOURCES := ["ball", "burst", "melee"]
## Quota minima della salute extra di un critico sulla boss con lo scudo; il massimo è il tetto del livello (v2)
const CRIT_MIN_SHARE := 0.10
const STICKY_SLOW := 0.3
const STICKY_TIME := 3.0
## Sole Rigenerante: secondi senza attacchi prima che la moralità riprenda a salire
const REGEN_DELAY := 5.0
const LOVE_LETTER_SHARE := 0.10
const DEFIBRILLATOR_SHARE := 0.5
const DEFIBRILLATOR_INVULNERABLE := 5.0
## Patti: vantaggio e svantaggio
const GOLD_COINS := 0.20
const GOLD_ENEMY_SPEED := 1.10
const CUSHIONS_MAX := 1.25
const CUSHIONS_ENEMY_DAMAGE := 1.10
const BIB_FATIGUE_MAX := 1.25
const BIB_COOLDOWN := 1.15
const MEGAPHONE_COINS := 0.10
const MEGAPHONE_ENEMIES := 0.10

static var levels := {}
## Critici messi a segno nella partita (per il registro dei playtest)
static var crit_count := 0
static var _table := {}
static var _loaded := false

static func reset() -> void:
	levels.clear()
	crit_count = 0

static func set_level(id: String, level: int) -> void:
	levels[id] = level

static func level(id: String) -> int:
	return int(levels.get(id, 0))

static func has(id: String) -> bool:
	return level(id) > 0

## Quanti livelli ha l'oggetto nella tabella (0 = nessuna riga: oggetto a livello unico con valori nelle costanti)
static func table_levels(id: String) -> int:
	_load()
	return _table.get(id, []).size()

## Valore `column` (1 = v1, 2 = v2) dell'oggetto al livello `at_level` (di default quello posseduto); 0 se non posseduto
static func value(id: String, column := 1, at_level := -1) -> float:
	_load()
	var rows: Array = _table.get(id, [])
	var current := level(id) if at_level < 0 else at_level
	if current <= 0 or rows.is_empty():
		return 0.0
	return rows[mini(current, rows.size()) - 1][column - 1]

static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var file := FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if file == null:
		push_error("Impossibile aprire " + LEVELS_PATH)
		return
	file.get_csv_line(";")
	while not file.eof_reached():
		var columns := file.get_csv_line(";")
		if columns.is_empty() or columns[0].is_empty():
			continue
		if columns.size() != COLUMN_COUNT or int(columns[1]) < 1:
			push_error("Livello di oggetto non valido: " + columns[0])
			continue
		var rows: Array = _table.get_or_add(columns[0], [])
		while rows.size() < int(columns[1]):
			rows.append([0.0, 0.0])
		rows[int(columns[1]) - 1] = [float(columns[2]), float(columns[3])]

## Testo di un valore per la descrizione: intero senza decimali, altrimenti con la virgola in italiano
static func format(number: float) -> String:
	if is_equal_approx(number, roundf(number)):
		return str(roundi(number))
	var text := str(snappedf(number, 0.01))
	return text.replace(".", ",") if TranslationServer.get_locale().begins_with("it") else text

# Cornetto Portafortuna

static func crit_chance() -> float:
	return value("crit_charm") / 100.0

static func roll_crit(source: String) -> bool:
	return source in CRIT_SOURCES and has("crit_charm") and randf() < crit_chance()

## Quota estratta a caso tra il minimo e il tetto del livello
static func crit_health_share() -> float:
	return randf_range(CRIT_MIN_SHARE, maxf(value("crit_charm", 2) / 100.0, CRIT_MIN_SHARE))

# Oggetti del Giocatore

static func aim_chance() -> float:
	return value("aim_glasses") / 100.0

static func shrapnel_chance() -> float:
	return value("sand_shrapnel") / 100.0

static func shrapnel_damage_share() -> float:
	return value("sand_shrapnel", 2) / 100.0

## Quota di Fatica massima restituita da ogni nemica sconfitta
static func snack_share() -> float:
	return value("champion_snack") / 100.0

## Durata delle ricariche delle abilità rispetto a quella base (Borraccia riduce, Pettorale allunga)
static func cooldown_mult() -> float:
	return (1.0 - value("ice_bottle") / 100.0) * (BIB_COOLDOWN if has("marathon_bib") else 1.0)

static func fatigue_max_mult() -> float:
	return BIB_FATIGUE_MAX if has("marathon_bib") else 1.0

# Oggetti del Partner

## Quota del massimo di moralità che torna ogni secondo dopo REGEN_DELAY senza attacchi
static func shield_regen_rate() -> float:
	return value("sun_cream_regen") / 100.0

## Moltiplicatore del danno che il ragazzo subisce, secondo il tipo di attacco della nemica
static func damage_taken_mult(ranged: bool) -> float:
	return 1.0 - value("earplugs" if ranged else "life_ring") / 100.0

static func bars_max_mult() -> float:
	return CUSHIONS_MAX if has("heart_cushions") else 1.0

# Patti

static func coin_bonus() -> float:
	return (GOLD_COINS if has("gold_bar") else 0.0) + (MEGAPHONE_COINS if has("megaphone") else 0.0)

static func enemy_speed_mult() -> float:
	return GOLD_ENEMY_SPEED if has("gold_bar") else 1.0

static func enemy_damage_mult() -> float:
	return CUSHIONS_ENEMY_DAMAGE if has("heart_cushions") else 1.0

## Nemiche in più nell'ondata con il Megafono (almeno una)
static func extra_enemies(total: int) -> int:
	return maxi(1, ceili(total * MEGAPHONE_ENEMIES)) if has("megaphone") else 0
