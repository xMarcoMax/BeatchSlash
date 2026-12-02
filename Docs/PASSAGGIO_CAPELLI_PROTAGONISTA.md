# Passaggio di consegne: chioma a ciocche della protagonista

Documento per la prossima sessione. Spiega come sono stati rifatti i capelli delle nemiche (e quindi i loro modelli e atlanti) e che la stessa cosa va fatta per la protagonista. Non è un file di contesto: non sostituisce `CODE_MAP.md` né `PROJECT_CONTEXT.md`, indica dove leggere. Oltre alla protagonista (sezioni 1-5) va rifatto anche il ragazzo (sezione 6).

## 1. Cosa si vuole fare

Le nemiche (base, Veloce, Pesante, Influencer, boss) hanno oggi una chioma costruita a ciocche dal proprio turnaround, ciascuna con una silhouette diversa. La protagonista ha ancora la chioma vecchia, un visual hull (un unico blocco), più due ciocche frontali. Accanto alle nemiche sembra un blocco unico che si muove. Si vuole rifare anche la sua chioma con lo stesso procedimento, partendo dal suo turnaround, e animarla con una catena di ossa.

**Prima di toccare qualcosa serve il via libera dell'utente.** L'aspetto della protagonista è un punto approvato (`Docs/BLENDER.md` §8, "Stato"). L'ordine concordato è:
1. anteprima affiancata (chioma nuova contro vecchia, 8 direzioni) e approvazione;
2. rifacimento degli atlanti;
3. catena di tre ossa per i capelli e verifica del lancio.

## 2. Il procedimento fatto sulle nemiche

1. **Perché.** Il visual hull riempie la sagoma con una massa sola: a 64 px tutte le chiome lunghe diventano lo stesso rettangolo. Le ciocche danno onde, orlo irregolare, ciocche ai lati del viso e silhouette riconoscibili.
2. **Guardare il turnaround.** Si misura la chioma sulle viste del concept (cima, larghezza, orlo, ciocche davanti, riga, coda o chignon) e la si traduce in numeri di una ricetta. La testa del concept può essere più piccola della testa chibi del modello: la larghezza va misurata rispetto alla testa e non in pixel del concept.
3. **Ricetta per personaggio** (`<classe>_hair_spec(c, h, z_chin)`): restituisce calotta del cranio (`cap`: scala, quota davanti e dietro) e un elenco di percorsi (`paths`: punti e raggi). Ogni ciocca parte dal cuoio capelluto, cade con un'onda, ha una svasatura verso le punte e raggi che si assottigliano. Per code e chignon ci sono percorsi con pesi propri (`hw`).
4. **Costruttore generico** `build_hair_locks(rig, head, spec_fn, z_chin)` (`chioma_ciocche.py`): crea l'oggetto `Hair` (calotta e tubi a 6 lati), i gruppi `head`/`hair` (il peso dell'osso dei capelli cresce sotto il mento) e il modificatore armature. Aiuti per i percorsi: `lock_wave`, `catmull`, `helix_path`, `loop_path`.
5. **Occhi.** Le ciocche davanti partono sopra le tempie, mai dalle righe del viso, altrimenti coprono gli occhi.
6. **Accessori sulla testa.** Una calotta più alta sotterra gli accessori (occhiali dell'Influencer): vanno alzati della differenza.
7. **Rilevamento del viso.** Tiara dorata e labbra falsano attaccatura e mento rilevati: si fissano le righe a mano nella ricetta e si controlla la mappa delle zone come immagine.
8. **Ossa.** `add_hair_chain` spezza l'osso `hair` in una catena di 3 ossa collegate e distribuisce i pesi lungo l'asse. Nella ricetta di animazione, `class_pose_post` fa seguire hair2 e hair3 a hair con un fattore di 0,45, così la chioma fluisce e non ruota rigida.
9. **Atlanti.** Si ricostruiscono con la pipeline di classe (`build_enemy_steps(only=[...])`, in background con un timer, per gruppi se cambiano solo alcune animazioni). I tempi con le ciocche sono 1,5–2 volte quelli del visual hull (circa 3 secondi a posa, 7–9 minuti per un atlante). I namespace del server Blender non persistono tra le chiamate: in ogni chiamata si rifanno gli `exec` dei file della pipeline.
10. **Controlli dopo ogni build.** Pixel opachi sul bordo delle celle (indicano taglio), confronto affiancato delle classi in 5 direzioni, test `enemy_frames`. A terra nella caduta le chiome lunghe possono uscire dalla cella: si corregge ruotando l'osso `hair` in quelle pose (esempio: Veloce, −25° nelle pose 6 e 7).
11. **Documentazione.** Ogni lezione va nella guida di progetto e in quella generica, in forma generica (vedi §4).

Regola dell'utente: le chiome devono seguire il proprio turnaround e distinguersi tra classi (memoria `classes-must-be-distinguishable`).

## 3. Cosa è specifico della protagonista

- **Modello e ricostruzione:** `Tools/blender/personaggio_modello.py` (`make_girl`, `build_hair` che oggi è il visual hull con colore, `build_front_hair` con le due ciocche frontali, `girl_face_rows` per attaccatura e mento, `paint_girl_scalp`), `Tools/blender/personaggio.blend`. Vedi `Docs/BLENDER.md` §8.
- **Non ricostruire il corpo approvato.** Gli stage `body`/`all` ripartono da `base_personaggio.blend` e non sono idempotenti sul modello già fatto: lavorare nel `.blend` corrente, sostituire solo `Hair`/`FrontHair` (come fa `rebuild_base_hair()` in `nemica_ciocche.py`, che rimuove i vecchi oggetti e chiama `build_hair_locks`).
- **Riferimenti visivi:** turnaround della protagonista in `Tools/blender/ref/` (viste ritagliate) e `Assets/ConceptArt`; chioma rossa voluminosa, costume turchese (`Docs/PROJECT_CONTEXT.md`, sezione "Protagonista").
- **Atlanti da rifare** (`Assets/Characters/Player/`): `player_spritesheet.png`, `player_diagonals_spritesheet.png`, `player_moving_throw.png`, `player_diagonals_moving_throw.png`, i quattro del corpo a corpo (`player_melee_spritesheet.png`, `player_diagonals_melee_spritesheet.png`, `player_moving_melee.png`, `player_diagonals_moving_melee.png`, celle da 80 px per la racchetta), i quattro del fischietto (`player_whistle_spritesheet.png`, `player_diagonals_whistle_spritesheet.png`, `player_moving_whistle.png`, `player_diagonals_moving_whistle.png`), `player_backwalk.png`, e il pianto `player_cry.png`. Gli script che li generano sono in `Tools/blender/`: `blender_pipeline.py` (`build_steps`, `build_diagonals`), `racchettone_*.py`, `fischietto_*.py`, `player_backwalk.py`, `player_contact_frames.py`, `abilita_animazione.py`. Controllare nel codice quali sono ancora validi e come si lanciano prima di rifare. `player_frames.tres` contiene regioni e velocità: non cambiare layout e dimensioni degli atlanti.
- **Punti delicati:** il lancio di spalle con la palla in mano sui capelli (`Docs/BLENDER.md` §12 e sezione "Palla in mano sui capelli"), il lancio a Ovest, i contorni delle braccia (§13), il bordo delle celle nelle pose a terra, la scenetta di game over (§16).
- **Backup:** prima di sovrascrivere gli atlanti salvare copie fuori dal progetto (nel progetto non vanno copie `_v2`, `_old`).

## 4. Dove trovare le informazioni

| Cosa | Dove |
| --- | --- |
| Procedimento generico delle chiome a ciocche, perché non il visual hull, scala, accessori, tempi | `C:\Users\stefa\.agent-knowledge\game-tools\references\blender.md`, sezione "Lock-based hair instead of a visual hull" |
| Catene di ossa per i capelli, personaggio più alto, ricerca di pose, cadute con appoggio a terra, accessorio che cade | stesso file, sezioni "Taller or slimmer variants…" e "Falls and lying poses…" |
| Codice generico riusabile | `C:\Users\stefa\.agent-knowledge\game-tools\scripts\blender\hair_locks.py`, `rig_helpers.py` (`stretch_z`, `lengthen_body`, `add_hair_chain`, `scale_hair_xy`), `arm_search.py` |
| Guida generale degli strumenti | `C:\Users\stefa\.agent-knowledge\game-tools\SKILL.md` (skill `game-tools`) e per Blender la skill `blender-skills` |
| Chiome del progetto: parametri di base, boss, Influencer, Veloce, Pesante, tempi degli atlanti | `Docs/BLENDER.md` §20 |
| Boss: modello, animazioni, caduta | `Docs/BLENDER.md` §19, `Docs/PIANO_BOSS.md` |
| Classi di nemica, ricette e pipeline | `Docs/BLENDER.md` §17 |
| Protagonista: modello, chioma attuale, stato approvato | `Docs/BLENDER.md` §8 |
| Occhi stabili e bordi delle braccia | `Docs/BLENDER.md` §13 |
| Racchettone e colpo | `Docs/BLENDER.md` §18; camminata all'indietro: §19 (Player) |
| Ragazzo: modello, pipeline, animazioni, scenetta con la boss | `Docs/BLENDER.md` §7 (modello e pipeline) e §19 (animazioni della scenetta con la boss, `ragazzo_scenetta.py`), `Docs/CODE_MAP.md` (sezione 10 e atlante del ragazzo) |
| Lato Godot: atlanti, SpriteFrames, raffica, test | `Docs/GODOT.md` §34, `Docs/CODE_MAP.md` (sezioni sprite e nemiche) |
| Concept, vincoli, stato dei punti di sviluppo, "silhouette delle classi" | `Docs/PROJECT_CONTEXT.md` (sezione "Protagonista"; punto 10.x sulla silhouette) |
| Piani con punti da riprendere | `Docs/PIANO_BOSS.md` §8, `Docs/PIANO_ARMI_GIOCATORE.md` §8 |
| Codice delle chiome | `Tools/blender/chioma_ciocche.py` (generico), `nemica_ciocche.py`, `boss_modello.py` (`boss_hair_spec`), `influencer_modello.py` (`influencer_hair_spec`), `veloce_modello.py` (`fast_hair_spec`), `pesante_modello.py` (`heavy_hair_spec`), `classi_modello.py` (stage `hair`, `add_hair_chain`), `classi_pipeline.py` (`class_pose_post`, `preview_group`) |

## 5. Ordine di lavoro per la protagonista

1. Leggere `Docs/CODE_MAP.md`, `Docs/PROJECT_CONTEXT.md` e le sezioni sopra; verificare che gli MCP `blender` e `godot-ai` siano collegati (altrimenti fermarsi e dirlo).
2. Chiedere conferma all'utente (vedi §1).
3. Scrivere `player_ciocche.py` generico come `nemica_ciocche.py` (parametri o ricetta, nessun valore cablato nella logica), con la ricetta della protagonista dal suo turnaround. Provarla nel `.blend` corrente.
4. Anteprima affiancata con `preview_group` o l'equivalente del Player, aperta in VS Code (`code --reuse-window`): chioma vecchia contro nuova in 8 direzioni, più la posa del lancio di spalle.
5. Dopo l'approvazione: salvare il `.blend`, aggiungere la catena di 3 ossa e il seguito dei capelli, rifare gli atlanti con le pipeline del §3 (in background, per gruppi), controllare bordi delle celle e lancio di spalle.
6. Eseguire i test (`enemy_frames` e quelli del Player), una prova in gioco con Godot AI e GIF delle animazioni principali aperte in VS Code.
7. Aggiornare `Docs/BLENDER.md` §8 e §20, `Docs/CODE_MAP.md`, `Docs/PROJECT_CONTEXT.md` (il punto sulla silhouette), la guida generica `references/blender.md` e gli script in `game-tools/scripts/blender/` per ogni lezione nuova. I commit li fa l'utente.

## 6. Anche il ragazzo

Il ragazzo va rivisto come le nemiche e la protagonista. Il motivo di partenza è un difetto che l'utente nota ancora: **uno sprite con un puntino rosa che spunta ogni tanto sopra di lui**. Non si risolve con un ritocco: il sospetto è che venga dal modello (e non dallo sprite), quindi si rivede il modello.

- **Cosa è noto.** Il puntino compare a tratti, sopra la testa (non è stato ancora individuato in quale animazione o direzione, né da quale oggetto). Cause da verificare, in ordine: geometria vagante o zone di colore sbagliate sulla testa o sui capelli dopo la proiezione del concept (`boy_classify` in `ragazzo_pipeline.py`); le perline della collanina; il timbro degli occhi o delle sopracciglia. Per trovarlo: render dello stesso fotogramma due volte (con e senza l'oggetto sospetto) e differenza tra le due immagini, come descritto nella sezione generica di `references/blender.md` sui pixel luminosi isolati, e ingrandimento a 4-6 volte della testa nelle otto direzioni.
- **Cosa rifare.** Verificare e rifare dal turnaround (`Assets/ConceptArt/Boyfriend/boyfriend_turnaround.png`) le parti che producono il difetto (testa, capelli corti e barba, collanina) senza ricostruire il corpo approvato: `make_boy()` riparte dal modello base e non è idempotente, quindi si lavora nel `ragazzo.blend` corrente sostituendo solo gli oggetti da rifare, come si fa per i capelli delle nemiche. I capelli del ragazzo sono corti: valutare se servono ciocche (`build_hair_locks` con una ricetta sua) o se basta correggere le zone di colore.
- **Atlante da rifare:** `Assets/Characters/Boyfriend/boyfriend_spritesheet.png` (1536×5120, celle 64×64, righe = animazione*8 + direzione) e `boyfriend_frames.tres`, con tutte le animazioni attuali: `idle` (6), `glance` (8), `admire` (8), `flex` (8), `walk` (8), `kiss` (14, con il ritorno in posizione ferma), e quelle della scenetta con la boss vincente, `kissed` (24), `walk_hand` (8), `hand_ready` (6), `hand_take` (8). In tutto circa 98 pose nelle otto direzioni, circa 5 secondi l'una: oltre otto minuti. Le animazioni extra stanno in `Tools/blender/ragazzo_scenetta.py` (`BOY_EXTRA`, aggiunte a `ANIMS`), che si carica dopo `ragazzo_pipeline.py` con `ragazzo.blend` aperto; `build_boyfriend(only=...)` è una sola chiamata e supera il tempo di una chiamata del server: si usa un generatore a lotti, una posa per `next()` (vedi `Docs/BLENDER.md` §19). Non cambiare layout e numero di fotogrammi: `test_enemy_classes` controlla i nomi e le direzioni delle animazioni usate dalla scenetta e il `.tres` ha le regioni di ogni fotogramma.
- **Ordine di lavoro:** anteprima affiancata (ragazzo vecchio e nuovo, otto direzioni) e via libera dell'utente (il ragazzo è un punto approvato); poi rifacimento dell'atlante; poi controlli (pixel opachi sul bordo delle celle, confronto con l'atlante precedente, il puntino non deve più comparire in nessun fotogramma), test `enemy_classes` ed `enemy_frames`, una prova della scenetta di game over con GIF aperte in VS Code, e documentazione (`BLENDER.md` §7 e §19, `CODE_MAP.md`, guida generica).
