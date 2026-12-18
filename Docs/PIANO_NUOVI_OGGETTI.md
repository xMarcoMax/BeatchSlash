# Piano: nuovi oggetti del negozio

Piano di lavoro approvato dall'utente per i nuovi oggetti. **Stato: implementato** (la struttura reale, `Perks` al posto di `ItemLevels`, è descritta in `Docs/CODE_MAP.md`, sezione 15); restano le icone definitive e la taratura con i playtest. È un piano, non un documento di contesto: la descrizione del gioco va poi in `Docs/PROJECT_CONTEXT.md` e i dettagli tecnici in `Docs/CODE_MAP.md`, come da `AGENTS.md`.

Indice: 1 Principi · 2 Elenco degli oggetti · 3 Testi di gioco · 4 Metodo di lavoro · 5 Immagini · 6 Punti ancora da confermare.

## 1. Principi decisi dall'utente

- Si usano le categorie del negozio che esistono già (Giocatore, Partner, Bonus e le loro righe). L'unica riga nuova è **Patti**, dentro Bonus.
- Un oggetto non deve riguardare per forza lancio, danno, moralità o monete: può riguardare la ragazza, il ragazzo o la partita.
- Il livello massimo di ogni oggetto non deve essere sproporzionato: l'utente ha già ridotto più volte le percentuali perché troppo forti. Meglio partire bassi e alzare dopo i playtest.
- Valori tondi, multipli di 5 dove possibile.
- Scartati dall'utente (non rifare): Racchettone Lungo, Doppio Lancio, Castello di Sabbia, Amaca, Barretta Proteica, livelli 4 e 5 delle abilità, Sabbia nel Vento, Sole Cocente e Marea Alta come oggetti, Mano Pesante, Dieta Leggera, oggetti per la ragazza che aumentano la velocità di corsa o la ricarica del lancio, Ventaglio per il ragazzo. Il Punteggio Doppio è messo da parte.
- Fino all'arrivo delle immagini ogni oggetto usa come icona temporanea `res://Assets/icon.svg` (l'icona di Godot), già usata come `PLACEHOLDER_ROW_ICON`.

## 2. Elenco degli oggetti

Nomi interni (`id`) in inglese snake_case, come gli altri. I prezzi sono la base del CSV e salgono con la regola esistente (+15% a ogni livello comprato, arrotondati a multipli di 5). Gli sblocchi (`min_wave`) sono scaglionati dall'ondata 10 in poi, uno o due oggetti per ondata, perché l'utente non vuole rovinare la sorpresa sbloccandoli presto. Prezzi e sblocchi esatti li ho scelti io: l'utente può correggerli.

Valori dei livelli in una tabella nuova `Files/item_levels.csv` (colonne `id;level;v1;v2`, importazione `keep`, stile di `ability_levels.csv`), perché i valori non sono sempre lineari. Nella tabella sotto, `v1`/`v2` sono i valori per livello.

### Giocatore

| id | Nome | Riga | Livelli | v1 | v2 | Prezzo | Sblocco |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `crit_charm` | Cornetto Portafortuna | Throw | 4 | probabilità critico 5, 10, 15, 20 % | tetto della percentuale sulla salute della boss 10, 15, 20, 30 % | 250 | ondata 15 |
| `aim_glasses` | Occhiali da Mira | Throw | 3 | probabilità che la palla curvi 30, 50, 70 % | | 200 | ondata 10 |
| `sticky_sand` | Sabbia Appiccicosa | Throw | 1 | rallentamento 30 % per 3 s, non sulle boss | | 200 | ondata 12 |
| `sand_shrapnel` | Sabbia Scoppiettante | Throw | 3 | probabilità 10, 15, 20 % | danno dei frammenti 10, 20, 30 % del danno inflitto | 300 | ondata 18 |
| `ice_bottle` | Borraccia Ghiacciata | Fatigue | 3 | ricarica delle abilità −10, −20, −30 % | | 250 | ondata 12, richiede una qualunque abilità |
| `champion_snack` | Spuntino da Campione | Fatigue | 3 | Fatica per nemica sconfitta 2, 5, 10 % della Fatica massima attuale | | 200 | ondata 14, richiede una qualunque abilità |

### Partner

| id | Nome | Riga | Livelli | v1 | Prezzo | Sblocco |
| --- | --- | --- | --- | --- | --- | --- |
| `sun_cream_regen` | Crema Solare Rigenerante | Shield | 3 | moralità recuperata al secondo, dopo 5 s senza attacchi: 0,5, 1, 1,5 % del massimo | 300 | ondata 14 |
| `earplugs` | Tappi per le Orecchie | Shield | 3 | danno dei baci a distanza ridotto di 10, 20, 30 % | 200 | ondata 12 |
| `life_ring` | Salvagente | Health | 3 | danno delle nemiche da vicino ridotto di 10, 20, 30 % | 200 | ondata 10 |
| `love_letter` | Lettera d'Amore | Health | 1 | a fine ondata la fedeltà recupera il 10 % del massimo | 250 | ondata 16 |
| `lifeguard_defibrillator` | Defibrillatore da Bagnino | Health | 1 | una volta per partita, a fedeltà 0, il ragazzo si riprende con il 50 % di moralità e fedeltà, poi 5 s di invulnerabilità | 1000 | ondata 20 |

Tappi e Salvagente riducono il danno prima che passi dalle barre, quindi valgono per moralità e fedeltà insieme: stanno su righe diverse (Shield, Health) solo per tenere le righe bilanciate. Se il giocatore non capisce, la descrizione lo dice.

### Bonus › Patti (nuova riga `Pact`, etichetta «Patti»)

Ogni patto è un oggetto, acquistabile una sola volta, permanente, con un vantaggio e uno svantaggio dichiarati nella descrizione. Prezzo 350. Sblocchi: Lingotto d'Oro ondata 10, Megafono da Spiaggia ondata 12, Cuscini a Cuore ondata 14, Pettorale da Maratona ondata 16.

| id | Nome | Vantaggio | Svantaggio |
| --- | --- | --- | --- |
| `gold_bar` | Lingotto d'Oro | monete +20 % | nemiche più veloci del 10 % |
| `heart_cushions` | Cuscini a Cuore | moralità e fedeltà massime ×1,25 (sul massimo totale, oggetti compresi) | danno delle nemiche +10 % |
| `marathon_bib` | Pettorale da Maratona | Fatica massima +25 % | ricariche delle abilità più lunghe del 15 % |
| `megaphone` | Megafono da Spiaggia | monete +10 % | nemiche +10 % (almeno una in più) per ondata |

## 3. Testi di gioco (italiano e inglese)

Come per gli oggetti attuali, nel CSV `name` e `description` contengono due chiavi del catalogo `Files/translations.csv` (non il testo). Ogni oggetto ha una chiave nome e una chiave descrizione; i numeri dei livelli sono segnaposto (`%d`) riempiti dal livello da acquistare, come per le abilità («L.X - descrizione»). Le chiavi nel catalogo vanno in ordine alfabetico, tutte tra virgolette, con IT e EN.

| Chiave nome | IT | EN |
| --- | --- | --- |
| `item_aim_glasses` | Occhiali da Mira | Aiming Glasses |
| `item_champion_snack` | Spuntino da Campione | Champion's Snack |
| `item_crit_charm` | Cornetto Portafortuna | Lucky Horn Charm |
| `item_defibrillator` | Defibrillatore da Bagnino | Lifeguard Defibrillator |
| `item_earplugs` | Tappi per le Orecchie | Earplugs |
| `item_gold_bar` | Lingotto d'Oro | Gold Bar |
| `item_heart_cushions` | Cuscini a Cuore | Heart Cushions |
| `item_ice_bottle` | Borraccia Ghiacciata | Iced Water Bottle |
| `item_life_ring` | Salvagente | Life Ring |
| `item_love_letter` | Lettera d'Amore | Love Letter |
| `item_marathon_bib` | Pettorale da Maratona | Marathon Bib |
| `item_megaphone` | Megafono da Spiaggia | Beach Megaphone |
| `item_sand_shrapnel` | Sabbia Scoppiettante | Popping Sand |
| `item_sticky_sand` | Sabbia Appiccicosa | Sticky Sand |
| `item_sun_cream_regen` | Crema Solare Rigenerante | Regenerating Sun Cream |

| Chiave descrizione | IT | EN |
| --- | --- | --- |
| `item_aim_glasses_desc` | La palla ha il %d%% di probabilità di curvare verso la nemica più vicina | Sandballs have a %d%% chance to curve toward the nearest enemy |
| `item_champion_snack_desc` | Ogni nemica sconfitta ridà il %d%% della Fatica massima | Each defeated enemy restores %d%% of your maximum Stamina |
| `item_crit_charm_desc` | Aumenta del %d%% la probabilità di un colpo critico. | Increases the chance of a critical hit by %d%%. |
| `item_defibrillator_desc` | Se la fedeltà arriva a zero, il partner si rianima con il 50% di moralità e fedeltà. Funziona solo una volta. | If loyalty reaches zero, your partner revives with 50% morale and loyalty. Works only once. |
| `item_earplugs_desc` | Riduce del %d%% il danno dei baci a distanza | Reduces ranged kiss damage by %d%% |
| `item_gold_bar_desc` | Monete +20%, ma le nemiche sono più veloci del 10% | Coins +20%, but enemies move 10% faster |
| `item_heart_cushions_desc` | Moralità e fedeltà massime +25%, ma le nemiche fanno il 10% di danno in più | Maximum morale and loyalty +25%, but enemies deal 10% more damage |
| `item_ice_bottle_desc` | Le abilità si ricaricano il %d%% più in fretta | Abilities recharge %d%% faster |
| `item_life_ring_desc` | Riduce del %d%% il danno delle nemiche da vicino | Reduces melee enemy damage by %d%% |
| `item_love_letter_desc` | Alla fine di ogni ondata la fedeltà recupera il 10% del massimo | At the end of each wave, loyalty restores 10% of its maximum |
| `item_marathon_bib_desc` | Fatica massima +25%, ma le abilità si ricaricano il 15% più lentamente | Maximum Stamina +25%, but abilities recharge 15% slower |
| `item_megaphone_desc` | Monete +10%, ma ogni ondata ha il 10% di nemiche in più (almeno una) | Coins +10%, but every wave has 10% more enemies (at least one) |
| `item_sand_shrapnel_desc` | Le palle di sabbia hanno il %d%% di probabilità di sprigionare frammenti che fanno il %d%% del danno alle nemiche vicine | Sandballs have a %d%% chance to burst into fragments that deal %d%% of the damage to nearby enemies |
| `item_sticky_sand_desc` | Le nemiche colpite da una palla rallentano del 30% per 3 secondi | Enemies hit by a sandball slow down by 30% for 3 seconds |
| `item_sun_cream_regen_desc` | Dopo 5 secondi senza attacchi la moralità recupera lo %s%% del massimo al secondo | After 5 seconds without being attacked, morale restores %s%% of its maximum per second |

Note sui testi: il Cornetto mostra solo la probabilità (il tetto sulla salute della boss non è scritto nella descrizione). I valori con la virgola (0,5, 1, 1,5) usano `%s` con il numero già formattato. Le descrizioni dei patti non hanno segnaposto perché valgono un solo livello.

## 4. Metodo di lavoro per l'implementazione

Prima di cominciare: leggere `AGENTS.md`, `Docs/CODE_MAP.md` (sezioni 4, 8, 9, 10, 15, 16) e questo piano; applicare la skill `game-tools` solo se si toccano strumenti esterni. Ordine: dati e meccanismo comune, poi un oggetto alla volta, ognuno verificato in gioco prima del successivo.

### 4.1 Dati e meccanismo comune

1. **Catalogo oggetti:** aggiungere le righe a `Files/item_list.csv` (21 colonne, separatore `;`). Nome e descrizione sono le chiavi della sezione 3. `image` = `icon.svg` finché mancano le immagini (se `image` accetta solo file di `Assets/Icons/`, usare il percorso `res://Assets/icon.svg`: la colonna accetta anche percorsi `res://`). `max_purchases` = numero di livelli. `requires` per le due voci Fatica: `towel|sand_burst|whistle|restore`. Sub_category `Pact` per i patti.
2. **Livelli:** nuovo `Files/item_levels.csv` (`id;level;v1;v2`, importazione `keep` come gli altri CSV, poi `filesystem_manage scan` e reimport via Godot AI) e piccola classe statica `ItemLevels` (stile di `AbilityCatalog`: `value(id, level, column)`, interpolazione dei segnaposto della descrizione). La scheda (`Objects/Items/item.gd`) mostra «L.X - descrizione» con i valori del livello da acquistare (già così per le abilità: riusare quel ramo).
3. **Riga Patti:** aggiungere `Bonus/Pact` a `ROW_ORDER` e `ROW_LABELS` di `Scripts/upgrades_purchase.gd`, con la chiave di traduzione `shop_row_pacts` (IT «Patti», EN «Pacts») e un'icona di riga in `ROW_ICONS` (`Bonus/Pact` → `row_pacts.png`, fallback `PLACEHOLDER_ROW_ICON`).
4. **Segnali:** gli acquisti passano già da `item_player_purchased`, `item_target_purchased`, `item_bonus_purchased`. Ogni effetto nuovo è un ramo di `match data["effect"]` nel ricevitore giusto (`player.gd._on_item_purchased`, `boyfriend.gd._apply_bonus`, `level.gd._on_bonus_purchased`, `beach_abilities.gd._on_purchase`). Per i livelli: il ricevitore legge il livello da `ItemLevels` in base a `purchases` (aggiungere al dizionario del segnale un campo `item_level`, come `ability_level`).
5. **Lingue:** ogni testo nuovo in `Files/translations.csv`, chiavi in ordine alfabetico, tutto tra virgolette, poi reimport (`filesystem_manage reimport` sul csv).
6. **PlaytestLog:** aggiungere ai campi di `WAVE_START` i livelli posseduti e, dove serve, nuove sorgenti di colpo (`fragment`) e un evento `REVIVE`. Il log serve a tarare i valori dopo.

### 4.2 Oggetti uno per uno

- **Cornetto Portafortuna (critico).** In `Enemy.take_damage` (o appena prima, dal chiamante) per le sorgenti `ball`, `burst`, `melee` (non `towel`): tiro con probabilità del livello. Con scudo > 0 (solo boss): il colpo va allo scudo come oggi e in più la salute riceve `percentuale × danno`, con la percentuale estratta uniformemente tra 10 % e il tetto del livello (10, 15, 20, 30 %), ignorando lo scudo; la salute non scende sotto 0. Il danno su cui si calcola la percentuale è quello che quel colpo avrebbe tolto alla salute senza lo scudo. Con scudo a 0 o nelle nemiche normali: danno ×2. Il numero fluttuante diventa grande e giallo con un lieve tremolio, uscita con bagliore e particelle, spegnimento a fine vita (estendere `FloatingText` con un parametro di stile, non crearne uno nuovo); suono diverso: riusare un effetto già nel progetto o chiederlo con Bfxr (`game-tools`). `enemy_damaged` emette il danno totale; il log distingue i critici.
- **Occhiali da Mira.** In `projectiles.gd` alla nascita della palla: con la probabilità del livello la palla riceve un parametro di sterzata. In volo, ogni frame, la direzione ruota di poco verso la nemica viva più vicina entro un raggio (sterzata limitata, non un inseguimento: la palla non deve cambiare traiettoria in modo brusco). Parametri (raggio, gradi al secondo) come costanti con nome e commento. Non valgono per le palle della Secchiata.
- **Sabbia Appiccicosa.** In `projectiles.gd` al contatto con una nemica non boss: rallentamento 30 % per 3 s (la nemica ha un timer e un moltiplicatore applicati in `_walk_speed()`, cumulabili con l'aura e con il Fischietto come prodotto). Le boss non si rallentano (come per il Fischietto).
- **Sabbia Scoppiettante.** Al contatto della palla normale (non della Secchiata) con una nemica: tiro con la probabilità del livello; se riesce, dal punto d'impatto parte un cerchio di frammenti che si espande (effetto visivo disegnato come i cerchi del Frullato, `RestoreEffect` come riferimento) e infligge a ogni altra nemica viva dentro il raggio, una sola volta per cerchio, la percentuale del danno inflitto alla nemica colpita; i frammenti non innescano altri frammenti e non fanno critici. Sorgente `fragment` in `enemy_damaged`.
- **Borraccia Ghiacciata.** In `BeachAbilities`: moltiplicatore sulla durata di ogni ricarica (`cooldown_duration`) = (1 − riduzione del livello) × (patto Maratona se presente). Vedere il punto aperto sulle ricariche base.
- **Spuntino da Campione.** Ascolta `SignalManager.defeated`: a ogni nemica sconfitta `BeachAbilities.restore_fatigue(frazione del livello)`. Nessun ritardo di recupero.
- **Crema Solare Rigenerante.** In `boyfriend.gd`: timer dall'ultimo `attack_target` (`last_hit_time`); dopo 5 s senza attacchi, ogni frame `shield` cresce di `frazione × max_shield × delta` fino al massimo. Mostrare la variazione con numeri fluttuanti a intervalli (non a ogni frame).
- **Tappi per le Orecchie / Salvagente.** In `boyfriend._on_enemy_attack`: il danno si moltiplica per `1 − riduzione` secondo il tipo di chi attacca (`attacker.enemy_class.attack == "kiss"` per i Tappi, `melee` per il Salvagente; `attacker == null` = bacio di un'Influencer già liberata, quindi bacio). I due valori si sommano ai gruppi già esistenti con la stessa funzione `damage_taken` (nuova moltiplicazione, non nuovi campi duplicati). **Attenzione:** `_on_enemy_attack` oggi chiama `attacker.is_in_group("boss")` anche con `attacker == null`: verificare e correggere se è un errore.
- **Lettera d'Amore.** In `level.gd.check_all_eliminated()` dopo il bonus di fine ondata: `target.restore_bars` per la sola salute (fedeltà) del 10 % (estendere `_apply_bonus` con `["restore", "Health"]`, già esistente).
- **Defibrillatore da Bagnino.** In `boyfriend._on_enemy_attack`, prima di impostare `game_over_sequence`: se l'oggetto è posseduto e non ancora usato, ripristina moralità e fedeltà al 50 % del massimo, segna l'oggetto come usato, evita il game over e dà 5 secondi di invulnerabilità per non morire nello stesso istante. Per il futuro, l'utente vuole una breve scenetta con animazioni dedicate alla rianimazione (non ora). Effetti: riusare `RestoreEffect` e i suoni del Frullato; nessun suono o animazione nuovi senza chiederli. Evento `REVIVE` nel log. Il segnale `game_over` non si emette. Nel negozio la scheda dopo l'acquisto mostra «Attivo»; dopo l'uso, «Usato».
- **Patti.**
  - *Lingotto d'Oro:* `currency_multiplier += 0.20` (come `coin_bonus`) e moltiplicatore di velocità delle nemiche in `level.gd` (`enemy_speed_mult`), letto da `Enemy._walk_speed()`.
  - *Cuscini a Cuore:* il moltiplicatore ×1,25 si applica al massimo totale. `set_max_hp`/`set_max_shield` oggi sommano valori: introdurre `max_mult` nel ragazzo e ricalcolare `max_hp = round((base + oggetti) × max_mult)` ad ogni acquisto, con `hp`/`shield` che crescono della differenza. Il danno +10 % si applica alla nascita (`set_spawn_values`, `ceili` come ora) con un moltiplicatore in `level.gd`.
  - *Pettorale da Maratona:* `max_fatigue` ×1,25 (come sopra, sul totale) e moltiplicatore di ricarica ×1,15.
  - *Megafono da Spiaggia:* `currency_multiplier += 0.10` e `total_enemies += maxi(1, ceili(total × 0.10))` in `set_next_wave()` e `set_variables()`, prima di `_plan_wave()`.

### 4.3 Verifica

- Test automatici (suite Godot AI e, per `Item`, riga di comando) per: caricamento di `item_levels.csv`, calcolo del critico (con e senza scudo, tetto del livello, mai sotto zero), riduzioni di Tappi e Salvagente, moltiplicatori dei patti, una sola attivazione del Defibrillatore.
- Per ogni oggetto, scenario di prova temporaneo in gioco (`game_eval`, `PlaytestLog`), poi tolto: acquisto, effetto visibile nei numeri e nel log, nessun errore in `logs_read`. Per gli effetti visivi (numero critico, frammenti, palla che curva) mostrare all'utente una GIF aperta in VS Code (`code --reuse-window <file>`), senza che la chieda.
- Dopo tutto, una partita di prova con `PlaytestLog` per tarare i valori; riscrivere poi `PROJECT_CONTEXT.md` (descrizione del gioco, stato dei punti) e `CODE_MAP.md` (dettagli tecnici).

## 5. Immagini

I prompt per Codex sono in `Tools/concept/new_items_prompts.json`: una icona per oggetto più l'icona della riga Patti, stile identico agli oggetti già approvati. Tutti i patti hanno in comune un piccolo foglio di contratto accanto all'oggetto. Le immagini finite vanno in `Assets/Icons/` con i nomi indicati nel JSON (mai in `Assets/ConceptArt`); poi si sostituisce l'icona temporanea nella colonna `image`.

## 6. Punti ancora da decidere

1. **Ricariche base delle abilità e Borraccia (deciso).** Le ricariche base sono quelle originali (Telo 12 s, Secchiata 15 s, Fischietto 20 s, Frullato 30 s, già rimesse in `Files/abilities.csv`). La Borraccia le riduce del 10, 20, 30 % sul totale, livello dell'abilità compreso; al livello 3 un'abilità di livello 1 arriva a 8,4/10,5/14/21 s.
2. Prezzi e sblocchi della sezione 2 (scelti da me, da correggere).
