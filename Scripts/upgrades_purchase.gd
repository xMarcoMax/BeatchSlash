extends CanvasLayer

class_name UpgradesPurchase

# Ordine delle righe per tab. Eventuali righe nuove compaiono in fondo.
const ROW_ORDER := {
	"Player": ["Throw", "Melee", "Active", "Fatigue"],
	"Target": ["Shield", "Health"],
	"Bonus": ["Bonus", "Pact"],
	"Reward": ["Rewards"],
}

const ROW_LABELS := {
	"Active": "shop_abilities",
	"Fatigue": "shop_stamina",
	"Throw": "shop_throwing",
	"Melee": "shop_melee",
	"Rewards": "shop_rewards",
	"Shield": "shop_morale",
	"Health": "shop_loyalty",
	"Bonus": "Bonus",
	"Pact": "shop_row_pacts",
}

# Icona a inizio riga, per tab e chiave di riga ("<categoria>/<chiave>"). Le righe senza icona propria usano il segnaposto.
const ROW_ICONS := {
	"Target/Shield": "res://Assets/Icons/shield.png",
	"Target/Health": "res://Assets/Icons/health.png",
	"Player/Throw": "res://Assets/Icons/row_player.png",
	"Player/Melee": "res://Assets/Icons/row_melee.png",
	"Player/Active": "res://Assets/Icons/snapping_towel.png",
	"Player/Fatigue": "res://Assets/Icons/fatigue.png",
	"Reward/Rewards": "res://Assets/Icons/row_rewards.png",
	"Bonus/Bonus": "res://Assets/Icons/row_bonus.png",
	"Bonus/Pact": "res://Assets/Icons/row_pacts.png",
}
const PLACEHOLDER_ROW_ICON := "res://Assets/icon.svg"
const ROW_ICON_SIZE := 52

const ITEM_COLUMNS := 3
# Premi a scelta (gruppo "reward"): hanno un tab tutto per loro (chiave "Reward"), con una sola riga, nell'ordine di REWARD_ORDER (id)
const REWARD_ROW := "Rewards"
const REWARD_ORDER := ["large_both", "damage_item", "coin_reward"]
const REWARD_TAB := 3
# Pallino rosso accanto al nome del tab Premi finché un premio è disponibile
const REWARD_NOTICE_ICON := preload("res://Assets/Icons/reward_notice.png")
@onready var tab_container: TabContainer = %TabContainer
@onready var currency_label: Label = %CurrencyLabel
@onready var row_containers := {
	"Player": %PlayerRows,
	"Target": %TargetRows,
	"Bonus": %BonusRows,
	"Reward": %RewardRows,
}

var item_list: Array = []
var ability_definitions: Dictionary = {}
# Righe e separatori di ogni tab, per nasconderli quando le schede sono ancora bloccate.
var rows_by_tab := {}
# Finestra dei premi (ondata finita / per_waves) in cui il giocatore ha già scelto; -1 = nessuna
var _reward_window := -1
var _reward_note: Label

func _ready():
	SignalManager.wave_purchase_item.connect(_on_wave_finished)
	SignalManager.currency_changed.connect(_on_currency_changed)
	SignalManager.update_health_shield.connect(_on_partner_health_changed)
	load_item_file()
	tab_container.set_tab_title(0, tr("shop_player"))
	populate_tab("Player")
	tab_container.set_tab_title(1, tr("shop_partner"))
	populate_tab("Target")
	tab_container.set_tab_title(2, tr("Bonus"))
	populate_tab("Bonus")
	tab_container.set_tab_title(REWARD_TAB, tr("shop_rewards"))
	populate_tab("Reward")
	_add_reward_note()
	_on_currency_changed(Global.currency)
	_update_visibility()

func populate_tab(type: String):
	# I premi (gruppo "reward", di qualunque categoria) stanno solo nel tab "Reward", in una riga, nell'ordine di REWARD_ORDER
	var items = item_list.filter(func(item: Item):
		var reward: bool = item.data.get("group", "") == "reward"
		return reward if type == "Reward" else (not reward and item.data["category"] == type))
	items.sort_custom(func(a: Item, b: Item): return a.data["order"] < b.data["order"])

	var groups := {}
	for item: Item in items:
		var key: String = item.data["sub_category"]
		if type == "Reward":
			key = REWARD_ROW
		elif type == "Bonus":
			# I patti (sub_category Pact) hanno la loro riga; ogni altro bonus sta in quella dei Bonus
			key = "Pact" if key == "Pact" else "Bonus"
		if not groups.has(key):
			groups[key] = []
		groups[key].append(item)
	if groups.has(REWARD_ROW):
		groups[REWARD_ROW].sort_custom(func(a: Item, b: Item):
			return REWARD_ORDER.find(a.data["id"]) < REWARD_ORDER.find(b.data["id"]))

	var order: Array = ROW_ORDER[type].duplicate()
	for key: String in groups:
		if key not in order:
			order.append(key)
	var parent: VBoxContainer = row_containers[type]
	var rows := []
	rows_by_tab[type] = rows
	for key: String in order:
		if not groups.has(key):
			continue
		var separator: HSeparator = null
		if not rows.is_empty():
			separator = HSeparator.new()
			parent.add_child(separator)
		var row := add_row(parent, key, groups[key], type)
		rows.append({"node": row, "separator": separator, "items": groups[key]})

# Una riga: icona e nome a sinistra, griglia delle schede a destra
func add_row(parent: VBoxContainer, key: String, items: Array, type: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Row_" + key
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	var heading := VBoxContainer.new()
	heading.custom_minimum_size.x = 112
	heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(heading)

	var icon := TextureRect.new()
	icon.name = "RowIcon"
	icon.texture = load(ROW_ICONS.get(type + "/" + key, PLACEHOLDER_ROW_ICON))
	icon.custom_minimum_size = Vector2(ROW_ICON_SIZE, ROW_ICON_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	heading.add_child(icon)

	var label := Label.new()
	label.name = "RowLabel"
	label.text = tr(ROW_LABELS.get(key, key))
	label.theme_type_variation = &"ItemTitleLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_child(label)

	var grid := GridContainer.new()
	grid.name = "Items"
	grid.columns = ITEM_COLUMNS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	row.add_child(grid)

	for item: Item in items:
		item.purchase_requested.connect(_purchase_item)
		grid.add_child(item)
	return row

# Mostra solo le schede sbloccate e con l'oggetto richiesto (colonna requires) già acquistato.
# Righe e tab vuoti si nascondono, lasciando i separatori solo tra righe visibili.
# Se il tab aperto sparisce, si passa al primo visibile.
func _update_visibility():
	for item: Item in item_list:
		item.visible = item.unlocked() and _requirement_met(item)
	# Una scheda avanzata (colonna replaces) prende il posto di quella che sostituisce, appena compare
	for item: Item in item_list:
		if item.visible and item.data.get("replaces", "") != "":
			for old: Item in item_list:
				if old.data["id"] == item.data["replaces"]:
					old.visible = false
	for type: String in rows_by_tab:
		var has_visible_row := false
		for row: Dictionary in rows_by_tab[type]:
			var row_visible: bool = row["items"].any(func(item: Item): return item.visible)
			row["node"].visible = row_visible
			if row["separator"] != null:
				row["separator"].visible = row_visible and has_visible_row
			has_visible_row = has_visible_row or row_visible
		var tab := tab_container.get_tab_idx_from_control(row_containers[type].get_parent().get_parent())
		tab_container.set_tab_hidden(tab, not has_visible_row)
	if tab_container.is_tab_hidden(tab_container.current_tab):
		for tab in tab_container.get_tab_count():
			if not tab_container.is_tab_hidden(tab):
				tab_container.current_tab = tab
				break
	_update_reward_notice()

# Sotto i premi: finché uno è disponibile, l'icona di avviso (cerchio con punto esclamativo) sul tab; dopo la scelta, il testo con le ondate che mancano al prossimo.
# Il tab Premi resta sempre visibile dallo sblocco (ondata 5).
func _update_reward_notice():
	var rewards: Array = item_list.filter(func(item: Item): return item.data.get("group", "") == "reward")
	if rewards.is_empty():
		return
	# Tutti i premi hanno lo stesso sblocco e la stessa finestra: basta guardarne uno
	var lead: Item = rewards[0]
	var open: bool = lead.unlocked() and lead.lock_text() == ""
	tab_container.set_tab_icon(REWARD_TAB, REWARD_NOTICE_ICON if open else null)
	var wait := lead.wait_waves()
	_reward_note.visible = lead.unlocked() and not open
	_reward_note.text = tr("shop_rewards_wait") % [wait, tr("common_wave" if wait == 1 else "common_waves")]

func _add_reward_note():
	_reward_note = Label.new()
	_reward_note.name = "RewardNote"
	_reward_note.theme_type_variation = &"ItemTitleLabel"
	_reward_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reward_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row_containers["Reward"].add_child(_reward_note)

# Una scheda si sblocca proprio con l'ondata finita (min_wave): Sandro lo annuncia. Una scheda nascosta perché manca l'oggetto
# richiesto non conta come novità. Calcolato dai dati, quindi non dipende dall'ordine dei gestori del segnale di fine ondata.
func has_new_items(wave: int) -> bool:
	return item_list.any(func(item: Item): return item.data["min_wave"] == wave and _requirement_met(item))

# Vero se l'oggetto non richiede nulla o almeno uno degli oggetti richiesti (id nella colonna requires, separati da "|") è stato acquistato almeno una volta
func _requirement_met(item: Item) -> bool:
	var required: String = item.data.get("requires", "")
	if required == "":
		return true
	var ids := required.split("|")
	return item_list.any(func(other: Item): return ids.has(other.data["id"]) and other.purchases > 0)

# Fine ondata: ogni oggetto conosce l'ondata appena finita (sblocchi, attese e prezzi dipendono da lei);
# gli oggetti temporanei attivi perdono un'ondata, a zero il loro effetto viene tolto
func _on_wave_finished(wave: int):
	for item: Item in item_list:
		item.wave = wave
		if item.waves_left > 0:
			item.waves_left -= 1
			if item.waves_left == 0:
				SignalManager.item_expired.emit(item.get_data())
	_refresh_items()
	_update_visibility()

func _on_button_pressed():
	Global.is_in_purchase = false
	visible = false

# Valuta cambiata (monete guadagnate o spese): aggiorna il saldo e i pulsanti
func _on_currency_changed(value: int):
	currency_label.text = tr("shop_coins") % value
	_refresh_items()

# Moralità o fedeltà cambiate: un ripristino inutile (barra già piena, o entrambe per i pacchetti) non si può comprare
func _on_partner_health_changed(_hp, _shield):
	_refresh_items()

func _refresh_items():
	for item: Item in item_list:
		item.reward_window_picked = _reward_window
		item.requirement_met = _requirement_met(item)
		item.useless_text = _restore_block(item)
		item.useless = item.useless_text != ""
		item.refresh(Global.currency)

# Perché un ripristino non si può comprare con le barre di ora (vuoto = si può): la regola è in Item.restore_block
func _restore_block(item: Item) -> String:
	if item.data["effect"] != "restore":
		return ""
	var partner = get_tree().get_first_node_in_group("target")
	if partner == null or partner.max_hp == null:
		return ""
	return Item.restore_block(item.effective_bonus(), item.data["sub_category"], partner.max_shield, partner.shield, partner.max_hp, partner.hp)

func _purchase_item(item: Item):
	if not item.can_buy(Global.currency) or not _requirement_met(item):
		return
	var cost := item.price() # prima del conteggio: il prezzo dipende dagli acquisti già fatti
	if item.data.get("group", "") == "reward":
		# Scelto un premio, gli altri si bloccano fino alla finestra dopo (prima del cambio di valuta, che aggiorna le schede)
		_reward_window = floori(item.wave / float(item.data["per_waves"]))
	item.purchases += 1
	item.bought_wave = item.wave
	# Copia con la quota effettiva della pausa corrente
	var data: Dictionary = item.get_data().duplicate()
	data["bonus"] = item.effective_bonus()
	if data["effect"] == "ability":
		data["ability_level"] = item.purchases
	elif data["effect"] == "perk":
		data["item_level"] = item.purchases
		Perks.set_level(data["id"], item.purchases)
	item.waves_left = data["duration"]
	# Il cambio di valuta aggiorna tutte le schede, compreso il contatore di questa
	Global.currency -= cost
	Sfx.play(Sfx.PURCHASE)

	match data["category"]:
		"Player":
			SignalManager.item_player_purchased.emit(data)
		"Target":
			SignalManager.item_target_purchased.emit(data)
		"Bonus":
			SignalManager.item_bonus_purchased.emit(data)
	if data["effect"] == "perk":
		SignalManager.perk_acquired.emit(data["id"], item.purchases)
	# Comprare un oggetto può far comparire i bonus che lo richiedono
	_refresh_items()
	_update_visibility()

func load_item_file():
	var catalog := AbilityCatalog.load_definitions()
	var file = FileAccess.open("res://Files/item_list.csv", FileAccess.READ)
	var item_scene: PackedScene = load("res://Objects/Items/item.tscn")
	file.get_csv_line(";")

	while not file.eof_reached():
		var columns = file.get_csv_line(";")
		if columns.size() < 15 or columns[0] == "":
			continue
		var row := {
			"id": columns[0],
			"name": columns[1],
			"description": columns[2],
			"bonus": float(columns[3]),
			"order": int(columns[4]),
			"category": columns[5],
			"sub_category": columns[6],
			"price": int(columns[8]),
			"max_purchases": int(columns[9]),
			"effect": columns[10],
			"duration": int(columns[11]),
			"min_wave": int(columns[12]),
			"every": int(columns[13]),
			"cooldown": int(columns[14]),
			"per_waves": int(columns[15]) if columns.size() > 15 else 0,
			"group": columns[16] if columns.size() > 16 else "",
			"early_bonus": float(columns[17]) if columns.size() > 17 else 0.0,
			"full_from_wave": int(columns[18]) if columns.size() > 18 else 0,
			"requires": columns[19] if columns.size() > 19 else "",
			"replaces": columns[20] if columns.size() > 20 else "",
		}
		if not row_containers.has(row["category"]):
			push_warning("item_list.csv: categoria sconosciuta '%s' per %s, riga ignorata" % [row["category"], row["id"]])
			continue

		var item_image: Texture2D = get_image(columns[7])
		if row["effect"] == "ability":
			if not catalog.has(row["id"]):
				push_warning("abilities.csv: definizione mancante per %s, scheda ignorata" % row["id"])
				continue
			var definition: Dictionary = catalog[row["id"]]
			definition["name"] = row["name"]
			definition["icon"] = item_image
			row["ability"] = definition
			row["max_purchases"] = definition["levels"].size()
			ability_definitions[row["id"]] = definition
		var item: Item = item_scene.instantiate()
		item.init_nodes()
		item.setup(row, item_image, Global.currency)
		item_list.append(item)
	# Una scheda comprata ma sostituita da una versione avanzata non ancora sbloccata resta in grigio e dice quando arriva
	for item: Item in item_list:
		if item.data.get("replaces", "") != "":
			for old: Item in item_list:
				if old.data["id"] == item.data["replaces"]:
					old.successor_wave = item.data["min_wave"]

# Il CSV indica un file di Assets/Icons/ oppure un percorso res:// completo
func get_image(file: String) -> Texture2D:
	var image = file if file.begins_with("res://") else "res://Assets/Icons/" + file
	var texture = load(image)
	return texture
