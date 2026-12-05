extends SceneTree

# Stampa per le ondate 1-30 la composizione calcolata da EnemyClasses.wave_counts (Files/wave_mix.csv), in catena come in gioco:
# ondata, nemiche non boss, boss e i numeri per classe. Serve a controllare le quote senza giocare.
# Uso: Godot_console.exe --headless --path <progetto> -s Tools/playtest/wave_mix_table.gd
# Gli autoload non esistono in _init(): si parte da _initialize() dopo un frame; Formulas si istanzia da script.

const BASE_ENEMY_NUMBER = 3   # come `base_enemy_number` di level.gd
const COLUMNS = ["base", "fast", "heavy", "influencer", "surfer", "milf", "lifeguard"]


func _initialize() -> void:
	await process_frame
	var formulas = load("res://Scripts/Autoload/Formulas.gd").new()
	print("wave total boss | base fast heavy infl surf milf lifeg")
	var previous = {}
	for wave in range(1, Formulas.FINAL_WAVE + 1):
		var bosses = EnemyClasses.boss_count(wave)
		var total = formulas.calculate("enemies", wave, BASE_ENEMY_NUMBER) - bosses
		var counts = EnemyClasses.wave_counts(wave, total, previous)
		var row = []
		for column in COLUMNS:
			row.append("%2d" % counts.get(column, 0))
		print("%2d  %2d  %d | %s" % [wave, total, bosses, "   ".join(row)])
		previous = counts
	formulas.free()
	quit()
