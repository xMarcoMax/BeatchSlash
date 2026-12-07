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
var cooldown_label: Label

func _ready():
	_add_cooldown_label()
	SignalManager.update_health_shield.connect(set_values)
	SignalManager.update_max_health_shield.connect(set_max_values)
	SignalManager.currency_changed.connect(set_currency)

func _process(delta):
	health_bar.value = hp_value
	shield_bar.value = shield_value
	health_value.text = "%d / %d" % [ceili(hp_value), health_bar.max_value]
	shield_value_label.text = "%d / %d" % [ceili(shield_value), shield_bar.max_value]
	if is_instance_valid(abilities):
		_show_fatigue_ui(abilities)
		fatigue_bar.max_value = abilities.max_fatigue
		fatigue_bar.value = abilities.fatigue
		fatigue_value.text = "%d / %d" % [floori(abilities.fatigue), abilities.max_fatigue]
	if hovered_ability != "":
		if Global.is_in_purchase or Global.game_over_sequence or get_tree().paused:
			ability_tooltip.hide()
		else:
			ability_title.text = tr("skill_cost") % [abilities.slot_number(hovered_ability), tr(abilities.definitions[hovered_ability]["name"]), abilities.level_of(hovered_ability), abilities.fatigue_cost(hovered_ability)]
			ability_description.text = abilities.describe(hovered_ability)
			if hovered_ability == "restore":
				ability_title.text = tr("skill_coin_cost") % [abilities.slot_number(hovered_ability), tr(abilities.definitions[hovered_ability]["name"]), abilities.level_of(hovered_ability), abilities.fatigue_cost(hovered_ability), AbilityCatalog.restore_coin_cost(abilities.level_of(hovered_ability))]
				if abilities.cooldown_left(hovered_ability) > 0.0:
					var paid_cost := String.num(abilities.restore_fatigue_cost(), 1)
					if abilities.restore_paid_wait() > 0.0:
						ability_description.text += "\n" + tr("skill_coin_after") % [ceili(abilities.restore_paid_wait()), abilities.restore_price(), paid_cost]
					else:
						ability_description.text += "\n" + tr("skill_coin_now") % [abilities.restore_price(), paid_cost]
			var left := abilities.cooldown_left(hovered_ability)
			cooldown_label.text = str(ceili(left)) if left > 0.0 else ""
			ability_tooltip.show()
			var center := ability_tray.global_position.x + ability_tray.size.x * 0.5
			var tooltip_width := ability_tooltip.size.x
			ability_tooltip.position.x = clampf(center - tooltip_width * 0.5, 8.0, get_viewport().get_visible_rect().size.x - tooltip_width - 8.0) - bottom_band.global_position.x
			ability_tooltip.position.y = -ability_tooltip.size.y - 7.0

func bind_abilities(controller: BeachAbilities):
	abilities = controller
	controller.cooldown_blocked.connect(_show_cooldown_notice)
	controller.ability_notice.connect(_show_ability_notice)
	_show_fatigue_ui(controller)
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

func _show_cooldown_notice(id: String, seconds: int):
	_show_ability_notice(tr("skill_wait") % [tr(abilities.definitions[id]["name"]), seconds, tr("common_second" if seconds == 1 else "common_seconds")])

func _show_ability_notice(message: String):
	var label := Label.new()
	label.text = message
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)
	bottom_band.add_child(label)
	label.position = fatigue_bar.global_position - bottom_band.global_position + Vector2(0, -30)
	label.modulate.a = 0.0
	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 35.0, 1.8)
	tween.tween_property(label, "modulate:a", 1.0, 0.2)
	tween.tween_property(label, "modulate:a", 0.0, 0.8).set_delay(1.0)
	tween.chain().tween_callback(label.queue_free)

func show_boss_bonus(shield_gain: float, health_gain: float, fatigue_gain: float):
	_boss_bonus_popup(shield_bar, shield_gain)
	_boss_bonus_popup(health_bar, health_gain)
	if fatigue_bar.get_parent().visible:
		_boss_bonus_popup(fatigue_bar, fatigue_gain)

func _boss_bonus_popup(bar: ProgressBar, gain: float):
	var label := Label.new()
	label.text = "Bonus Boss: +%d%%" % roundi(100.0 * gain / bar.max_value)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)
	bottom_band.add_child(label)
	label.size = Vector2(bar.size.x + 60.0, 32.0)
	label.position = bar.global_position - bottom_band.global_position + Vector2(-30.0, -48.0)
	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 36.0, 2.5).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 1.25).set_delay(1.25)
	tween.chain().tween_callback(label.queue_free)

# Fatigue bar and ability beam appear with the first ability bought; before that the bottom band shows only morale and loyalty
func _show_fatigue_ui(controller: BeachAbilities):
	fatigue_bar.get_parent().visible = controller.has_any()
	ability_tray.visible = controller.has_any()

# Seconds left until the hovered ability can be used again, on the right of the tooltip title
func _add_cooldown_label():
	var text: VBoxContainer = ability_title.get_parent()
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(row)
	text.move_child(row, 0)
	text.remove_child(ability_title)
	row.add_child(ability_title)
	ability_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cooldown_label = Label.new()
	cooldown_label.theme_type_variation = ability_title.theme_type_variation
	cooldown_label.add_theme_color_override("font_color", Color(0.72, 0.9, 0.92))
	cooldown_label.add_theme_constant_override("outline_size", 0)
	cooldown_label.add_theme_font_size_override("font_size", 16)
	cooldown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(cooldown_label)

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
