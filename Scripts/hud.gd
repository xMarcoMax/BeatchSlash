extends CanvasLayer

# The bands cover the top and bottom of the screen: the play area (and the player) stays between them
@onready var top_band: Panel = $TopBand
@onready var bottom_band: Panel = $BottomBand

@onready var wave_label: Label = %WaveValue

@onready var currency_label: Label = %CurrencyValue

@onready var defeated_label: Label = %DefeatedValue
@onready var record_label: Label = %RemainValue

@onready var health_bar: ProgressBar = %Health
@onready var shield_bar: ProgressBar = %Shield
@onready var health_value: Label = %HealthValue
@onready var shield_value_label: Label = %ShieldValue
@onready var fatigue_bar: ProgressBar = %Fatigue
@onready var fatigue_value: Label = %FatigueValue
@onready var ability_tray: PanelContainer = %AbilityTray
@onready var attack_buttons: HBoxContainer = %AttackButtons
@onready var support_buttons: HBoxContainer = %SupportButtons
@onready var ability_tooltip: PanelContainer = %AbilityTooltip
@onready var ability_title: Label = %Title
@onready var ability_description: Label = %Description

const ABILITY_BUTTON = preload("res://Scripts/ability_button.gd")

var hp_value
var shield_value
var abilities: BeachAbilities
var hovered_ability := ""

func _ready():
	SignalManager.update_health_shield.connect(set_values)
	SignalManager.update_max_health_shield.connect(set_max_values)
	SignalManager.currency_changed.connect(set_currency)

func _process(delta):
	health_bar.value = hp_value
	shield_bar.value = shield_value
	health_value.text = "%d / %d" % [ceili(hp_value), health_bar.max_value]
	shield_value_label.text = "%d / %d" % [ceili(shield_value), shield_bar.max_value]
	if is_instance_valid(abilities):
		fatigue_bar.max_value = abilities.max_fatigue
		fatigue_bar.value = abilities.fatigue
		fatigue_value.text = "%d / %d" % [floori(abilities.fatigue), abilities.max_fatigue]
	if hovered_ability != "":
		if Global.is_in_purchase or Global.game_over_sequence or get_tree().paused:
			ability_tooltip.hide()
		else:
			ability_title.text = "%s - %d Fatica" % [abilities.definitions[hovered_ability]["name"], abilities.definitions[hovered_ability]["cost"]]
			ability_description.text = abilities.describe(hovered_ability)
			ability_tooltip.show()
			var center := ability_tray.global_position.x + ability_tray.size.x * 0.5
			var tooltip_width := ability_tooltip.size.x
			ability_tooltip.position.x = clampf(center - tooltip_width * 0.5, 8.0, get_viewport().get_visible_rect().size.x - tooltip_width - 8.0) - bottom_band.global_position.x
			ability_tooltip.position.y = -ability_tooltip.size.y - 7.0

func bind_abilities(controller: BeachAbilities):
	abilities = controller
	for id in abilities.definitions:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(31, 31)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var group: HBoxContainer = attack_buttons if abilities.definitions[id]["group"] == "attack" else support_buttons
		group.add_child(slot)
		var button = ABILITY_BUTTON.new()
		button.setup(controller, id, abilities.definitions[id])
		slot.add_child(button)
		button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		button.mouse_entered.connect(_show_ability_tooltip.bind(id))
		button.mouse_exited.connect(_hide_ability_tooltip.bind(id))

func _show_ability_tooltip(id: String):
	if abilities.is_owned(id):
		hovered_ability = id

func _hide_ability_tooltip(id: String):
	if hovered_ability == id:
		hovered_ability = ""
		ability_tooltip.hide()

func set_wave(value):
	wave_label.text = str(value)

func set_defeated(value):
	defeated_label.text = str(value)

func set_remain(value):
	record_label.text = str(value)

func set_currency(value):
	currency_label.text = str(value)

func set_max_values(max_health, max_shield):
	health_bar.max_value = max_health
	shield_bar.max_value = max_shield

func set_values(health, shield):
	hp_value = 0 if health < 0 else health
	shield_value = 0 if shield < 0 else shield
	if health_bar.max_value == 1 and shield_bar.max_value == 1:
		health_bar.max_value = hp_value
		shield_bar.max_value = shield_value
