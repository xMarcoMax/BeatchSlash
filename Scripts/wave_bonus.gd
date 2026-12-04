class_name WaveBonus
extends RefCounted

#Bonus at the end of a wave, as a share of the coins earned from the defeats of that wave (purchases do not count; no growth per wave):
#- end-of-wave bonus: both bars full = PERFECT, otherwise morale above half = GUARDED,
#  between 0 (excluded) and half (included) = WEAK, 0 = nothing;
#- BOSS: only when the morale is 0 and the wave's boss fell (it replaces the nothing of the previous bonus);
#- "never hit" bonus CLEAN, added to the previous one: the bars are the same as at the start of the wave, so no enemy hit him.
#  Not given with PERFECT: full bars are already the highest bonus.
const PERFECT = 0.5
const GUARDED = 0.25
const WEAK = 0.1
const CLEAN = 0.3
#Bonus given instead of the end-of-wave one when the morale is 0 but the boss of the wave was defeated
const BOSS = 0.2


#Share of the end-of-wave bonus from the bars at the end of the wave
static func rate(hp: float, max_hp: float, shield: float, max_shield: float) -> float:
	if hp >= max_hp and shield >= max_shield:
		return PERFECT
	if shield > max_shield * 0.5:
		return GUARDED
	if shield > 0.0:
		return WEAK
	return 0.0


#Share of the "never hit" bonus: `was_clean` when the bars did not change during the wave, `base_rate` the end-of-wave share
static func clean_rate(base_rate: float, was_clean: bool) -> float:
	return CLEAN if was_clean and base_rate < PERFECT else 0.0
