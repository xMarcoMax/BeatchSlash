extends Node

# Android e iOS, tablet compresi; falso su Windows, Linux e macOS anche con schermo touch
var is_mobile := OS.has_feature("mobile")

var is_in_purchase
var purchase_just_closed
# Scenetta di game over in corso: il gioco è fermo e i personaggi li muove GameOverSequence (lo azzera il livello in _ready)
var game_over_sequence := false
# Scenetta introduttiva in corso: il livello è fermo e i personaggi li muove IntroSequence
var intro_sequence := false
# La prossima scena livello deve avviare la scenetta introduttiva (solo Nuova partita)
var play_intro := false
var whistle_left := 0.0

const LANGUAGE_SETTINGS := "user://language.cfg"
var language_preference := "auto"

func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(LANGUAGE_SETTINGS) == OK:
		language_preference = config.get_value("language", "preference", "auto")
	set_language(language_preference, false)

func set_language(preference: String, persist := true) -> void:
	if preference not in ["auto", "it", "en"]:
		preference = "auto"
	language_preference = preference
	var locale := OS.get_locale_language() if preference == "auto" else preference
	TranslationServer.set_locale(locale if locale in ["it", "en"] else "en")
	if persist:
		var config := ConfigFile.new()
		config.set_value("language", "preference", preference)
		config.save(LANGUAGE_SETTINGS)

# Valuta della partita in corso: la accumula il livello e la spendono gli acquisti
var currency := 0:
	set(value):
		currency = value
		SignalManager.currency_changed.emit(value)
