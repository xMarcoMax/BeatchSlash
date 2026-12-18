extends Node
# STRUMENTO PERMANENTE PER I PLAYTEST: osserva i segnali e il livello senza toccare il gioco e scrive righe "t=<s> EVENTO chiave=valore"
# su stdout (log del gioco, prefisso [PLAYTEST]) e in append su user://playtest_log.txt, che l'agente legge dopo le prove
# (la tabella per ondata la stampa Tools/playtest/summarize.py).
# Si adatta a ogni test: aggiungere o togliere eventi qui (un handler per segnale, tutto con _log()). Se per un test serve strumentare
# il codice di gioco (un segnale nuovo, una chiamata a PlaytestLog), l'istanza nel codice di gioco si toglie a test finito; questo file resta.
# Eventi: RUN_START, WAVE_START, HIT (con sorgente), KILL, ATTACK, HEALTH, BUY, ABILITY, EXPIRED, WAVE_END + WAVE_SRC, WAVE_ABILITY e
# WAVE_ENEMIES e WAVE_PERF (righe di dettaglio della stessa ondata), GAME_OVER, VICTORY, RUN_PURCHASES, RUN_LEFT. I lanci non hanno una riga: sono contati.
# WAVE_ENEMIES: nate, vive a fine ondata, durata di vita (media/massima) e moralità/fedeltà tolte per classe. WAVE_PERF: tempo di frame (da leggere
# sapendo che nell'editor pesa di più). RUN_START: impronta dei dati di bilanciamento (due partite sono confrontabili solo se coincide).

const LOG_PATH := "user://playtest_log.txt"

var _file: FileAccess
var _level = null          # livello in corso (senza tipo: legge i campi di level.gd)
var _ended := false        # game over già registrato per questa partita
var _t0 := 0.0
var _wave := 0
var _in_wave := false      # tra WAVE_START e WAVE_END (la pausa tra le ondate no)
var _coins := 0
var _last_delta := 0       # ultima variazione delle monete (negativa = acquisto)
var _hp := 0.0
var _shield := 0.0
var _pause_spent := 0
var _pause_t0 := 0.0       # inizio della pausa in corso (fine dell'ondata precedente)
var _shop_s := 0.0         # secondi di negozio aperto nella pausa in corso
var _w := {}               # contatori dell'ondata in corso
var _bought := {}          # acquisti per oggetto nella partita
var _uses := {}            # usi per abilità nella partita
var _seen := {}            # nemiche già viste in questa ondata (id istanza), per sommare la salute iniziale una volta sola
var _last_src := {}        # id istanza della nemica -> sorgente dell'ultimo danno ricevuto (è quella del colpo che la sconfigge)
var _player_node = null
var _melee_on := false
var _melee_progress := 0.0
var _born := {}            # id istanza della nemica -> secondo (dall'inizio della partita) in cui l'abbiamo vista nascere
var _last_att_cls := "?"    # classe dell'ultimo attacco registrato: il calo di moralità/fedeltà che segue è suo


func _ready() -> void:
	if not OS.is_debug_build():   # nelle esportazioni il log non scrive nulla
		set_process(false)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS   # misura anche i secondi di pausa
	_file = FileAccess.open(LOG_PATH, FileAccess.READ_WRITE) if FileAccess.file_exists(LOG_PATH) else FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if _file:
		_file.seek_end()
	get_tree().node_added.connect(_on_node_added)
	SignalManager.defeated.connect(_on_defeated)
	SignalManager.attack_target.connect(_on_attack)
	SignalManager.enemy_damaged.connect(_on_enemy_damaged)
	SignalManager.ability_used.connect(_on_ability)
	SignalManager.update_health_shield.connect(_on_health)
	SignalManager.currency_changed.connect(_on_currency)
	SignalManager.item_target_purchased.connect(_on_purchase)
	SignalManager.item_player_purchased.connect(_on_purchase)
	SignalManager.item_bonus_purchased.connect(_on_purchase)
	SignalManager.item_expired.connect(_on_expired)
	SignalManager.wave_purchase_item.connect(_on_wave_end)
	SignalManager.game_over.connect(_on_game_over)
	SignalManager.victory.connect(_on_victory)
	SignalManager.revived.connect(_on_revived)


func _process(delta: float) -> void:
	if Global.intro_sequence:
		return
	var scene = get_tree().current_scene
	if _level != null and not is_instance_valid(_level):
		_level = null
	if scene != _level:
		if _level != null and not _ended:
			_log("RUN_LEFT wave=%d" % _wave)
		_level = scene if scene != null and scene.has_method("spawn_enemy") and scene.get("target") != null else null
		if _level != null:
			_start_run()
	if _level == null or _ended:
		return
	if _level.wave != _wave:
		_wave_started()
	if _in_wave:
		_track(delta)
	elif Global.is_in_purchase:
		_shop_s += delta


# Un lancio = una palla di sabbia normale che entra nell'albero (quelle della Secchiata sono contate a parte: configure_burst le segna prima)
func _on_node_added(node: Node) -> void:
	if _level == null or _ended or not _in_wave:
		return
	var script: Script = node.get_script()
	if script != null and script.resource_path.ends_with("projectiles.gd"):
		if int(node.get("_burst_damage_percent")) > 0:
			_w["burst_balls"] += 1
		else:
			_w["throws"] += 1


# Tempi dell'ondata (esclusi pausa e negozio), uso delle abilità, picchi di nemiche e colpi della racchetta
func _track(delta: float) -> void:
	if get_tree().paused:
		_w["paused_s"] += delta
		return
	if Global.is_in_purchase or Global.game_over_sequence:
		return
	var alive := 0
	var attackers := 0
	for enemy in get_tree().get_nodes_in_group("enemy"):
		var id: int = enemy.get_instance_id()
		if not _seen.has(id):
			_seen[id] = true
			_w["hp_total"] += enemy.get_max_health()
			_w["spawn_cls"][enemy.enemy_class.id] = _w["spawn_cls"].get(enemy.enemy_class.id, 0) + 1
			_born[id] = _now()
		if enemy.hp > 0:
			alive += 1
			if enemy.is_attacking:
				attackers += 1
	_w["alive_peak"] = maxi(_w["alive_peak"], alive)
	_w["attackers_peak"] = maxi(_w["attackers_peak"], attackers)
	if Global.whistle_left > 0.0:
		_w["whistle_s"] += delta
		_w["whistle_es"] += delta * alive
	# tempo di frame (esclusi pausa, negozio e scenetta, già usciti sopra)
	_w["frames"] += 1
	_w["ft_sum"] += delta
	if delta > _w["ft_max"]:
		_w["ft_max"] = delta
		_w["ft_alive"] = alive
	if delta > 0.02:
		_w["slow"] += 1
	if delta > 0.034:
		_w["very_slow"] += 1
	_w["draws_max"] = maxi(_w["draws_max"], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	_w["nodes_max"] = maxi(_w["nodes_max"], int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	var abilities = _abilities()
	if abilities != null:
		if abilities.fatigue >= abilities.max_fatigue - 0.01:
			_w["full_s"] += delta
		for id in abilities.definitions:
			if abilities.is_ready(id):
				_w["ready"][id] = _w["ready"].get(id, 0.0) + delta
	var player = _player()
	if player != null:
		var swinging: bool = player.is_attacking and player.attack_kind == "melee"
		if swinging and (not _melee_on or player._attack_progress < _melee_progress):
			_w["swings"] += 1
		_melee_on = swinging
		_melee_progress = player._attack_progress


func _player():
	if _player_node == null or not is_instance_valid(_player_node):
		_player_node = get_tree().get_first_node_in_group("player")
	return _player_node


func _abilities():
	var player = _player()
	return player.get_node_or_null("BeachAbilities") if player != null else null


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0 - _t0


func _log(text: String) -> void:
	var line := "t=%07.1f %s" % [_now(), text]
	print("[PLAYTEST] ", line)
	if _file:
		_file.store_line(line)
		_file.flush()


# "a:1,b:2" dei contatori non vuoti, "-" se non ce ne sono
func _kv(counts: Dictionary, format := "%d") -> String:
	var parts := []
	for key in counts:
		parts.append(("%s:" + format) % [key, counts[key]])
	return ",".join(parts) if not parts.is_empty() else "-"


# "classe:media/massima" dei secondi di vita delle nemiche sconfitte, per classe
func _life_text() -> String:
	var parts := []
	for cls in _w["life_cls"]:
		var e: Array = _w["life_cls"][cls]
		parts.append("%s:%.1f/%.1f" % [cls, e[1] / maxf(e[0], 1), e[2]])
	return ",".join(parts) if not parts.is_empty() else "-"


# classi delle nemiche vive adesso, "classe:n"
func _alive_by_class() -> Dictionary:
	var counts := {}
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(enemy) and enemy.hp > 0:
			var cls: String = enemy.enemy_class.id
			counts[cls] = counts.get(cls, 0) + 1
	return counts


# impronta breve dei file di bilanciamento: due partite sono confrontabili solo se coincide
func _data_hash() -> String:
	var files := {"classes": "res://Files/enemy_classes.csv", "items": "res://Files/item_list.csv", "abilities": "res://Files/abilities.csv",
		"levels": "res://Files/ability_levels.csv", "mix": "res://Files/wave_mix.csv", "formulas": "res://Scripts/Autoload/Formulas.gd"}
	var parts := []
	for key in files:
		parts.append("%s:%s" % [key, FileAccess.get_md5(files[key]).substr(0, 6)])
	return ",".join(parts)


func _target():
	return _level.target if _level != null else null


func _state() -> String:
	var b = _target()
	return "morale=%.2f/%d loyalty=%.2f/%d" % [float(b.shield), int(b.max_shield), float(b.hp), int(b.max_hp)]


func _start_run() -> void:
	_t0 = Time.get_ticks_msec() / 1000.0
	_ended = false
	_in_wave = false
	_wave = 0
	_coins = Global.currency
	_pause_spent = 0
	_pause_t0 = 0.0
	_shop_s = 0.0
	_bought.clear()
	_uses.clear()
	_w = {}
	_born.clear()
	_last_att_cls = "?"
	_log("RUN_START date=%s file=%s final_wave=%d data=%s" % [Time.get_datetime_string_from_system(), ProjectSettings.globalize_path(LOG_PATH), Formulas.FINAL_WAVE, _data_hash()])


func _wave_started() -> void:
	_wave = _level.wave
	var b = _target()
	_hp = b.hp
	_shield = b.shield
	_seen.clear()
	_last_src.clear()
	_in_wave = true
	_melee_on = false
	_w = {"coins0": Global.currency, "spent": 0, "t0": _now(), "kills": 0, "first_kill": -1.0, "last_kill": -1.0,
		"attacks": 0, "raw": 0, "morale_lost": 0, "loyalty_lost": 0, "morale_back": 0, "loyalty_back": 0,
		"throws": 0, "burst_balls": 0, "swings": 0, "hits": 0, "dealt": 0, "raw_dealt": 0,
		"src": {}, "kill_src": {}, "kill_cls": {}, "att_cls": {}, "att_raw": {}, "uses": {}, "ready": {},
		"whistle_s": 0.0, "full_s": 0.0, "paused_s": 0.0,
		"hp_total": 0.0, "alive_peak": 0, "attackers_peak": 0,
		"spawn_cls": {}, "life_cls": {}, "morale_cls": {}, "loyalty_cls": {}, "whistle_es": 0.0, "whistle_dmg": 0,
		"frames": 0, "ft_sum": 0.0, "ft_max": 0.0, "ft_alive": 0, "slow": 0, "very_slow": 0, "draws_max": 0, "nodes_max": 0}
	var mult: float = _level.currency_multiplier + Perks.coin_bonus()
	var player = _player()
	var abilities = _abilities()
	var gear := ""
	if player != null:
		gear = " ball_dmg=%d melee_dmg=%d throw_lvl=%d melee_lvl=%d bucket=%d racket=%d" % [
			player.damage, player.melee_damage, player.throw_speed_level, player.melee_speed_level,
			int(player.has_continuous_fire), int(player.has_melee)]
	var skills := ""
	if abilities != null:
		var levels := {}
		for id in abilities._levels:
			levels[id] = abilities._levels[id]
		skills = " fatigue=%d/%d recovery=%.1f skills=%s" % [int(abilities.fatigue), int(abilities.max_fatigue), abilities.recovery, _kv(levels)]
	# Oggetti con effetto fisso (livello per id) e critici messi a segno finora
	skills += " perks=%s crits=%d" % [_kv(Perks.levels), Perks.crit_count]
	_log("WAVE_START wave=%d enemies=%d coins=%d pause_spent=%d pause_s=%.1f shop_s=%.1f coin_mult=%.2f per_kill=%d %s guard_morale=%s guard_loyalty=%s armor_morale=%s armor_loyalty=%s%s%s" % [
		_wave, _level.total_enemies, Global.currency, _pause_spent, _now() - _pause_t0 if _pause_t0 > 0.0 else 0.0, _shop_s, mult,
		roundi(mult * EnemyClasses.base().coins), _state(), str(b.get("guard_shield")), str(b.get("guard_health")), str(b.get("armor_shield")), str(b.get("armor_health")), gear, skills])
	_pause_spent = 0
	_shop_s = 0.0


func _on_defeated(enemy) -> void:
	if _level == null or _ended or _w.is_empty():
		return
	_w["kills"] += 1
	if _w["first_kill"] < 0.0:
		_w["first_kill"] = _now() - _w["t0"]
	_w["last_kill"] = _now() - _w["t0"]
	var source: String = _last_src.get(enemy.get_instance_id(), "?")
	var enemy_class: String = enemy.enemy_class.id
	_w["kill_src"][source] = _w["kill_src"].get(source, 0) + 1
	_w["kill_cls"][enemy_class] = _w["kill_cls"].get(enemy_class, 0) + 1
	if _born.has(enemy.get_instance_id()):
		var life: float = _now() - _born[enemy.get_instance_id()]
		var entry: Array = _w["life_cls"].get(enemy_class, [0, 0.0, 0.0])
		_w["life_cls"][enemy_class] = [entry[0] + 1, entry[1] + life, maxf(entry[2], life)]
	_log_kill.call_deferred(enemy_class, source)  # dopo che il livello ha accreditato le monete


func _log_kill(enemy_class: String, source: String) -> void:
	if _level != null:
		_log("KILL wave=%d n=%d/%d class=%s src=%s coins=%d wave_earned=%d" % [_wave, _w["kills"], _level.total_enemies, enemy_class, source, Global.currency, _level.wave_currency])


# Un colpo a segno = danno a una nemica, con la sorgente (ball, burst, melee, towel). `over` è l'eccesso oltre la salute rimasta.
func _on_enemy_damaged(enemy, amount, source: String) -> void:
	if _level == null or _ended or _w.is_empty():
		return
	var over := mini(maxi(-int(enemy.hp), 0), int(amount))
	var dealt := int(amount) - over
	_last_src[enemy.get_instance_id()] = source
	_w["hits"] += 1
	_w["dealt"] += dealt
	_w["raw_dealt"] += int(amount)
	if Global.whistle_left > 0.0:
		_w["whistle_dmg"] += dealt   # danno a nemiche ferme dal Fischietto
	var entry: Array = _w["src"].get(source, [0, 0, 0])
	_w["src"][source] = [entry[0] + 1, entry[1] + dealt, entry[2] + over]
	_log("HIT wave=%d src=%s dmg=%d over=%d enemy_hp=%d" % [_wave, source, dealt, over, maxi(int(enemy.hp), 0)])


func _on_attack(damage, attacker) -> void:
	if _level == null or _ended or Global.game_over_sequence:
		return
	var enemy_class := "?"
	if attacker != null and is_instance_valid(attacker) and attacker.get("enemy_class") != null:
		enemy_class = attacker.enemy_class.id
	_last_att_cls = enemy_class
	_w["attacks"] += 1
	_w["raw"] += damage
	_w["att_cls"][enemy_class] = _w["att_cls"].get(enemy_class, 0) + 1
	_w["att_raw"][enemy_class] = _w["att_raw"].get(enemy_class, 0) + int(damage)
	_log("ATTACK wave=%d class=%s raw=%s %s" % [_wave, enemy_class, str(damage), _state()])


func _on_ability(id: String, level: int, fatigue_left: float) -> void:
	if _level == null or _ended:
		return
	_uses[id] = _uses.get(id, 0) + 1
	var abilities = _abilities()
	var max_fatigue := int(abilities.max_fatigue) if abilities != null else 0
	var alive := 0
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.hp > 0:
			alive += 1
	if _in_wave:
		_w["uses"][id] = _w["uses"].get(id, 0) + 1
	_log("ABILITY wave=%d phase=%s id=%s level=%d fatigue_left=%d/%d alive=%d n=%d" % [
		_wave, "wave" if _in_wave else "pause", id, level, int(fatigue_left), max_fatigue, alive, _uses[id]])


func _on_health(hp, shield) -> void:
	if _level == null or _ended or _w.is_empty():
		return
	var d_hp = hp - _hp
	var d_sh = shield - _shield
	_hp = hp
	_shield = shield
	if d_sh < 0:
		_w["morale_lost"] += -d_sh
		_w["morale_cls"][_last_att_cls] = _w["morale_cls"].get(_last_att_cls, 0.0) - d_sh
	elif d_sh > 0:
		_w["morale_back"] += d_sh
	if d_hp < 0:
		_w["loyalty_lost"] += -d_hp
		_w["loyalty_cls"][_last_att_cls] = _w["loyalty_cls"].get(_last_att_cls, 0.0) - d_hp
	elif d_hp > 0:
		_w["loyalty_back"] += d_hp
	_log("HEALTH wave=%d d_morale=%.2f d_loyalty=%.2f now %s" % [_wave, d_sh, d_hp, _state()])


func _on_currency(value: int) -> void:
	_last_delta = value - _coins
	_coins = value
	if _last_delta < 0:
		if _in_wave and not _w.is_empty():
			_w["spent"] += -_last_delta
		else:
			_pause_spent += -_last_delta


func _on_purchase(data: Dictionary) -> void:
	if _level == null or _ended:
		return
	var id: String = str(data.get("id", "?"))
	_bought[id] = _bought.get(id, 0) + 1
	# la valuta è già scalata quando parte il segnale: il costo reale è l'ultima variazione
	_log("BUY wave=%d item=%s n=%d cost=%d base_price=%s coins_after=%d %s" % [
		_wave, id, _bought[id], -_last_delta, str(data.get("price", "?")), Global.currency, _state()])


func _on_expired(data: Dictionary) -> void:
	if _level != null and not _ended:
		_log("EXPIRED wave=%d item=%s" % [_wave, str(data.get("id", "?"))])


func _on_wave_end(wave: int) -> void:
	if _level == null or _ended or _w.is_empty() or not _in_wave:
		return
	_in_wave = false
	_pause_t0 = _now()
	var earned: int = _level.wave_currency
	var bonus: int = Global.currency - _w["coins0"] + _w["spent"] - earned
	var duration: float = _now() - _w["t0"]
	var ball: Array = _w["src"].get("ball", [0, 0, 0])
	_log("WAVE_END wave=%d enemies=%d kills=%d duration=%.1f active=%.1f paused=%.1f first_kill=%.1f last_kill=%.1f earned_kills=%d bonus_rate=%.2f clean_rate=%.2f bonus=%d income=%d spent=%d coins_start=%d coins_now=%d coin_mult=%.2f attacks=%d raw_damage=%d morale_lost=%.2f loyalty_lost=%.2f throws=%d ball_hits=%d accuracy=%d%% hits=%d damage_dealt=%d %s" % [
		wave, _level.total_enemies, _w["kills"], duration, duration - _w["paused_s"], _w["paused_s"], _w["first_kill"], _w["last_kill"], earned,
		_level.wave_bonus_rate(), _level.wave_clean_bonus_rate(), bonus, earned + bonus, _w["spent"], _w["coins0"], Global.currency, _level.currency_multiplier,
		_w["attacks"], int(_w["raw"]), _w["morale_lost"], _w["loyalty_lost"],
		_w["throws"], ball[0], roundi(100.0 * ball[0] / maxi(_w["throws"], 1)), _w["hits"], int(_w["dealt"]), _state()])
	var src_text := []
	for source in _w["src"]:
		var entry: Array = _w["src"][source]
		src_text.append("%s:%d/%d/%d" % [source, entry[0], entry[1], entry[2]])
	_log("WAVE_SRC wave=%d burst_balls=%d swings=%d raw_dealt=%d overkill=%d by_src(hits/dmg/over)=%s" % [
		wave, _w["burst_balls"], _w["swings"], _w["raw_dealt"], _w["raw_dealt"] - int(_w["dealt"]),
		",".join(src_text) if not src_text.is_empty() else "-"])
	var abilities = _abilities()
	var ready_s := {}
	for id in _w["ready"]:
		ready_s[id] = snappedf(_w["ready"][id], 0.1)
	var fatigue_now := ""
	if abilities != null:
		fatigue_now = " fatigue=%d/%d" % [int(abilities.fatigue), int(abilities.max_fatigue)]
	_log("WAVE_ABILITY wave=%d uses=%s whistle_s=%.1f whistle_enemy_s=%.1f whistle_dmg=%d full_s=%.1f ready_s=%s%s" % [
		wave, _kv(_w["uses"]), _w["whistle_s"], _w["whistle_es"], _w["whistle_dmg"], _w["full_s"], _kv(ready_s, "%.1f"), fatigue_now])
	_log("WAVE_ENEMIES wave=%d hp_total=%d alive_peak=%d attackers_peak=%d kills_by_class=%s kills_by_src=%s attacks_by_class=%s raw_by_class=%s spawned_by_class=%s alive_end=%s life_by_class=%s morale_by_class=%s loyalty_by_class=%s" % [
		wave, int(_w["hp_total"]), _w["alive_peak"], _w["attackers_peak"], _kv(_w["kill_cls"]), _kv(_w["kill_src"]), _kv(_w["att_cls"]), _kv(_w["att_raw"]),
		_kv(_w["spawn_cls"]), _kv(_alive_by_class()), _life_text(), _kv(_w["morale_cls"], "%.2f"), _kv(_w["loyalty_cls"], "%.2f")])
	var frames: int = maxi(_w["frames"], 1)
	_log("WAVE_PERF wave=%d frames=%d avg_ms=%.1f max_ms=%.1f max_alive=%d slow=%d very_slow=%d draws_max=%d nodes_max=%d" % [
		wave, _w["frames"], 1000.0 * _w["ft_sum"] / frames, 1000.0 * _w["ft_max"], _w["ft_alive"], _w["slow"], _w["very_slow"], _w["draws_max"], _w["nodes_max"]])


func _on_victory() -> void:
	if _level == null or _ended:
		return
	_log("VICTORY wave=%d defeated_total=%d points=%d coins=%d %s" % [_wave, _level.defeated_total, _level.points, Global.currency, _state()])
	_log("RUN_PURCHASES %s" % str(_bought))
	_log("RUN_ABILITY_USES %s" % _kv(_uses))
	_in_wave = false
	_ended = true


func _on_revived() -> void:
	if _level != null and not _ended:
		_log("REVIVE wave=%d %s" % [_wave, _state()])


func _on_game_over(last_attacker) -> void:
	if _level == null or _ended:
		return
	var by := "?"
	if last_attacker != null and is_instance_valid(last_attacker) and last_attacker.get("enemy_class") != null:
		by = last_attacker.enemy_class.id
	_log("GAME_OVER wave=%d kills_wave=%d/%d defeated_total=%d points=%d coins=%d last_attacker=%s alive=%s %s" % [
		_wave, _w.get("kills", 0), _level.total_enemies, _level.defeated_total, _level.points, Global.currency, by, _kv(_alive_by_class()), _state()])
	_log("RUN_PURCHASES %s" % str(_bought))
	_log("RUN_ABILITY_USES %s" % _kv(_uses))
	_in_wave = false
	_ended = true
