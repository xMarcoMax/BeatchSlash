extends Node

#Segnali del target
signal enemy_attacking(enemy)
signal enemy_left_target(enemy)

#Segnali del nemico e del player
#La nemica appena sconfitta (resta nell'albero ancora per la caduta e lo sbuffo)
signal defeated(enemy)
signal attack_target(damage, attacker)
#Una nemica ha subito danno (`amount` pieno, anche oltre la salute rimasta; `source`: ball, burst, melee, towel). La salute è già scalata
signal enemy_damaged(enemy, amount, source)
#Una abilità attiva è stata usata (`level` 1-3, `fatigue_left` dopo il costo)
signal ability_used(id, level, fatigue_left)

#Segnali per l'acquisto per Target, Player, Bonus
signal item_target_purchased(data)
signal item_player_purchased(data)
signal item_bonus_purchased(data)
#Un oggetto con effetto fisso (Perks) è stato acquistato: `level` è il livello raggiunto
signal perk_acquired(id, level)
#Un oggetto temporaneo ha finito le sue ondate: chi ne applicava l'effetto lo toglie
signal item_expired(data)

#Segnali per l'hud
signal update_health_shield(health, shield)
signal update_max_health_shield(max_health, max_shield)
signal currency_changed(value)
signal purchase_item
signal wave_purchase_item(wave)

#Fedeltà a zero: `last_attacker` è la nemica che ha dato l'ultimo colpo (emesso una sola volta)
signal game_over(last_attacker)
#Il Defibrillatore da Bagnino ha rianimato il ragazzo a fedeltà zero (una volta per partita)
signal revived
signal victory   # last wave cleared
signal game_started
