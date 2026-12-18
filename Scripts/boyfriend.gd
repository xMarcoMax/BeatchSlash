extends CharacterBody2D

#With no morality left, at or below this fraction of max fidelity he stops admiring the girls and shows off his muscles
const FLEX_HP_RATIO = 0.5
#While morality holds he only glances at an attacker now and then, after a random pause in this range (seconds)
const GLANCE_PAUSE = Vector2(2.5, 5.0)
# Idle gestures (stretch, scratch the head, look around) played once at random, REST_PAUSE seconds apart, while nobody is attacking
const REST_GESTURES := ["rest_stretch_down", "rest_scratch_down", "rest_look_down"]
const REST_PAUSE := Vector2(4.0, 9.0)
#With no morality left he turns to the last girl who hit him every this many seconds, so he never stays fixed
const LOOK_REFRESH = 2.0
#Floating numbers use the colors of the HUD bars: blue = morality, red = fidelity
const SHIELD_TEXT_COLOR = Color(0.35, 0.75, 1.0)
const HEALTH_TEXT_COLOR = Color(1.0, 0.35, 0.35)
#Horizontal distance of each number from the centre when a purchase restores both bars
const BOTH_TEXT_SPREAD = 90.0

@export var hp = 100
@export var shield = 100

@onready var area: Area2D = $HitZone
@onready var animations: AnimatedSprite2D = $AnimatedSprite2D
@onready var shape: CollisionShape2D = $CollisionShape2D

var max_hp
var max_shield
#Starting maximums: every "raise maximum" purchase adds a fraction of these, not of the current maximum
var base_max_hp
var base_max_shield
#Maximums before the Cuscini a Cuore multiplier (base plus the shop's "raise maximum" items): the pact multiplies this total
var _raw_max_hp
var _raw_max_shield
#Fraction of incoming damage absorbed by temporary "guard" items, one per bar (0.5 = half the damage)
var guard_shield = 0.0
var guard_health = 0.0
var armor_shield = 0.0
var armor_health = 0.0
#Enemies attacking him right now: those in the hit zone and those flirting from their ring (the influencer); refreshed every frame
var attackers: Array = []
var glance_left = 0.0
var rest_left := randf_range(REST_PAUSE.x, REST_PAUSE.y)
var last_rest := ""
#Last girl whose attack landed, the direction he looks in now (an animation name suffix) and seconds before he picks it again
var last_attacker = null
var look = "down"
#The boss whose attack landed: from then on he looks at her, not at the last girl who hit him, for as long as she is alive
var engaged_boss = null
var look_left = 0.0
#Game over scene: GameOverSequence moves him and picks his animations
var scripted = false
#Defibrillatore da Bagnino: once per game; afterwards he cannot be hurt for a few seconds
var defibrillator_used := false
var invulnerable_left := 0.0
#Crema Solare Rigenerante: seconds since the last attack, and the morality regained but not yet applied (applied once a second)
var _calm_time := 0.0
var _regen_pool := 0.0
var _regen_tick := 0.0

func _ready():
	max_hp = hp
	max_shield = shield
	base_max_hp = hp
	base_max_shield = shield
	_raw_max_hp = hp
	_raw_max_shield = shield
	SignalManager.item_target_purchased.connect(_apply_bonus)
	SignalManager.perk_acquired.connect(_on_perk)
	SignalManager.item_expired.connect(_on_item_expired)
	SignalManager.attack_target.connect(_on_enemy_attack)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)

#Enemies attacking from their own ring (flying kisses) are never attackers in the hit zone, even when pushed inside it
func _on_body_entered(body):
	if body.is_in_group("enemy") and not body.attacks_from_ring():
		SignalManager.enemy_attacking.emit(body)

#An enemy pushed out of the hit zone stops attacking and walks back
func _on_body_exited(body):
	if body.is_in_group("enemy") and not body.attacks_from_ring():
		SignalManager.enemy_left_target.emit(body)

func _process(delta):
	if not scripted:
		update_animation(delta)
	invulnerable_left = maxf(invulnerable_left - delta, 0.0)
	_regen_shield(delta)

#Crema Solare Rigenerante: after REGEN_DELAY seconds without attacks morality climbs back, a share of the maximum per second
func _regen_shield(delta):
	_calm_time += delta
	var rate := Perks.shield_regen_rate()
	if rate <= 0.0 or _calm_time < Perks.REGEN_DELAY or shield >= max_shield or Global.game_over_sequence or Global.intro_sequence:
		_regen_pool = 0.0
		_regen_tick = 0.0
		return
	_regen_pool += max_shield * rate * delta
	_regen_tick += delta
	if _regen_tick >= 1.0:
		var gained := minf(_regen_pool, max_shield - shield)
		shield += gained
		show_change(gained, SHIELD_TEXT_COLOR)
		_regen_pool = 0.0
		_regen_tick = 0.0
		SignalManager.update_health_shield.emit(hp, shield)

#Sunbathing when nobody attacks. Under attack: with morality left (any fidelity) an occasional glance at the girl who hit him last;
#with no morality, admires a girl and shows off his muscles once fidelity is at half or less: exactly every LOOK_REFRESH seconds he turns
#to the last girl who hit him since the previous turn (or to the nearest attacker if she is gone), and keeps that direction until the next
#turn. Any attacker counts, the influencer's too. Once a boss has hit him, the one he watches is always her (while she is alive).
func update_animation(delta):
	attackers = get_tree().get_nodes_in_group("enemy").filter(func(e): return e.is_attacking and e.hp > 0)
	if attackers.is_empty():
		look_left = 0.0 # the first turn of the next attack is at once
		_rest(delta)
		return
	if shield > 0:
		look_left = 0.0
		glance_left -= delta
		# The glance plays once, then back to the idle
		if animations.animation.begins_with("glance_") and animations.is_playing():
			return
		if glance_left <= 0.0:
			glance_left = randf_range(GLANCE_PAUSE.x, GLANCE_PAUSE.y)
			animations.play("glance_" + Formulas.direction_name(_watched().position - position))
		else:
			animations.play("idle_down")
		return
	look_left -= delta
	if look_left <= 0.0:
		look_left = LOOK_REFRESH
		look = Formulas.direction_name(_watched().position - position)
	animations.play(("admire_" if hp > max_hp * FLEX_HP_RATIO else "flex_") + look)

#Nobody attacks: the idle, with a gesture at random every few seconds (it plays once; an attack cuts it at once, since the idle replaces it)
func _rest(delta):
	if animations.animation.begins_with("rest_") and animations.is_playing():
		return
	rest_left -= delta
	if rest_left > 0.0:
		animations.play("idle_down")
		return
	rest_left = randf_range(REST_PAUSE.x, REST_PAUSE.y)
	var choices = REST_GESTURES.filter(func(name): return name != last_rest)
	last_rest = choices[randi() % choices.size()]
	animations.play(last_rest)

#The boss once she has hit him and while she is alive; otherwise the girl who hit him last, or the nearest attacker if she is gone
func _watched():
	if is_instance_valid(engaged_boss) and engaged_boss.hp > 0:
		return engaged_boss
	return last_attacker if is_instance_valid(last_attacker) and attackers.has(last_attacker) else _nearest_attacker()

func _nearest_attacker():
	var nearest = attackers[0]
	for enemy in attackers:
		if position.distance_squared_to(enemy.position) < position.distance_squared_to(nearest.position):
			nearest = enemy
	return nearest

#The attack that empties fidelity starts the game over, once, with the girl who made it
func _on_enemy_attack(damage, attacker):
	if Global.game_over_sequence or Global.intro_sequence or invulnerable_left > 0.0:
		return
	_calm_time = 0.0
	last_attacker = attacker
	# A kiss that lands after its girl is gone arrives with a null attacker
	if attacker != null and attacker.is_in_group("boss"):
		engaged_boss = attacker
	var ranged: bool = attacker == null or attacker.enemy_class.attack == "kiss"
	calculate_health_values(damage * Perks.damage_taken_mult(ranged))
	if hp <= 0:
		if Perks.has("defibrillator") and not defibrillator_used:
			_revive()
			return
		Global.game_over_sequence = true
		SignalManager.game_over.emit(attacker)

#Defibrillatore da Bagnino: fidelity at zero, he comes back with half of both bars and is untouchable for a few seconds
func _revive():
	defibrillator_used = true
	invulnerable_left = Perks.DEFIBRILLATOR_INVULNERABLE
	var shield_before = shield
	var hp_before = max(hp, 0)
	hp = roundi(max_hp * Perks.DEFIBRILLATOR_SHARE)
	shield = roundi(max_shield * Perks.DEFIBRILLATOR_SHARE)
	show_change(shield - shield_before, SHIELD_TEXT_COLOR, Vector2(-BOTH_TEXT_SPREAD, 0))
	show_change(hp - hp_before, HEALTH_TEXT_COLOR, Vector2(BOTH_TEXT_SPREAD, 0))
	RestoreEffect.show_on(self, false)
	Sfx.play(Sfx.RESTORE_WAVE)
	Sfx.play(Sfx.RESTORE_SPARKLE)
	SignalManager.update_health_shield.emit(hp, shield)
	SignalManager.revived.emit()

static func damage_taken(damage: float, guard: float, armor: float) -> float:
	return maxf(0.0, damage * (1.0 - guard) * (1.0 - armor))

func calculate_health_values(damage):
	if shield > 0:
		# Never below 0: a negative shield would make a paid restore give back less than it promises
		var lost = minf(damage_taken(damage, guard_shield, armor_shield), shield)
		shield = max(shield - lost, 0)
		show_change(-lost, SHIELD_TEXT_COLOR)
	else:
		var lost = damage_taken(damage, guard_health, armor_health)
		hp -= lost
		show_change(-lost, HEALTH_TEXT_COLOR)
	SignalManager.update_health_shield.emit(hp, shield)

func _apply_bonus(data: Dictionary):
	if data["category"] != "Target":
		return
	var shield_before = shield
	var hp_before = hp
	match [data["effect"], data["sub_category"]]:
		["restore", "Shield"]:
			set_shield(max_shield * data["bonus"])
		["restore", "Health"]:
			set_hp(max_hp * data["bonus"])
		["restore", "Both"]:
			set_shield(max_shield * data["bonus"])
			set_hp(max_hp * data["bonus"])
		["max", "Shield"]:
			set_max_shield(roundi(base_max_shield * data["bonus"]))
		["max", "Health"]:
			set_max_hp(roundi(base_max_hp * data["bonus"]))
		["guard", "Shield"]:
			guard_shield += data["bonus"]
		["guard", "Health"]:
			guard_health += data["bonus"]
		["armor", "Shield"]:
			armor_shield = minf(1.0, armor_shield + data["bonus"])
		["armor", "Health"]:
			armor_health = minf(1.0, armor_health + data["bonus"])
	# Restoring both bars: the two numbers go side by side instead of on top of each other
	var side = Vector2(BOTH_TEXT_SPREAD, 0) if data["sub_category"] == "Both" else Vector2.ZERO
	show_change(shield - shield_before, SHIELD_TEXT_COLOR, -side)
	show_change(hp - hp_before, HEALTH_TEXT_COLOR, side)
	SignalManager.update_health_shield.emit(hp, shield)

#Refills a share of both bars (the reward for a fallen boss), with the usual floating numbers
func restore_bars(fraction: float):
	_apply_bonus({"category": "Target", "effect": "restore", "sub_category": "Both", "bonus": fraction})

#A temporary guard ran out of waves
func _on_item_expired(data: Dictionary):
	if data["category"] != "Target" or data["effect"] != "guard":
		return
	if data["sub_category"] == "Shield":
		guard_shield -= data["bonus"]
	else:
		guard_health -= data["bonus"]

#Number above his head with the change of a bar ("-10", "+25")
func show_change(amount, color: Color, shift := Vector2.ZERO):
	if roundi(amount) != 0 and not (amount < 0 and Settings.hide_damage_numbers):
		FloatingText.spawn(get_parent(), position + FloatingText.HEAD_OFFSET + shift, "%+d" % roundi(amount), color)

func set_hp(value):
	hp += value
	if hp > max_hp:
		hp = max_hp
func set_shield(value):
	shield += value
	if shield > max_shield:
		shield = max_shield

#Raising a maximum also fills the added amount
func set_max_hp(value):
	_raw_max_hp += value
	_refresh_max()
func set_max_shield(value):
	_raw_max_shield += value
	_refresh_max()

#Maximums = raw total times the Cuscini a Cuore multiplier; whatever the maximums gain also fills the bars
func _refresh_max():
	var new_hp := roundi(_raw_max_hp * Perks.bars_max_mult())
	var new_shield := roundi(_raw_max_shield * Perks.bars_max_mult())
	hp += new_hp - max_hp
	shield += new_shield - max_shield
	max_hp = new_hp
	max_shield = new_shield
	SignalManager.update_max_health_shield.emit(max_hp, max_shield)

func _on_perk(id: String, _level: int):
	if id == "heart_cushions":
		_refresh_max()

#Lettera d'Amore: fidelity back by a share of its maximum
func restore_loyalty(fraction: float):
	_apply_bonus({"category": "Target", "effect": "restore", "sub_category": "Health", "bonus": fraction})
