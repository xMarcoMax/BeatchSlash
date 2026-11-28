# Piano di lavoro: classi di nemiche (Pesante, Veloce, Influencer)

File di lavoro per Claude Code e Codex. **Lo elimina solo l'utente**, quando lo dice lui. Non è un file di contesto: può contenere stato e storico del lavoro. Il funzionamento approvato va poi riscritto in `PROJECT_CONTEXT.md` e `CODE_MAP.md` secondo le regole di `AGENTS.md`.

Prima di lavorare leggi:
- `AGENTS.md`;
- `Docs/CODE_MAP.md`, sezioni 3, 4, 5, 7, 9, 10, 12 e la sezione 7 sulla scenetta di game over;
- `Docs/PROJECT_CONTEXT.md`, sezione 10.3, "Classi di nemiche";
- la skill `game-tools` con `Docs/GODOT.md`.

Leggi per intero, prima di toccarli: `Scripts/enemy.gd`, `Scripts/level.gd` (`spawn_enemy`, `_on_defeated`), `Scripts/game_over_sequence.gd`, `Scripts/boyfriend.gd` (`_on_enemy_attack` e `attackers`) e `Scripts/Autoload/playtest_log.gd`.

## Indice

1. [Obiettivo](#1-obiettivo)
2. [Decisioni dell'utente](#2-decisioni-dellutente)
3. [Scelte dell'agente](#3-scelte-dellagente)
4. [Compiti](#4-compiti)
5. [Fuori da questo piano](#5-fuori-da-questo-piano)
6. [Stato di avanzamento](#6-stato-di-avanzamento)

## 1. Obiettivo

Aggiungere al gioco tre nuove classi di nemiche, Pesante, Veloce e Influencer, accanto alla nemica base. Ogni classe ha i suoi valori. L'Influencer attacca da lontano con i cuoricini. Finché non ci sono gli sprite veri, le nuove classi usano un segnaposto.

## 2. Decisioni dell'utente

- **Valori.** I moltiplicatori di salute e di danno si applicano ai valori della base all'ondata in corso, cioè `Formulas.calculate("health"/"damage", wave, base)`. La crescita per ondata vale quindi per tutte le classi.

| Classe | Velocità | Salute | Danno | Tempo tra attacchi | Monete | Da ondata |
| --- | --- | --- | --- | --- | --- | --- |
| Base | 100 | ×1 | ×1 | 1,4 s | 18 | 1 |
| Pesante | 60 | ×2,5 | ×2,5 | 2,8 s | 36 | 5 |
| Veloce | 210 | ×0,55 | ×0,5 | 0,7 s | 13 | 5 |
| Influencer | 120 | ×0,6 | ×0,8 | 2,0 s | 24 | 7 |

- **Pesante:** subisce il 40% della spinta indietro dei colpi.
- **Influencer:**
  - al massimo 3 vive contemporaneamente;
  - si ferma su un anello più largo di quello delle nemiche che attaccano da vicino, circa una nemica di distanza in più (circa 255 px invece di 185);
  - non occupa i posti delle nemiche che attaccano da vicino;
  - ogni 2 s manda un cuoricino che vola verso il ragazzo in circa 0,8 s e all'arrivo gli toglie moralità o fedeltà come un attacco normale;
  - **i cuoricini non si possono abbattere.**
- **Frequenza:** le classi speciali sono rare all'inizio e più frequenti con le ondate. Dall'ondata 5 la probabilità che una nemica sia speciale è del 20%; sale in modo lineare fino al 40% all'ondata 15 e poi resta lì.
- **Segnaposto:** l'icona di Godot (`res://Assets/icon.svg`) al posto dello sprite. Gli sprite veri si faranno dopo.
- **Danno per secondo:** le classi non vanno pareggiate. Restano diverse, entro circa ±30% dalla base; le monete sono proporzionali alla minaccia e l'equilibrio passa dalla composizione delle ondate.

## 3. Scelte dell'agente

Da correggere se non vanno bene.

- **Catalogo in CSV** `Files/enemy_classes.csv`, separato da `;`, come `Files/item_list.csv`. Colonne:
  - `id`, `name`, `min_wave`, `weight`;
  - `speed`, `health_mult`, `damage_mult`, `attack_time`, `coins`;
  - `knockback_mult`, `attack` (`melee` o `kiss`), `ring_radius`, `max_alive` (0 = nessun limite);
  - `placeholder_tint`, `placeholder_scale`.
  - Pesi iniziali tra le speciali: Pesante 1, Veloce 1, Influencer 1.
- **Classe statica `EnemyClasses`** in `Scripts/enemy_classes.gd`:
  - legge e mette in cache il catalogo;
  - `pick(wave, alive_counts, first_of_wave) -> Dictionary` è una funzione pura e testabile;
  - `special_chance(wave)` calcola la probabilità di una classe speciale.
- **Prima nemica di ogni ondata:** sempre Base, quella con `EnemyPalette.original()`.
- **Punti per sconfitta:** restano 10 per tutte le classi.
- **Collisioni e `Hurtbox`:** restano uguali per tutte finché non ci sono gli sprite veri.
- **Il ragazzo:** l'Influencer non entra nella sua lista `attackers`, perché resta fuori dall'`HitZone`. Le animazioni del ragazzo restano invariate.

## 4. Compiti

1. **Catalogo e scelta della classe.**
   - Crea `Files/enemy_classes.csv` e `Scripts/enemy_classes.gd`.
   - Sotto l'ondata 5 viene sempre scelta la Base.
   - Altrimenti, con probabilità `special_chance(wave)`, si sceglie una speciale tra quelle con `min_wave <= wave` e sotto il loro `max_alive`, con estrazione pesata da `weight`.
   - Se nessuna speciale è disponibile viene scelta la Base.

2. **Valori per classe sulla nemica.**
   - In `level.gd.spawn_enemy()`, prima di `add_child`, conta le nemiche vive per classe e chiama `EnemyClasses.pick`. La prima nemica dell'ondata è `first_of_wave`.
   - Poi passa la classe alla nemica: `set_spawn_values` riceve anche la classe.
   - La nemica imposta `speed`, `hp` (salute dell'ondata × `health_mult`), `damage` (danno dell'ondata × `damage_mult`, arrotondato per eccesso), `attack_cooldown.wait_time = attack_time` e `knockback_mult`, e salva `enemy_class`.
   - In `take_damage` la spinta diventa `HIT_KNOCKBACK * knockback_mult`.

3. **Monete per classe.**
   - Il segnale `SignalManager.defeated` passa la nemica sconfitta. Aggiorna la dichiarazione, `enemy.dead()` (`emit(self)`) e i due ascoltatori.
   - In `level.gd._on_defeated(enemy)`: `roundi(currency_multiplier * enemy.enemy_class.coins)`.
   - In `playtest_log.gd._on_defeated(enemy)`: l'evento `KILL` annota anche `class=<id>`.

4. **Segnaposto.**
   - Le classi diverse dalla Base usano un `SpriteFrames` costruito a runtime: copia `enemy_frames.tres` mantenendo tutti i nomi delle animazioni, il numero di fotogrammi, la velocità e il loop, ma con `Assets/icon.svg` in ogni fotogramma.
   - Il numero di fotogrammi va mantenuto perché la caduta (`dead_*`, non in loop) e le pose della scenetta di game over mantengano i loro tempi. (I fotogrammi 4 e 6 di `kiss_right` che `GameOverSequence` aspetta sono del ragazzo, non della nemica.)
   - Costruiscilo una sola volta e mettilo in cache statica.
   - Calibra la scala in modo che l'icona occupi circa l'`Hurtbox` (72×172), moltiplicata per `placeholder_scale`. La Pesante è più grande.
   - Applica `modulate = placeholder_tint` per distinguere le classi.
   - Il materiale dello shader resta, perché serve per il lampo del colpo.

5. **Anello dell'Influencer.**
   - `_slot_point` usa il `ring_radius` della classe invece di `SLOT_RADIUS`.
   - `_slot_taken` e `_near_waiting_group` considerano solo le nemiche con lo stesso `ring_radius`. Senza questo filtro le Influencer a 255 px bloccherebbero i posti di quelle da vicino (`SLOT_RING_MAX` 320), e viceversa.
   - L'Influencer ignora `enemy_attacking` e `enemy_left_target`, che vengono dall'`HitZone` a 185 px: una spinta può portarla dentro, ma non deve partire l'attacco da vicino.
   - Comincia ad attaccare (`is_attacking = true`) quando arriva al suo posto sull'anello, cioè entro `WAYPOINT_RADIUS`. Smette quando se ne allontana di più di 60 px (per esempio se viene spinta) e torna a camminare.
   - Da ferma gioca `flirt_<dir>` rivolta al ragazzo.
   - Mentre attacca conta come ostacolo nei percorsi delle altre (`_blockers`), come le nemiche che attaccano da vicino.

6. **Cuoricini.**
   - Per `attack == "kiss"`, `attack()` crea un cuoricino invece di emettere subito `attack_target`.
   - Nuovo script `Scripts/kiss_projectile.gd`, un `Node2D` con uno `Sprite2D` (`res://Assets/Effects/Hearts/kiss_heart.png`, scala 4, nearest), **senza Area2D né collisioni**, così `SandBall` non lo vede.
   - Figlio del livello. Parte dalla testa della nemica e arriva al ragazzo in `KISS_FLIGHT` 0,8 s, con un tween su un leggero arco.
   - All'arrivo, se `Global.game_over_sequence` è falso, emette `SignalManager.attack_target.emit(damage, attacker)`, poi uno scoppio breve e `queue_free`.
   - Se l'Influencer muore mentre il cuoricino è in volo, il cuoricino arriva lo stesso. `attacker` può non essere più valida: `GameOverSequence` sceglie già la prima nemica viva. Verifica che anche `boyfriend.gd` e `playtest_log.gd` reggano un attaccante liberato (`is_instance_valid`).
   - Se il game over parte mentre il cuoricino è in volo, il cuoricino sparisce senza danno.

7. **Test headless.**
   - Nuovo `tests/test_enemy_classes.gd`, con lo stesso schema di `tests/test_shop_items.gd`. Controlla:
     - il catalogo: colonne e valori della tabella della sezione 2;
     - sotto l'ondata 5 esce sempre la Base;
     - l'Influencer non esce prima dell'ondata 7;
     - con 3 Influencer vive non ne esce un'altra;
     - `first_of_wave` dà sempre la Base;
     - `special_chance`: 0,2 all'ondata 5, 0,4 all'ondata 15 e 0,4 all'ondata 25.
   - Si esegue con `C:\Godot\Godot_v4.7-stable_win64.exe --headless --path . --quit-after 600 -s <runner>`. Il runner estende `SceneTree` e controlla `suite._failed`, che è un bool. Riesegui anche `tests/test_shop_items.gd`.

8. **Prova in gioco con debug temporaneo.**
   - Con riga `TEMP-DEBUG` in `level.gd`, parti dall'ondata 7 con molte nemiche e la probabilità delle speciali alzata. Verifica con Godot AI (`level.tscn` aperto, `project_run(mode="current")`, screenshot, `logs_read`):
     - velocità e cadenze diverse tra le classi;
     - le Influencer sull'anello esterno, mai più di 3;
     - i cuoricini che arrivano e tolgono moralità e fedeltà, e che le palle attraversano;
     - le monete per classe nel registro `KILL`.
   - Provoca anche un game over causato da un cuoricino, per esempio abbassando temporaneamente la fedeltà del ragazzo: la scenetta deve arrivare fino in fondo con la nemica segnaposto.
   - Alla fine rimuovi tutte le righe `TEMP-DEBUG`.

9. **Documentazione.**
   - Aggiorna `PROJECT_CONTEXT.md`: le classi passano da 10.3 a 10.2, "in lavorazione", con il segnaposto; descrivi come funzionano in gioco.
   - Aggiorna `CODE_MAP.md`: catalogo, `EnemyClasses`, segnale `defeated(enemy)`, anello, cuoricini, segnaposto, test. Nessuno storico.
   - Aggiorna `Docs/GODOT.md` e la guida generica `references/godot.md` con le eventuali lezioni verificate.

## 5. Fuori da questo piano

Le loro regole non sono ancora decise:
- **Ladra di monete:** manca il modo in cui ruba.
- **Miss Spiaggia.**
- **Ondata difficile.**
- **Sprite veri delle nuove classi.**

## 6. Stato di avanzamento

Piano eseguito per intero. Le classi sono in gioco con il segnaposto, in attesa della prova dell'utente in partita (punto in lavorazione nel contesto).

| Compito | Stato |
| --- | --- |
| 1. Catalogo e scelta della classe | fatto |
| 2. Valori per classe sulla nemica | fatto |
| 3. Monete per classe | fatto |
| 4. Segnaposto | fatto |
| 5. Anello dell'Influencer | fatto |
| 6. Cuoricini | fatto |
| 7. Test headless | fatto: `enemy_classes` 8/8, `shop_items` 13/13, `enemy_palette` 4/4 |
| 8. Prova in gioco con debug temporaneo | fatto, righe `TEMP-DEBUG` rimosse |
| 9. Documentazione | fatto |

Note dall'esecuzione:
- **Valori verificati in gioco all'ondata 7** (base 72 di salute e 7 di danno): Pesante 180 e 18, Veloce 40 e 4, Influencer 43 e 6. Spinta della Pesante 88 px/s contro 220. Monete nel registro `KILL`: 18, 36, 13 e 24.
- **Anello dell'Influencer:** si ferma appena entra nel raggio di arrivo, circa 30 px prima del suo posto. Con `ring_radius` 255 si ferma a circa 276-284 px dal ragazzo (prova con sole Influencer al loro posto); in un'altra prova, con la folla mista, le nemiche da vicino stavano a circa 205-217. Sulla carta c'è quindi circa una nemica di distanza, come deciso, ma non è ancora stato visto con le due file insieme. Un anello a 300, provato con la folla mista, la teneva a circa 330, troppo indietro.
- **Palle e cuoricini:** il cuoricino non ha forme di collisione, quindi le palle lo attraversano per costruzione; nelle prove non si è lanciato.
- **Aspetto del cuoricino in volo:** verificati dal registro l'arrivo e il danno, non catturato in uno screenshot.
- **Limite di 3 Influencer** rispettato in gioco: con 6 nemiche forzate Influencer, 3 sono uscite Base.
- **Game over** provato con l'ultimo colpo dato da un cuoricino, da una Pesante e da una Veloce: la scenetta arriva fino in fondo e compare il pannello. Con la Pesante la coppia cammina più piano, con la Veloce più svelta, perché il passo segue la velocità della nemica.
- **Tinta del segnaposto:** lo shader della nemica sovrascriveva il colore e ignorava il `modulate`; ora lo moltiplica per il colore del vertice. Per la nemica base non cambia nulla (bianco).
- **Ragazzo:** le Influencer sono escluse dalla lista `attackers` anche se una spinta le porta dentro l'`HitZone`.
- Il cuoricino non ha suono: non era previsto dal piano.

## 7. Fase 2: modelli e sprite delle classi

Richiesta dell'utente: modelli e sprite di Pesante, Veloce e Influencer. Per ora con i colori dei concept, ma con le basi per avere più colori anche per le classi. Le movenze d'attacco prendono spunto dalle illustrazioni di flirt in `Characters/Enemy/FlirtPoses/`.

### Decisioni dell'utente

- **Attacco della Pesante:** mano sul fianco, arriccia una ciocca e fa un lento colpo d'anca verso il ragazzo; ciclo lungo come la sua cadenza (2,8 s).
- **Attacco della Veloce:** rimbalzo sulle punte, manda un bacio con la mano, la coda che frusta; ciclo breve come la sua cadenza (0,7 s).
- **Attacco dell'Influencer:**
  - tiene sempre lo smartphone alzato verso il ragazzo, come per fargli una foto o un video;
  - abbassa gli occhiali dalla testa sul naso con fare sexy e lo guarda sopra le lenti;
  - manda il bacio: il cuoricino parte in quel fotogramma;
  - rimette gli occhiali sulla testa, sempre con il telefono alzato, e ricomincia.
- **Occhiali dell'Influencer:** sulla testa come nel turnaround in camminata, idle, caduta e scenetta di game over; scendono sul naso solo nell'attacco.
- **Cuoricino:** volo (0,8 s) e intervallo (2 s) restano come sono. Se l'Influencer era l'ultima in campo ed è caduta durante il volo, il cuoricino svanisce sul ragazzo senza danno (fatto).
- **Colori:** quelli dei concept; si predispongono toni di partenza per classe nello shader, per future varianti.

### Scheda di produzione (skill blender-director)

- **Tipo:** personaggi di gioco, tre varianti della nemica base, con rig e animazioni; output sprite pixel art.
- **Stile:** quello vincolante di `PROJECT_CONTEXT.md` §8 e `Docs/BLENDER.md` §4 (toon 4 toni, contorno #3a1418, occhi timbrati, ombra a proiezione), chibi.
- **Budget:** come la nemica base (corpo suddiviso due volte, chioma a voxel `VOX` 0,015); nessun export 3D, solo atlanti PNG 64×64 e `SpriteFrames`.
- **Rig:** lo stesso della base (`base_personaggio.blend`, 17 ossa); accessori legati alle ossa (telefono alla mano destra, occhiali alla testa, pareo al bacino).
- **Scala:** la sagoma totale non vale come altezza (coda, chignon e occhiali). La scala `K` di ogni concept si fissa sul mento, così testa e altezza restano quelle della base.
- **Skill attive:** `character-artist` e `chibi-style` (corpo e proporzioni), `reference-image-match` (turnaround come riferimento), `animation` (flirt per classe), `pixel-art-style` (render).
- **Fasi per classe:** riferimento e brief → corpo dalle sagome → testa, viso, chioma → costume e accessori → anteprime all'utente (modello e sprite) → pose e flirt → build dell'atlante e del `.tres` → integrazione in Godot e prova in gioco.
- **Ordine:**
  1. Veloce: bikini sportivo e coda, la più vicina alla base;
  2. Influencer: chioma lunga come la base, più occhiali, telefono e gioielli;
  3. Pesante: costume intero e pareo, la più diversa.
- **File:** `<classe>.blend` e `<classe>_modello.py` in `Tools/blender/`. La pipeline della nemica è resa parametrica (cartella, nomi di atlante e `.tres`, gruppi) invece di copiarla.

### Lato Godot

- Colonna `frames` nel catalogo: `SpriteFrames` della classe. Senza di essa, segnaposto.
- Toni di partenza per classe nello shader: `HAIR_FROM`/`COSTUME_FROM` diventano parametri, e il catalogo indica i toni dell'atlante di ogni classe.
- Flirt sincronizzato con l'attacco: il ciclo dura quanto la cadenza della classe e riparte a ogni attacco. Per l'Influencer il cuoricino parte nel fotogramma del bacio.

### Stato della Fase 2

| Compito | Stato |
| --- | --- |
| Tic del conto alla rovescia ripristinato (colpo di legno) | fatto |
| Cuoricino senza effetto se l'Influencer era l'ultima | fatto e provato in gioco (moralità invariata, nessun attacco registrato) |
| Scala `K` dal mento in `Concept` | fatto (`Concept(..., K=)`, `classi_modello.py`) |
| Veloce: modello | fatto, approvato dall'utente; rifiniti spalline, strisce bianche e coda legata all'osso `hair` |
| Veloce: animazioni e atlante | fatto e approvato dall'utente (bacio dalla bocca, braccio sinistro rilassato, gambe dritte dopo il bacio, caduta all'indietro con la coda, gambe più sottili) |
| Influencer: modello | fatto: corpo della base adattato al concept (seno e glutei pronunciati), chioma e ciuffo del concept, coppe piene, occhiali sulla testa, telefono nel palmo |
| Influencer: animazioni e atlante | fatto (`enemy_influencer_spritesheet.png` 1024×3072): telefono alzato verso il ragazzo, bacio con la mano sinistra al fotogramma 8, occhiali sempre sulla testa (scelta dell'utente), presa del telefono ritoccata sugli sprite; cuoricino che parte dalla mano (`kiss_from`); in attesa del parere dell'utente |
| Pesante: modello | fatto e approvato: corpo della base allargato, chioma a parti (calotta, chignon di boccoli, riccioli), costume intero a fasce, pareo avvolto unito con l'orlo in diagonale |
| Pesante: animazioni e atlante | fatto: posa da pin-up dritta (mano sull'anca col gomito in fuori, l'altra al ricciolo accanto al viso, leggera rotazione del bacino al fotogramma 6 di 14 in 2,8 s); modello corretto (costume a fasce pulite, braccia ingrossate sfumate, piegamenti a volume costante), pareo che segue solo bacino e gambe; animazione dell'attacco approvata dall'utente |
| Godot: frames per classe, toni per classe, flirt sincronizzato | fatto per tutte e tre; provato in gioco (attacchi della Pesante e cuoricini dell'Influencer dalla mano, nessun errore) |
| Cadute per classe | fatto: Pesante con le ginocchia che cedono a piedi fermi, poi all'indietro, rimbalzo e distesa sulla schiena con le braccia appena aperte (sbuffo più grande); Veloce sfinita, in ginocchio e distesa a pancia in giù; Influencer svenimento da diva, ginocchia che cedono e caduta all'indietro; corpi distesi a terra; approvate dall'utente |
| Varianti di colore delle classi | fatto: colori del concept o varianti naturali per classe (`hair_variants`, `costume_variants`, `EnemyPalette.pick_variant`, capelli ramati aggiunti); provate in gioco; in attesa del parere dell'utente |

- Anello dell'Influencer portato da 255 a 340 px su richiesta dell'utente (a 255 sembrava troppo vicina per un attacco a distanza): si ferma a circa 370 px dal ragazzo.
- Correzioni dopo la partita di prova dell'utente:
  - Veloce più rapida: velocità 210.
  - Influencer più rapida (120) e più lontana (anello 450, si ferma a circa 480 px dal ragazzo; oltre finirebbe sotto la banda bassa dell'interfaccia).
  - Cuoricino più veloce (0,45 s), con lo schiocco del bacio al lancio e nessun suono all'arrivo.
  - Braccio dell'Influencer che torna giù piegato e dritto lungo il fianco.
  - Nel negozio, tooltip del blocco solo sul pulsante e premi al 100% nella riga di Entrambi.
- Partita di prova (14 ondate): speciali 24 su 74 nemiche dall'ondata 5 (32%), Pesante 10, Veloce 7, Influencer 7. Le Pesanti si accumulano perché resistono a lungo; le Veloci cadono subito. Riequilibrio deciso dall'utente: pesi Pesante 0,6, Veloce 1,4, Influencer 1; al massimo 2 Pesanti insieme; speciali dal 30% all'ondata 5 al 50% all'ondata 15.
