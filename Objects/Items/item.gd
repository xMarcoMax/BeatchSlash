extends PanelContainer

class_name Item

signal purchase_requested(item: Item)

# Prezzo del CSV maggiorato del 15% a ogni passo composto: per gli oggetti con massimo un passo è un livello già
# comprato, per gli altri un multiplo di 5 ondate finite. Il risultato è arrotondato a multipli di 5.
const PRICE_GROWTH := 0.15        # per livello già comprato (oggetti con massimo e potenziamenti delle abilità)
const PRICE_WAVE_GROWTH := 0.20   # ogni PRICE_WAVE_STEP ondate (oggetti acquistabili sempre)
const PRICE_WAVE_STEP := 5
const PRICE_ROUNDING := 5
const GRAYSCALE_SHADER := preload("res://Assets/Shaders/icon_grayscale.gdshader")

# Riga del CSV: id, name, description, bonus, order, category, sub_category, price, max_purchases, effect, duration,
# min_wave, every, cooldown, per_waves, group, early_bonus, full_from_wave, requires, replaces
var data: Dictionary = {}
var purchases := 0
# Impostato dal negozio: l'effetto sarebbe nullo o sprecato ora (barra già piena, ripristino più grande di quanto manca);
# useless_text è il motivo mostrato nel tooltip
var useless := false
var useless_text := ""
# Regole dei ripristini: quelli fino a questa quota del massimo (il più piccolo) bastano a barra non piena; i ripristini al 100%
# si usano con la barra non piena; quelli in mezzo solo se non ripristinano più di quanto manca
const RESTORE_ALWAYS_UP_TO := 0.25
# Premi (colonna group = reward): ogni per_waves ondate finite si apre una finestra in cui se ne sceglie uno solo. Qui l'indice della
# finestra (ondata / per_waves) in cui il giocatore ha già scelto un premio; -1 = nessuna. Lo imposta il negozio. Una finestra non scelta
# scade: non si accumula.
var reward_window_picked := -1
# Ondate che restano a un oggetto temporaneo (colonna duration del CSV); 0 = non attivo
var waves_left := 0
# Ondata appena finita, cioè la pausa in cui si compra; la imposta il negozio
var wave := 0
# Ondata della pausa dell'ultimo acquisto; -1 = mai comprato
var bought_wave := -1
# Falso finché non è stato acquistato l'oggetto indicato nella colonna requires (lo imposta il negozio; la scheda è nascosta)
var requirement_met := true
# Ondata di sblocco della versione avanzata che sostituirà questa scheda (colonna replaces dell'altra); 0 = nessuna. La imposta il negozio
var successor_wave := 0

var item_name: Label
var item_image: TextureRect
var item_description: Label
var buy_button: Button

func init_nodes():
	item_name = get_node("Content/Top/Texts/Name")
	item_image = get_node("Content/Top/Image")
	item_description = get_node("Content/Top/Texts/Description")
	buy_button = get_node("Content/BuyButton")
	buy_button.pressed.connect(func(): purchase_requested.emit(self))

# Quota dal catalogo. Se è previsto un early_bonus, si applica fino alla soglia full_from_wave esclusa.
func effective_bonus() -> float:
	var early: float = data.get("early_bonus", 0.0)
	if early > 0.0 and wave < data.get("full_from_wave", 0):
		return early
	return data["bonus"]

func setup(row: Dictionary, image: Texture2D, currency: int):
	data = row
	item_name.text = row["name"]
	item_image.texture = image
	refresh(currency)

# Sbloccato = finita l'ondata min_wave: solo da allora la scheda compare nel negozio (le attese every/cooldown/per_waves non la nascondono)
func unlocked() -> bool:
	return wave >= data["min_wave"]

# max_purchases = 0 significa acquistabile senza limiti
func is_maxed() -> bool:
	return data["max_purchases"] > 0 and purchases >= data["max_purchases"]

func price() -> int:
	var base_price: float = data["price"]
	var steps: int = purchases if data["max_purchases"] > 0 else floori(wave / float(PRICE_WAVE_STEP))
	if data.get("effect", "") == "ability" and purchases > 0:
		base_price = data["ability"]["upgrade_price"]
		steps = purchases - 1
	var growth := PRICE_GROWTH if (data["max_purchases"] > 0 or (data.get("effect", "") == "ability" and purchases > 0)) else PRICE_WAVE_GROWTH
	var raw := base_price * pow(1.0 + growth, steps)
	return roundi(raw / PRICE_ROUNDING) * PRICE_ROUNDING

# Ondate che mancano per l'attesa data da "every" (acquistabile solo nelle pause dopo un'ondata multipla di N)
# e da "cooldown" (pause saltate dopo ogni acquisto). Lo sblocco "min_wave" è a parte.
func wait_waves() -> int:
	var wait := 0
	var every: int = data["every"]
	if every > 0 and wave % every != 0:
		wait = every - wave % every
	if bought_wave >= 0 and data["cooldown"] > 0:
		wait = maxi(wait, bought_wave + data["cooldown"] + 1 - wave)
	# per_waves: i premi si scelgono una volta per finestra di N ondate finite; scelto uno, gli altri restano bloccati fino alla finestra dopo
	var per_waves: int = data.get("per_waves", 0)
	if per_waves > 0:
		var window := floori(wave / float(per_waves))
		if reward_window_picked == window:
			wait = maxi(wait, (window + 1) * per_waves - wave)
	return wait

# Motivo per cui ora non si può comprare per sblocco o attesa; vuoto se è acquistabile
func lock_text() -> String:
	var reward: bool = data["price"] == 0
	if wave < data["min_wave"]:
		return tr("shop_reward_after" if reward else "shop_buy_after") % data["min_wave"]
	var wait := wait_waves()
	if wait > 0:
		return tr("shop_reward_wait" if reward else "shop_buy_wait") % [wait, tr("common_wave" if wait == 1 else "common_waves")]
	return ""

# Comprata, ma la versione avanzata che prenderà il suo posto non è ancora sbloccata
func _awaiting_successor() -> bool:
	return is_maxed() and wave < successor_wave

# Motivo per cui ora non si può comprare, per il tooltip (stesso ordine di can_buy); vuoto se si può
func block_text(currency: int) -> String:
	if _awaiting_successor():
		return tr("shop_advanced_after") % successor_wave
	if is_maxed():
		return tr("shop_max_level")
	if waves_left > 0:
		return tr("shop_already_active") % [waves_left, tr("common_wave" if waves_left == 1 else "common_waves")]
	var lock := lock_text()
	if lock != "":
		return lock
	if useless:
		if useless_text != "":
			return useless_text
		match data.get("sub_category", ""):
			"Shield":
				return tr("shop_morale_full")
			"Health":
				return tr("shop_loyalty_full")
		return tr("shop_both_full")
	if currency < price():
		return tr("shop_coins_needed") % (price() - currency)
	return ""

func can_buy(currency: int) -> bool:
	return requirement_met and not is_maxed() and not useless and waves_left == 0 and lock_text() == "" and currency >= price()

# Aggiorna descrizione (con il contatore), prezzo, stato del pulsante e tooltip del motivo del blocco
func refresh(currency: int):
	var max_count: int = data["max_purchases"]
	# La descrizione di un oggetto con early_bonus contiene %d%% al posto della percentuale di ripristino
	if data.get("effect", "") == "ability":
		var level := mini(purchases + 1, max_count)
		var ability: Dictionary = data["ability"]
		item_description.text = "L.%d - %s" % [level, AbilityCatalog.describe(ability, level)]
	elif data.get("effect", "") == "perk":
		item_description.text = _perk_description(max_count)
	else:
		var description: String = tr(data["description"])
		item_description.text = description % roundi(effective_bonus() * 100.0) if data.get("early_bonus", 0.0) > 0.0 else description
		if max_count > 0:
			item_description.text += " (%d/%d)" % [purchases, max_count]
	if waves_left > 0:
		buy_button.text = tr("shop_active") % waves_left
	else:
		buy_button.text = "Max" if is_maxed() else ("shop_reward" if data["price"] == 0 else "%d¢" % price())
	buy_button.disabled = not can_buy(currency)
	# Premi e oggetti con attese (Gelato Fondente): se non sono disponibili (non per le sole monete) l'icona è in grigio
	var unavailable: bool = _awaiting_successor() or (data.get("per_waves", 0) > 0 or data.get("cooldown", 0) > 0) and (is_maxed() or waves_left > 0 or useless or lock_text() != "")
	if unavailable and item_image.material == null:
		item_image.material = ShaderMaterial.new()
		item_image.material.shader = GRAYSCALE_SHADER
	elif not unavailable:
		item_image.material = null
	# Solo sul pulsante: sulla scheda intera il motivo del blocco compariva appena il mouse ci passava sopra
	buy_button.tooltip_text = block_text(currency)

# Descrizione di un oggetto con effetto fisso (Perks): i segnaposto %s si riempiono con i valori v1, v2 del livello che si compra
func _perk_description(max_count: int) -> String:
	var description: String = tr(data["description"])
	var placeholders := description.count("%s")
	if placeholders > 0:
		var level := mini(purchases + 1, maxi(Perks.table_levels(data["id"]), 1))
		var values := []
		for column in placeholders:
			values.append(Perks.format(Perks.value(data["id"], column + 1, level)))
		description = description % values
	return description + (" (%d/%d)" % [purchases, max_count] if max_count > 0 else "")

func get_data() -> Dictionary:
	return data


# Motivo per cui un ripristino non si può comprare con le barre così (vuoto se si può). `bonus` è la quota del massimo che ripristina,
# `sub_category` "Shield", "Health" o "Both". Regola di ogni barra: il 25% basta che la barra non sia piena; il 50% non deve
# ripristinare più di quanto manca; il 100% (premio) basta che la barra non sia piena. Entrambi: sempre acquistabile, si blocca solo
# con le due barre entrambe piene.
static func restore_block(bonus: float, sub_category: String, max_shield: float, shield: float, max_hp: float, hp: float) -> String:
	var shield_block := _bar_block(bonus, TranslationServer.translate("shop_morale_lower"), max_shield, shield)
	var hp_block := _bar_block(bonus, TranslationServer.translate("shop_loyalty_lower"), max_hp, hp)
	# Un ripristino doppio (Entrambi) si usa sempre, a meno che le due barre siano entrambe piene.
	if sub_category == "Both":
		var full := max_shield - shield < 0.01 and max_hp - hp < 0.01
		return TranslationServer.translate("shop_both_full") if full else ""
	match sub_category:
		"Shield":
			return shield_block
		"Health":
			return hp_block
	if shield_block == "" or hp_block == "":
		return ""
	if max_shield - shield < 0.01 and max_hp - hp < 0.01:
		return TranslationServer.translate("shop_both_full")
	return TranslationServer.translate("shop_overfill_both")

# Regola di una barra sola (vuoto = il ripristino si può usare)
static func _bar_block(bonus: float, name: String, max_bar: float, bar_now: float) -> String:
	var missing := max_bar - bar_now
	if missing < 0.01:
		return TranslationServer.translate("shop_bar_full") % name
	if bonus > RESTORE_ALWAYS_UP_TO and bonus < 1.0 and max_bar * bonus > missing + 0.01:
		return TranslationServer.translate("shop_overfill_bar") % [roundi(max_bar * bonus), name, roundi(missing)]
	return ""
