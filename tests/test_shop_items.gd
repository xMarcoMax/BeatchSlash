@tool
extends "res://addons/godot_ai/testing/test_suite.gd"

# Regole del negozio su Item: prezzo crescente, sblocco per ondata, "every" e "cooldown".

func suite_name() -> String:
	return "shop_items"


# Item non è @tool: nell'editor lo script è un segnaposto. Eseguire con Godot da riga di comando (vedi Docs/GODOT.md, sezione 25).
func _in_editor() -> bool:
	if Engine.is_editor_hint():
		skip("Item non è @tool: eseguire il test a runtime")
		return true
	return false


func _item(price: int, max_purchases := 0, min_wave := 0, every := 0, cooldown := 0, per_waves := 0) -> Item:
	var item: Item = load("res://Objects/Items/item.tscn").instantiate()
	item.init_nodes()
	item.setup({"name": "t", "description": "d", "price": price, "max_purchases": max_purchases,
		"min_wave": min_wave, "every": every, "cooldown": cooldown, "per_waves": per_waves}, null, 1000000)
	return item


func test_unlimited_price_rises_20_percent_every_5_waves() -> void:
	if _in_editor():
		return
	var item := _item(100)
	var expected := {1: 100, 4: 100, 5: 120, 9: 120, 10: 145, 15: 175, 20: 205}
	for wave: int in expected:
		item.wave = wave
		assert_eq(item.price(), expected[wave], "Prezzo all'ondata %d" % wave)
	item.free()


func test_limited_price_rises_15_percent_per_level_not_per_wave() -> void:
	if _in_editor():
		return
	var item := _item(200, 4)
	item.wave = 30
	var expected := [200, 230, 265, 305]
	for level in expected.size():
		item.purchases = level
		assert_eq(item.price(), expected[level], "Prezzo del livello %d" % (level + 1))
	item.free()


func test_bought_item_waits_for_its_advanced_version() -> void:
	if _in_editor():
		return
	var item := _item(100, 1)
	item.successor_wave = 4
	item.purchases = 1
	item.wave = 3
	assert_false(item.can_buy(1000000), "Già comprata")
	assert_eq(item.block_text(1000000), "Versione avanzata disponibile dopo l'ondata 4")
	item.wave = 4
	assert_eq(item.block_text(1000000), "Hai raggiunto il livello massimo", "Dall'ondata 4 la scheda è già stata sostituita")
	item.free()


func test_min_wave_locks_until_the_pause_after_that_wave() -> void:
	if _in_editor():
		return
	var item := _item(100, 2, 4)
	item.wave = 3
	assert_false(item.can_buy(1000000), "Prima dell'ondata di sblocco non si compra")
	assert_false(item.unlocked(), "Prima dell'ondata di sblocco la scheda è nascosta")
	assert_eq(item.lock_text(), "Acquistabile dopo l'ondata 4")
	item.wave = 4
	assert_true(item.unlocked(), "Nella pausa dopo l'ondata di sblocco la scheda compare")
	assert_true(item.can_buy(1000000), "Nella pausa dopo l'ondata di sblocco si compra")
	assert_eq(item.lock_text(), "")
	item.free()


func test_every_allows_only_multiples_of_n_and_reports_the_wait() -> void:
	if _in_editor():
		return
	var item := _item(100, 0, 5, 5)
	var expected := {5: 0, 6: 4, 9: 1, 10: 0}
	for wave: int in expected:
		item.wave = wave
		assert_eq(item.wait_waves(), expected[wave], "Attesa all'ondata %d" % wave)
		assert_eq(item.can_buy(1000000), expected[wave] == 0)
	item.wave = 9
	assert_eq(item.lock_text(), "Acquistabile tra 1 ondata")
	item.wave = 6
	assert_eq(item.lock_text(), "Acquistabile tra 4 ondate")
	item.free()


func test_cooldown_skips_the_next_pause_then_stays_available() -> void:
	if _in_editor():
		return
	var item := _item(100, 0, 5, 0, 1)
	item.wave = 5
	assert_true(item.can_buy(1000000))
	item.bought_wave = 5
	assert_eq(item.lock_text(), "Acquistabile tra 2 ondate", "Subito dopo l'acquisto")
	item.wave = 6
	assert_false(item.can_buy(1000000), "Nella pausa dopo l'ondata successiva non è acquistabile")
	assert_eq(item.lock_text(), "Acquistabile tra 1 ondata")
	item.wave = 7
	assert_true(item.can_buy(1000000), "Due ondate dopo torna acquistabile")
	item.wave = 12
	assert_true(item.can_buy(1000000), "Se non lo si compra resta acquistabile")
	item.free()


func test_catalog_loads_with_the_new_columns() -> void:
	if _in_editor():
		return
	var file := FileAccess.open("res://Files/item_list.csv", FileAccess.READ)
	assert_true(file != null, "Il catalogo deve esistere")
	var header := file.get_csv_line(";")
	assert_eq(header.size(), 21, "Il catalogo ha 21 colonne")
	assert_eq(header.slice(12), PackedStringArray(["min_wave", "every", "cooldown", "per_waves", "group", "early_bonus", "full_from_wave", "requires", "replaces"]))


# Righe del catalogo per id: colonne id, price (8 prima del cambio di colonna: indici letti dall'intestazione)
func _catalog() -> Dictionary:
	var file := FileAccess.open("res://Files/item_list.csv", FileAccess.READ)
	var header := file.get_csv_line(";")
	var rows := {}
	while not file.eof_reached():
		var columns := file.get_csv_line(";")
		if columns.size() < header.size() or columns[0] == "":
			continue
		var row := {}
		for i in header.size():
			row[header[i]] = columns[i]
		rows[columns[0]] = row
	return rows


func test_ability_catalog_and_ranked_shop_items() -> void:
	if _in_editor():
		return
	var definitions := AbilityCatalog.load_definitions()
	var expected := {
		"towel": {"damage_percent": [10, 20, 30], "area_fraction": [1.0 / 3.0, 2.0 / 3.0, 1.0]},
		"sand_burst": {"damage_percent": [10, 20, 30], "projectile_count": [3, 6, 10]},
		"whistle": {"duration": [3, 6, 10]},
		"restore": {"damage_percent": [10, 15, 20]},
	}
	var file := FileAccess.open("res://Files/item_list.csv", FileAccess.READ)
	assert_true(file != null, "Il catalogo del negozio deve esistere")
	if file == null:
		return
	var header := file.get_csv_line(";")
	var counts := {}
	while not file.eof_reached():
		var columns := file.get_csv_line(";")
		if columns.size() < header.size():
			continue
		var id: String = columns[0]
		var effect: String = columns[10]
		assert_false(effect in ["ability_unlock", "ability_upgrade"], "Nessuna vecchia scheda abilità")
		if effect == "ability":
			counts[id] = counts.get(id, 0) + 1
	assert_eq(definitions.size(), expected.size(), "Una definizione per ogni abilità")
	assert_eq(counts.size(), expected.size(), "Una sola scheda per ogni abilità")
	var rows := _catalog()
	for id: String in expected:
		assert_true(definitions.has(id), "Definizione presente: " + id)
		assert_eq(counts.get(id, 0), 1, "Una scheda nel negozio: " + id)
		if not definitions.has(id) or not rows.has(id):
			continue
		var definition: Dictionary = definitions[id]
		var row: Dictionary = rows[id]
		assert_eq(int(row["max_purchases"]), 3, "Tre acquisti: " + id)
		var item := _item(int(row["price"]), 3, 10)
		item.data["effect"] = "ability"
		item.data["ability"] = definition
		item.wave = 10
		for level in range(1, 4):
			item.purchases = level - 1
			item.refresh(1000000)
			var rank: Dictionary = AbilityCatalog.level_at(definition, level)
			for property: String in expected[id]:
				var actual: float = rank[property]
				var wanted: float = expected[id][property][level - 1]
				assert_true(is_equal_approx(actual, wanted), "%s %s livello %d: atteso %s, ottenuto %s" % [id, property, level, wanted, actual])
			assert_true(item.item_description.text.contains(AbilityCatalog.describe(definition, level)), "Descrizione livello %d: %s" % [level, id])
			assert_true(item.can_buy(1000000), "Livello acquistabile: " + id)
			if level == 1:
				assert_eq(item.price(), int(row["price"]), "Prezzo sblocco: " + id)
			elif level == 2:
				assert_eq(item.price(), definition["upgrade_price"], "Prezzo secondo livello: " + id)
		item.purchases = 3
		item.refresh(1000000)
		assert_false(item.can_buy(1000000), "Livello massimo: " + id)
		assert_eq(item.buy_button.text, "Max")
		item.free()
	for id in ["towel", "sand_burst"]:
		if definitions.has(id):
			for level in range(1, 4):
				var damage: int = AbilityCatalog.level_at(definitions[id], level)["damage_percent"]
				assert_true(AbilityCatalog.describe(definitions[id], level).contains("%d%%" % damage),
					"La descrizione indica il danno effettivo: %s livello %d" % [id, level])


func test_rewards_are_three_free_choices_every_5_waves() -> void:
	if _in_editor():
		return
	var rows := _catalog()
	assert_false(rows.has("little_both") or rows.has("medium_both"), "Entrambi è un solo oggetto")
	assert_false(rows.has("large_shield") or rows.has("large_health"), "Niente ripristini al 100% di una sola barra")
	for id in ["large_both", "damage_item", "coin_reward"]:
		var pack: Dictionary = rows[id]
		assert_eq(int(pack["price"]), 0, "Premio gratuito: " + id)
		assert_eq(int(pack["per_waves"]), 5, id)
		assert_eq(int(pack["min_wave"]), 5, id)
		assert_eq(int(pack["every"]), 0, id)
		assert_eq(pack["group"], "reward", "Si sceglie un solo premio per finestra: " + id)
		assert_eq(int(pack["max_purchases"]), 0, id)
	var both: Dictionary = rows["large_both"]
	assert_eq(both["effect"], "restore")
	assert_eq(both["sub_category"], "Both")
	assert_eq(float(both["bonus"]), 1.0, "Ripristina completamente entrambe le barre")
	assert_eq(both["description"], "item_restore_both_full", "La descrizione non contiene percentuali")
	assert_eq(float(both["early_bonus"]), 0.0, "Nessuna quota ridotta nelle prime ondate")
	var bar: Dictionary = rows["damage_item"]
	assert_eq(bar["category"], "Player", "La Barretta riguarda la protagonista")
	assert_eq(bar["effect"], "all_damage")
	assert_eq(float(bar["bonus"]), 0.1, "+10% di danno a entrambe le armi")
	var coins: Dictionary = rows["coin_reward"]
	assert_eq(coins["category"], "Bonus")
	assert_eq(coins["effect"], "coin_bonus")
	assert_eq(float(coins["bonus"]), 0.05, "+5% di monete")
	assert_eq(int(coins["duration"]), 0, "Permanente")


# Una finestra di premi si apre ogni 5 ondate finite: se ne sceglie uno, gli altri aspettano la finestra dopo; la finestra non scelta scade
func test_reward_window_gives_one_pick_and_does_not_accumulate() -> void:
	if _in_editor():
		return
	var pick := _item(0, 0, 5, 0, 0, 5)
	pick.wave = 4
	assert_false(pick.can_buy(0), "Prima dell'ondata 5 non c'è premio")
	assert_eq(pick.lock_text(), "Premio disponibile dopo l'ondata 5")
	pick.wave = 5
	assert_true(pick.can_buy(0), "Dopo l'ondata 5 si può scegliere (gratis)")
	pick.reward_window_picked = 1
	assert_false(pick.can_buy(0), "Un premio è già stato scelto: gli altri aspettano")
	assert_eq(pick.lock_text(), "Premio disponibile tra 5 ondate")
	pick.wave = 9
	assert_eq(pick.lock_text(), "Premio disponibile tra 1 ondata")
	pick.wave = 10
	assert_true(pick.can_buy(0), "Nuova finestra all'ondata 10")
	pick.reward_window_picked = -1
	pick.wave = 15
	assert_true(pick.can_buy(0), "Finestra non scelta: a ondata 15 se ne apre una sola, senza crediti arretrati")
	pick.reward_window_picked = 3
	assert_false(pick.can_buy(0), "Scelto il premio dell'ondata 15 non ne restano altri")
	pick.free()



func test_block_text_explains_why_an_item_cannot_be_bought() -> void:
	if _in_editor():
		return
	var item := _item(100, 1)
	item.wave = 1
	assert_eq(item.block_text(40), "Ti servono ancora 60¢")
	assert_eq(item.block_text(1000), "", "Si può comprare: nessun motivo")
	item.useless = true
	assert_eq(item.block_text(1000), "Moralità e fedeltà sono già al massimo")
	item.useless = false
	item.waves_left = 2
	assert_eq(item.block_text(1000), "Già attivo: ancora 2 ondate")
	item.waves_left = 0
	item.purchases = 1
	assert_eq(item.block_text(1000), "Hai raggiunto il livello massimo")
	item.free()


func test_weapon_items_in_the_catalog() -> void:
	if _in_editor():
		return
	var rows := _catalog()
	var expected := {
		"continuous_fire": ["Throw", "continuous_fire", 6, 250, 1, ""],
		"ball_damage": ["Throw", "ball_damage", 4, 100, 5, ""],
		"throw_speed": ["Throw", "throw_speed", 2, 120, 1, ""],
		"throw_speed_2": ["Throw", "throw_speed", 4, 140, 1, "throw_speed"],
		"melee_unlock": ["Melee", "melee_unlock", 10, 350, 1, ""],
		"melee_damage": ["Melee", "melee_damage", 10, 100, 5, "melee_unlock"],
		"melee_speed": ["Melee", "melee_speed", 10, 120, 1, "melee_unlock"],
		"melee_speed_2": ["Melee", "melee_speed", 15, 140, 1, "melee_speed"],
		"continuous_melee": ["Melee", "continuous_melee", 10, 250, 1, "melee_unlock"],
	}
	for id: String in expected:
		var row: Dictionary = rows[id]
		var want: Array = expected[id]
		assert_eq(row["category"], "Player", id)
		assert_eq(row["sub_category"], want[0], "Riga di " + id)
		assert_eq(row["effect"], want[1], "Effetto di " + id)
		assert_eq(int(row["min_wave"]), want[2], "Ondata di sblocco di " + id)
		assert_eq(int(row["price"]), want[3], "Prezzo di " + id)
		assert_eq(int(row["max_purchases"]), want[4], "Acquisti massimi di " + id)
		assert_eq(row["requires"], want[5], "Oggetto richiesto da " + id)
		assert_eq(row["replaces"], want[5] if id.ends_with("_2") else "", "Scheda sostituita da " + id)
	assert_eq(rows["ball_damage"]["name"], "Sacchetto Umido")
	assert_eq(rows["melee_damage"]["name"], "Racchettone in Carbonio")
	assert_eq(rows["melee_speed"]["name"], "Lezioni di Rovescio")


# Un bonus si compra a ogni livello come una frazione del danno iniziale dell'arma (valori letti dal catalogo e dal Player):
# con 10 e 20 di base nessun arrotondamento perde nulla
func test_damage_bonuses_round_exactly() -> void:
	if _in_editor():
		return
	var rows := _catalog()
	var player_script = load("res://Scripts/player.gd")
	assert_true(player_script != null, "player.gd si compila (servono gli autoload: eseguire a runtime con il livello)")
	if player_script == null:
		return
	var player = player_script.new()
	var ball: int = player.damage
	var melee: int = player.melee_damage
	player.free()
	assert_eq(ball, 10, "Danno iniziale della palla")
	assert_eq(melee, 20, "Danno iniziale del Racchettone")
	for id in ["ball_damage", "melee_damage", "damage_item"]:
		var bonus := float(rows[id]["bonus"])
		for base in [ball, melee]:
			assert_true(is_equal_approx(base * bonus, float(roundi(base * bonus))), "%s su %d dà un intero (%s)" % [id, base, str(base * bonus)])


func test_item_with_an_unmet_requirement_cannot_be_bought() -> void:
	if _in_editor():
		return
	var item := _item(100, 5, 10)
	item.wave = 10
	assert_true(item.can_buy(1000000), "Senza requisiti si compra")
	item.requirement_met = false
	assert_false(item.can_buy(1000000), "Manca l'oggetto richiesto: non si compra")
	item.requirement_met = true
	assert_true(item.can_buy(1000000))
	item.free()


func test_restore_rules() -> void:
	if _in_editor():
		return
	# 25%: basta che la barra non sia piena
	assert_eq(Item.restore_block(0.25, "Health", 100.0, 100.0, 100.0, 95.0), "")
	assert_eq(Item.restore_block(0.25, "Health", 100.0, 100.0, 100.0, 100.0), "La fedeltà è già al massimo")
	# con il massimo a 125 il 25% ripristina 31,25: si compra anche se ne mancano 30
	assert_eq(Item.restore_block(0.25, "Shield", 125.0, 95.0, 100.0, 100.0), "")
	# 50%: non deve ripristinare più di quanto manca (massimo 100: moralità a 50 sì, a 51 no)
	assert_eq(Item.restore_block(0.5, "Shield", 100.0, 50.0, 100.0, 100.0), "")
	assert_eq(Item.restore_block(0.5, "Shield", 100.0, 51.0, 100.0, 100.0), "Ripristinerebbe 50 di moralità, ma ne mancano 49")
	# 100% (premio): basta che la barra non sia piena
	assert_eq(Item.restore_block(1.0, "Shield", 100.0, 0.0, 100.0, 100.0), "")
	assert_eq(Item.restore_block(1.0, "Shield", 100.0, 90.0, 100.0, 100.0), "")
	assert_eq(Item.restore_block(1.0, "Shield", 100.0, 100.0, 100.0, 100.0), "La moralità è già al massimo")
	assert_eq(Item.restore_block(1.0, "Health", 100.0, 100.0, 125.0, 120.0), "")
	assert_eq(Item.restore_block(1.0, "Health", 100.0, 100.0, 125.0, 125.0), "La fedeltà è già al massimo")
	# Entrambi: sempre acquistabile, si blocca solo con le due barre piene (anche al 50%)
	assert_eq(Item.restore_block(0.25, "Both", 100.0, 100.0, 100.0, 95.0), "")
	assert_eq(Item.restore_block(0.25, "Both", 100.0, 100.0, 100.0, 100.0), "Moralità e fedeltà sono già al massimo")
	assert_eq(Item.restore_block(0.5, "Both", 100.0, 40.0, 100.0, 100.0), "")
	assert_eq(Item.restore_block(0.5, "Both", 100.0, 80.0, 100.0, 40.0), "")
	assert_eq(Item.restore_block(0.5, "Both", 100.0, 80.0, 100.0, 70.0), "")
	assert_eq(Item.restore_block(0.5, "Both", 100.0, 99.0, 100.0, 100.0), "")
	assert_eq(Item.restore_block(0.5, "Both", 100.0, 100.0, 100.0, 100.0), "Moralità e fedeltà sono già al massimo")
	# anche Entrambi al 100% si usa comunque, basta che una barra non sia piena
	assert_eq(Item.restore_block(1.0, "Both", 100.0, 100.0, 100.0, 25.0), "")
	assert_eq(Item.restore_block(1.0, "Both", 100.0, 60.0, 100.0, 80.0), "")
	assert_eq(Item.restore_block(1.0, "Both", 100.0, 100.0, 100.0, 99.0), "")
	assert_eq(Item.restore_block(1.0, "Both", 100.0, 100.0, 100.0, 100.0), "Moralità e fedeltà sono già al massimo")


func test_permanent_armor_items_in_catalog() -> void:
	if _in_editor():
		return
	var rows := _catalog()
	for id in ["sunglasses", "love_lock"]:
		assert_true(rows.has(id), "Protezione presente: " + id)
		if not rows.has(id):
			continue
		var row: Dictionary = rows[id]
		assert_eq(row["category"], "Target", id)
		assert_eq(row["sub_category"], "Shield" if id == "sunglasses" else "Health", id)
		assert_eq(row["effect"], "armor", id)
		assert_true(is_equal_approx(float(row["bonus"]), 0.123), id)
		assert_eq(int(row["price"]), 200, id)
		assert_eq(int(row["max_purchases"]), 5, id)
		assert_eq(int(row["min_wave"]), 5, id)
		assert_eq(int(row["duration"]), 0, id)
		var item := _item(int(row["price"]), int(row["max_purchases"]), int(row["min_wave"]))
		item.wave = 5
		for level in 5:
			item.purchases = level
			assert_eq(item.price(), [200, 230, 265, 305, 350][level], "Prezzo di %s al livello %d" % [id, level + 1])
		item.free()
