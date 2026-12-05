# Piano: protezioni permanenti, tetto alla base nelle ondate, animazioni dei props

Piano di lavoro dei tre punti decisi dall'utente dopo le partite del 5 dicembre. Lo può eseguire Claude Code o Codex: la §0 descrive **come lavoro io**, perché chi continua faccia le stesse cose negli stessi modi. **Si aggiorna a ogni sotto-passo** (spunta e note appena finito, prima di iniziare il successivo).

Legenda: `[ ]` da fare, `[~]` in corso, `[x]` fatto.

## Indice

0. [Come si lavora (metodo comune, da leggere per prima)](#0-come-si-lavora-metodo-comune-da-leggere-per-prima)
1. [Animazioni dei props da rifare](#1-animazioni-dei-props-da-rifare)
2. [Protezioni permanenti per moralità e fedeltà](#2-protezioni-permanenti-per-moralità-e-fedeltà)
3. [Tetto del 50% alla base dall'ondata 6 alla 15](#3-tetto-del-50-alla-base-dallondata-6-alla-15)
4. [Ordine di esecuzione e chiusura](#4-ordine-di-esecuzione-e-chiusura)
5. [Decisioni prese](#5-decisioni-prese)

## Dove siamo

- Punti **2** e **3** sono definiti e pronti da eseguire (nessun codice ancora scritto). Si fanno **prima** del punto 1.
- Punto **1**: il movimento dei props è **spento** (`Scripts/prop_sway.gd` esce subito in `_ready`), perché sia lo shader vecchio sia una versione a scatti sono stati respinti dall'utente. I props restano fermi finché non si fa il rifacimento.

## 0. Come si lavora (metodo comune, da leggere per prima)

### Prima di toccare qualunque cosa

1. Leggere `AGENTS.md`, poi `Docs/CODE_MAP.md` (funzionamento tecnico) e `Docs/PROJECT_CONTEXT.md` (gioco, vincoli dell'utente), poi `Docs/PROSSIMI_PUNTI.md`. Per grafica e strumenti: skill `game-tools` (`C:\Users\stefa\.agent-knowledge\game-tools\SKILL.md`) e la guida del progetto (`Docs/GODOT.md`, `PIXELORAMA.md`, ...).
2. Verificare che gli strumenti che servono siano collegati (`godot-ai`, `pixelorama`, ...). Se manca uno, **fermarsi e dirlo all'utente**, non improvvisare con altri metodi.
3. I commit li fa l'utente. Non toccare `.vscode/settings.json`. Nel progetto restano solo risorse in uso, senza suffissi di versione (`_v2`, `_old`).
4. L'utente parla italiano e legge risposte brevi: dire che cosa è stato fatto, che cosa **non** è stato verificato e le scelte prese al posto suo, senza giri di parole.

### Come si cambia il comportamento del gioco (regole di numeri e bilanciamento)

1. **Prima la simulazione, poi il codice.** Per ogni regola numerica (ondate, prezzi, danni) si scrive una simulazione breve in Python (nello scratchpad, fuori dal progetto) che stampa la tabella per ondata. Si guarda la tabella e si correggono le percentuali *prima* di scrivere GDScript. Il GDScript riproduce la stessa logica; poi si stampa la stessa tabella da Godot e si confronta con quella della simulazione (devono coincidere).
2. **I valori stanno nei file di dati** (`Files/*.csv`), non nel codice. Le costanti di codice sono solo le regole (es. `BASE_FALLS_FROM_WAVE`). Se un valore deve essere ritoccato dall'utente, deve stare in un CSV.
3. **Tabella da mostrare all'utente** a fine lavoro: una riga per ondata con i numeri veri (non le percentuali del file), perché è lì che si vedono gli effetti.
4. **Test**: ogni regola nuova ha un test in `tests/` (`test_enemy_classes.gd`, `test_shop_items.gd`, ...) che la verifica **in catena** quando riguarda più ondate (come `test_counts_never_go_the_wrong_way_from_one_wave_to_the_next`).
5. Mai adattare un test solo per farlo passare: se un test fallisce, o il codice è sbagliato o la regola è cambiata (e allora si dice).

### Strumenti e trucchi verificati (non riscoprirli)

- **Test nell'editor:** `test_run(suite=...)` di Godot AI. Dopo aver modificato file: `filesystem_manage(op="scan")` prima. Gli **autoload** (es. `Formulas`) e le dipendenze `preload` restano in cache nell'editor: un test che li usa può vedere la versione vecchia fino al riavvio dell'editor. In quel caso verificare in un processo nuovo (vedi sotto) e dirlo all'utente. I test di `shop_items` e altri con `_in_editor()` vengono **saltati** nell'editor: non contano come verificati.
- **Processo Godot nuovo da riga di comando** (cache pulita, nessun editor): `C:\Godot\Godot_v4.7-stable_win64_console.exe --headless --path <progetto> -s <script.gd>`. Lo script `extends SceneTree`; gli autoload **non** esistono in `_init()`: usare `func _initialize()` con `await process_frame` in testa, e `load("res://...").new()` per istanziare gli script. Gli script di prova stanno nello scratchpad, non nel progetto. Per la tabella delle ondate c'è già `Tools/playtest/wave_mix_table.gd` (vedi §3), che stampa lo stato attuale. `--headless` non compila gli shader: non prova niente di grafico.
- **Avviare il livello headless** (`... --path . res://Scenes/level.tscn --quit-after 900`) serve a vedere errori di caricamento, ma **scrive una partita vuota nel registro playtest dell'utente** (`%APPDATA%\Godot\app_userdata\Beatch Slash!\playtest_log.txt`). Dopo ogni avvio (anche da `project_run` di Godot AI) togliere dal registro le righe aggiunte (si riconoscono dalla `RUN_START` più recente, con data di oggi, senza ondate), lasciando il file terminante con un a capo.
- **`game_eval` e screenshot in gioco** non funzionano se la finestra del gioco è in secondo piano ("main loop not advancing"). Non insistere: usare il processo headless per la logica e dire che il lato visivo non è stato provato.
- **Fine riga e codifica:** controllare se un file usa CRLF o LF (`grep -c $'\r' file`) e se il CSV ha il BOM prima di modificarlo; scrivere con Python (`open(..., newline='')`) o con lo strumento Edit, mai con redirezioni di shell che riscrivono tutto. I CSV (`enemy_classes.csv`, `item_list.csv`, `wave_mix.csv`) sono letti **per nome di colonna** (`enemy_classes.csv`) o per indice (`item_list.csv`, con il caricatore in `Scripts/upgrades_purchase.gd`): se si aggiunge una colonna, aggiornare il caricatore, i test dell'intestazione e `CODE_MAP.md`. Un CSV nuovo in `Files/` vuole il suo `.import` con `importer="keep"` (copiare quello di `enemy_classes.csv.import`).
- **Anteprime visive:** ogni cosa che si muove o si vede si mostra all'utente come **GIF aperta in VS Code** (`code --reuse-window <file>`), senza che lo chieda. Per gli sprite `game-tools/scripts/godot/spriteframes_gif.py` (`Docs/GODOT.md`).
- **Registro playtest:** a fine lavoro sui numeri, una partita dell'utente e `python Tools/playtest/summarize.py <log>`. La partita di riferimento prima di questi punti è `Docs/Playtests/partita_2026-12-05_ondata15.txt` (persa all'ondata 15; due partite sono confrontabili solo con le stesse impronte dei dati, riga `RUN_START`).

### Documenti da aggiornare a ogni cosa conclusa

`Docs/PROJECT_CONTEXT.md` (come funziona il gioco adesso: niente date, cronologia, «prima era così»), `Docs/CODE_MAP.md` (ogni dettaglio tecnico: nodi, file, costanti, segnali, test), le guide dello strumento usato e questo piano (spunte). Un punto sta in una sola categoria (idee future → aperti → in lavorazione → approvati). Se non cambia nulla di tecnico, verificare comunque che `CODE_MAP.md` sia ancora vero.

### Orchestrazione

- Thread principale (Opus, effort high): pianifica, decide, integra, fa il lavoro delicato (logica di `enemy_classes.gd`, `boyfriend.gd`, disegno dei props).
- Si delega a `implementer` (Sonnet) solo con una spec scritta (obiettivo, file consentiti, output atteso): voci di CSV, test, aggiornamento dei documenti. A `test-runner` (Haiku): lancio test e GIF. A `reviewer` (Opus): una revisione prima della chiusura.
- Mai due agenti sullo stesso file; **mai un subagente su Pixelorama, Blender o GIMP** (una sola istanza ciascuno). Il thread principale rilegge sempre l'output prima di spuntare.
- Gli script per gli strumenti restano **generici** (nessun percorso, colore o valore di progetto nella logica): i valori del progetto stanno in un file di parametri in `Tools/<strumento>/`, le funzioni riusabili in `C:\Users\stefa\.agent-knowledge\game-tools\scripts\<strumento>\`.

---

## 1. Animazioni dei props da rifare

**Che cosa vuole l'utente.** Oggi (e in due tentativi) il movimento era uno **spostamento di pezzi dello sprite**: sembra che l'immagine si sciolga. L'utente vuole **elementi che si muovono davvero**, ognuno a modo suo: l'ombrellone ruota un poco, le foglie si agitano, ombre e luci cambiano. **Non** lo stesso scatto a destra e a sinistra per tutti. Se serve, si cambiano del tutto gli sprite e si fa **ogni elemento a pezzi** invece di un disegno unico, così ogni parte è animata come si deve. L'animazione deve sembrare **fatta a fotogrammi in pixel art**, mai continua.

**Stato attuale.** I props sono disegnati a codice (`Tools/pixelorama/props_gen.py`: `palm`, `palm_crown`, `leaf`, `palm_trunk`, `bush`, `umbrella_open`, ...), impaccati in `Assets/Props/props_atlas.png` (640×286) con `props.json`, passati da Pixelorama (`props.pxo`), e le scene (`Objects/Props/<nome>.tscn`) sono scritte da `Tools/level/props_gen.py`. Il movimento era `Scripts/prop_sway.gd` + `Assets/Shaders/wind_sway.gdshader`: ora spento. Famiglie da animare: **11 palme** (`palm_tall_a/b/c`, `palm_lean_a/b`, `palm_bent_a/b`, `palm_young_a/b`), **7 ombrelloni aperti** (`umbrella_open_*`), **8 cespugli** (`bush_*`). Rocce, tronchi, botti, fiori, teli restano fermi (i fiori solo se l'utente lo chiede in seguito).

### Metodo (ridisegnare, non spostare)

1. **Scomporre il prop in parti che si muovono diversamente**, ognuna disegnata separata dal generatore:
   - palma: tronco fermo (al più una leggerissima curva diversa per fotogramma); chioma = ogni **fronda disegnata da sola** (`leaf(...)` con i suoi parametri: angolo, lunghezza, curvatura); noci ferme o con un minimo ondeggio.
   - ombrellone aperto: palo fermo; **calotta** a spicchi (ogni spicchio un poligono) che ruota di 1-2° intorno alla cima del palo; il bordo a smerli e le frange si agitano di più della calotta.
   - cespuglio: ciuffi/foglie separati, ognuno con la sua ampiezza; i più alti si muovono più dei bassi.
2. **Ridisegnare ogni fotogramma** con il generatore (stessi primitivi, `Cv`, palette, contorno `#3a1418`), variando i **parametri** della parte: fronda = angolo ±3-5° e punto di controllo della curva (la punta si piega), calotta = poligono ruotato e **rasterizzato di nuovo** (mai ruotare lo sprite già disegnato: sporca i pixel). Mai spostare i pixel di un disegno già fatto.
3. **Luci e ombre che cambiano:** tra i fotogrammi si sposta una chiazza di luce sui toni chiari della chioma e della calotta (rialzo di un tono su una fascia che scorre), e si scurisce il sotto delle fronde quando si abbassano. **L'ombra a terra si ricalcola per ogni fotogramma** proiettando il corpo di *quel* fotogramma (il generatore già lo fa), quindi si muove con le foglie.
4. **Ritmo da pixel art:** 4-6 fotogrammi per parte, 4-6 FPS, **cicli con una sosta** agli estremi (non un seno continuo). Ogni parte ha numero di fotogrammi e fase diversi. Ogni famiglia ha il suo carattere: palma alta = ondeggio lento e ampio delle fronde alte; palma giovane = più nervosa, ampiezze piccole; ombrellone = rotazione lenta della calotta con le frange che battono; cespuglio = fremito corto. Si legga la regola dell'utente sui movimenti ambientali: **piccoli, pochi gesti, solo la parte giusta** (memoria `natural-subtle-motion`).
5. **Ciclo comune per tenere l'ombra unica.** L'ombra è un solo sprite con alpha 97 (se due ombre si sovrappongono si scuriscono). Per non far esplodere le combinazioni di parti con fasi diverse: tutti i cicli hanno la **stessa lunghezza L** (es. L = 8 fotogrammi) e ogni parte usa `(t + offset_parte) mod L` con `offset_parte` **fisso per tipo di prop**; il corpo si compone con le parti, l'ombra è precalcolata per gli L fotogrammi composti. La fase di partenza è casuale **per istanza** (offset globale, da script), così le piante vicine non si muovono insieme. Variazione di velocità per istanza ±15%.
6. **Contratto dell'atlante:** celle uguali e stesso punto d'appoggio per tutti i fotogrammi (altrimenti l'animazione salta: `Docs/PIXELORAMA.md`, nota sul granchio `shell_crab_0..3`); alpha 0 / 97 / 255 (corpo / ombra, `Docs/GODOT.md` §9); materiali `ground_body.tres` e `ground_shadow.tres` come ora. Il tronco/palo e il `CollisionPolygon2D` (dal `footprint` di `props.json`) **non cambiano**.
7. **Struttura delle scene** (scrive `Tools/level/props_gen.py`, non a mano): per ogni prop animato un `AnimatedSprite2D` per le parti mobili del corpo (con `SpriteFrames` generato) e uno per l'ombra, in sincronia; il tronco/palo resta uno `Sprite2D`. Se l'atlante supera i 640×286, ingrandirlo o dividerlo (aggiornare `props.json`, i rettangoli e il controllo all'avvio di `props_gen.py`). Dopo un cambio di atlante: `python Tools/level/props_gen.py <radice> --scenes`.
8. **Costo:** prima e dopo, contare nodi e draw call nel `PlaytestLog` (`WAVE_PERF`: `draws_max`, `nodes_max`; oggi circa 120 e 750). Se i nodi crescono troppo, ridurre le parti per prop (la chioma in un solo sprite animato) o fermare le animazioni fuori schermo (`VisibleOnScreenNotifier2D`).
9. **Pulizia a lavoro finito:** togliere `Assets/Shaders/wind_sway.gdshader`, `Scripts/prop_sway.gd`, la tabella `SWAY` di `Tools/level/props_gen.py` e le righe `script`/`amplitude`/`speed`/`crown_from` dalle scene; riscrivere la voce «Vento sui props» di `CODE_MAP.md` e «Mondo vivo» di `PROJECT_CONTEXT.md`; aggiornare `Docs/PIXELORAMA.md` con le lezioni (e la guida generica della skill, in forma generica).

### Verifica (obbligatoria prima di integrare)

- Per **ogni famiglia** una GIF a 6× (corpo e ombra insieme, sfondo sabbia) aperta in VS Code. Controllare io: nessun salto di cella, nessun pixel che si sposta senza motivo, ogni parte con il suo moto, ombra coerente. Poi una prova a scala di gioco (4×) con screenshot.
- Solo dopo si integra nelle scene e si rigenera. Un'anteprima non basta: guardare anche le scene reali nel livello (dove le palme sono vicine e sovrapposte: la fase per istanza deve evitare l'ondeggio in coro).
- Se l'utente respinge lo stile, non si «corregge» con più spostamenti: si cambia la scomposizione.

- [ ] 1.1 Leggere i generatori dei tre tipi e fare l'elenco delle parti di ogni prop
- [ ] 1.2 Estendere `Tools/pixelorama/props_gen.py` (parti separate + parametri per fotogramma + ombra per fotogramma), generico, valori in un file di parametri
- [ ] 1.3 Palma alta (`palm_tall_a`) come prova: GIF, correzioni, approvazione dell'utente dello stile
- [ ] 1.4 Le altre palme, gli ombrelloni, i cespugli
- [ ] 1.5 Atlante, `props.json`, `Tools/level/props_gen.py --scenes`, prova in gioco, costo in nodi
- [ ] 1.6 Pulizia (shader, script, tabella `SWAY`), documenti, lezioni nelle guide

---

## 2. Protezioni permanenti per moralità e fedeltà

**Che cosa vuole l'utente.** Item a livelli, **permanenti** (non temporanei come Ombrellone e Settimana Enigmistica), che riducono il danno ricevuto da moralità e fedeltà, così alle ondate alte non si subiscono sempre 30-40 punti. Una scheda per la moralità e una per la fedeltà.

**Come funziona oggi.** `Scripts/boyfriend.gd`: `guard_shield` e `guard_health` (frazione di danno assorbita, 0,5 = metà) sono alzate da `_apply_bonus` per `effect == "guard"` e abbassate quando l'oggetto temporaneo scade; `calculate_health_values(damage)` fa `lost = ceili(damage * (1 - guard))` sulla barra attiva (prima la moralità, poi la fedeltà).

**Progetto.**

1. Due righe in `Files/item_list.csv` (categoria `Target`, `sub_category` `Shield` e `Health`), `effect` **nuovo** `armor`, `duration` 0, `bonus` 0,08, `max_purchases` 5 (come `max_shield`: una scheda con livelli, prezzo che cresce del 15% a livello con arrotondamento a 5), prezzo base 200 (→ 200, 230, 265, 305, 350 per barra), `min_wave` 5. Nomi, descrizioni e icone da **proporre all'utente** (le icone sono grafica nuova: Pixelorama, stesso stile delle altre in `Assets/Icons/`).
2. `boyfriend.gd`: due variabili nuove `armor_shield`, `armor_health` (frazione 0..0,40) alzate da `_apply_bonus` con `["armor", "Shield"]` / `["armor", "Health"]` (permanenti: nessuna scadenza, niente da togliere). La formula diventa **moltiplicativa**: `lost = ceili(damage * (1 - guard) * (1 - armor))`. Così un'Ombrellone a 0,5 sommato a 0,40 permanente dà 0,3 del danno (e non 0,1). Resta il minimo di 1 punto a colpo (`ceili`). Mettere la formula in una funzione **statica** (`Boyfriend.damage_taken(damage, guard, armor)`) per testarla senza la scena.
3. Il caricatore delle schede (`Scripts/upgrades_purchase.gd`) e `Item` non cambiano, se l'effetto `armor` entra solo come categoria `Target` già gestita; verificare che la descrizione con il numero di livello compaia come per `max_shield`. Controllare `Scripts/upgrades_purchase.gd` per gli effetti `Target` noti (`restore`, `max`, `guard`): `armor` va aggiunto dove si smistano.
4. `PlaytestLog` (`Scripts/Autoload/playtest_log.gd`): aggiungere `armor_morale` e `armor_loyalty` alla riga `WAVE_START` (oggi ci sono `guard_morale` e `guard_loyalty`); `Tools/playtest/summarize.py` legge le coppie chiave=valore, quindi le colonne nuove vanno aggiunte solo se si vogliono nelle tabelle.
5. **Test:** `tests/test_shop_items.gd` (righe del catalogo: id, effetto, prezzo, massimo, ondata di sblocco); un test di `Boyfriend.damage_taken` (nessuna protezione = danno intero; 0,5 e 0,40 insieme = 0,3; mai meno di 1; massimo 0,40 rispettato).
6. **Verifica:** con `game_eval` (o uno scenario di debug temporaneo, poi ripulito) impostare le protezioni e far arrivare un attacco di 10: aspettarsi 6 con 0,40. Poi una partita dell'utente e confronto con `partita_2026-12-05_ondata15.txt` (obiettivo: la moralità persa per ondata alle ondate 14-15 scende in modo sensibile; la morte non deve più arrivare in 20 secondi).
7. Documenti: tabella degli oggetti in `PROJECT_CONTEXT.md` (sezione negozio) e `CODE_MAP.md` (`boyfriend.gd`, catalogo).

**Da confermare con l'utente prima di fissare:** i numeri (8% × 5 livelli, prezzo 200, sblocco all'ondata 5), i nomi e le icone.

- [ ] 2.1 Proposta di nomi/descrizioni/icone e numeri all'utente
- [ ] 2.2 CSV, `boyfriend.gd` (formula statica e variabili), smistamento dell'effetto, log
- [ ] 2.3 Test, verifica in gioco, documenti

---

## 3. Tetto del 50% alla base dall'ondata 6 alla 15

**Che cosa vuole l'utente.** Dall'ondata 6 fino a quando arrivano le classi forti (Surfista e MILF all'ondata 16, Bagnina alla 21) le nemiche base sono **al massimo il 50% del totale**, mai di più; il resto è Pesante, Veloce e Influencer (dalla 10). Esempio dell'utente: all'ondata 10 al massimo metà sono base. Le regole già in gioco restano (classi forti mai in calo; Veloci, Pesanti e Influencer mai in calo finché non arrivano le forti, poi calano piano; base che cala; ondata 30 senza base e senza le tre classi deboli). Fonte: `Scripts/enemy_classes.gd`, `wave_counts`; quote in `Files/wave_mix.csv`.

**Progetto.**

1. Due costanti in `enemy_classes.gd`: `BASE_MAX_SHARE = 0.5` e `BASE_MAX_FROM_WAVE = 6`. In `wave_counts`, nelle ondate `>= BASE_MAX_FROM_WAVE` **senza** classi di `ROUND_UP_IDS` attive, il tetto della base è `floori(total * BASE_MAX_SHARE)` (`total` = nemiche **non boss** dell'ondata: è la base di calcolo di tutte le quote; le boss non contano). Se la base calcolata lo supera, l'eccesso va **alle classi che possono crescere** con lo stesso criterio che c'è già per `BASE_FALLS_FROM_WAVE` (il divario maggiore tra quota esatta e conteggio): in quelle ondate sono Veloci, Pesanti e Influencer. Unificare in un solo calcolo `cap = min(tetto 50%, base dell'ondata prima se wave >= BASE_FALLS_FROM_WAVE)`.
2. **Decisione di progetto da applicare (e da dire all'utente):** con `BASE_FALLS_FROM_WAVE` a 10 (oggi) la base resta ≤ 3 dall'ondata 10 alla 15 (23% all'ondata 15: troppo poca, Veloci e Influencer prendono quasi tutto). Con `BASE_FALLS_FROM_WAVE = 16` la base segue il tetto del 50% fino alla 15 (arriva a 6 su 13) e solo dalla 16 non cresce più. **Si imposta 16.**
3. Le quote di `wave_mix.csv` non cambiano: le nemiche in più rispetto alla quota vanno a Veloci, Pesanti e Influencer secondo la regola del divario.
4. **Numeri attesi** (non boss; base / Veloci / Pesanti / Influencer; con `BASE_FALLS_FROM_WAVE = 16`):

| Ondata | Totale | Base | Veloci | Pesanti | Influencer | % base |
|---|---|---|---|---|---|---|
| 6 | 7 | 3 | 2 | 2 | 0 | 43% |
| 7 | 7 | 3 | 2 | 2 | 0 | 43% |
| 8 | 8 | 4 | 2 | 2 | 0 | 50% |
| 9 | 9 | 4 | 3 | 2 | 0 | 44% |
| 10 | 9 | 3 | 3 | 2 | 1 | 33% |
| 11 | 11 | 4 | 3 | 2 | 2 | 36% |
| 12 | 11 | 4 | 3 | 2 | 2 | 36% |
| 13 | 12 | 5 | 3 | 2 | 2 | 42% |
| 14 | 13 | 6 | 3 | 2 | 2 | 46% |
| 15 | 13 | 6 | 3 | 2 | 2 | 46% |
| 16 | 15 | 6 | 3 | 2 | 2 | 40% (+1 Surfista, +1 MILF) |

   All'ondata 10 la base è 3 su 9 (non 4) perché l'Influencer entra e le altre classi non possono calare. Dalla 16 in poi i numeri sono quelli già in gioco, con la base che cala da 6 a 3. Attenzione: all'ondata 6 si passa da «5 base e 2 speciali» a «3 base e 4 speciali»: è più difficile di prima; l'utente lo ha chiesto, ma dirglielo nel resoconto.
5. **Come produrre la tabella:** `Tools/playtest/wave_mix_table.gd` stampa per ondata il piano calcolato da `EnemyClasses.wave_counts` in catena; va confrontata con la simulazione Python (stessa logica) prima di dichiarare finito.
6. **Test** (`tests/test_enemy_classes.gd`): nel test in catena `test_counts_never_go_the_wrong_way_from_one_wave_to_the_next` aggiungere: dalla 6 alla 15 `counts.base * 2 <= total non boss` (con `total` ricalcolato come nel test); `BASE_FALLS_FROM_WAVE` a 16 nelle verifiche «la base non cresce»; i test esistenti con `previous = {}` non cambiano.
7. Documenti: `PROJECT_CONTEXT.md` (paragrafo «Classi di nemiche», che già descrive le regole: aggiungere il tetto) e `CODE_MAP.md` (`wave_counts`, costanti).

**`Tools/playtest/wave_mix_table.gd`** (script di prova generico, già nel progetto): stampa `wave total boss | base fast heavy infl surf milf lifeg` per le ondate 1-30 chiamando `EnemyClasses.wave_counts(w, totale - boss, previous)` in catena, con `Formulas.calculate("enemies", w, 3)` (3 = `base_enemy_number` di `level.gd`). Si lancia con il comando headless di §0.

- [ ] 3.1 Simulazione Python con il tetto, tabella confermata
- [ ] 3.2 Codice (`wave_counts`, costanti, `BASE_FALLS_FROM_WAVE = 16`); `wave_mix_table.gd` c'è già
- [ ] 3.3 Test, tabella da Godot uguale alla simulazione, documenti, tabella all'utente

---

## 4. Ordine di esecuzione e chiusura

1. **Punto 3** (il più piccolo e già definito), poi **punto 2** (la prossima cosa secondo l'utente), poi **punto 1** (il più lungo, a più passi, con approvazione dello stile sulla prima palma).
2. Dopo i punti 2 e 3, **una partita dell'utente** con `PlaytestLog`, e il confronto con `Docs/Playtests/partita_2026-12-05_ondata15.txt` prima di toccare altri numeri (Veloci, prezzi). L'utente ha detto di **lasciar perdere** l'abbassare il danno o la frequenza della Veloce.
3. Chiusura di ogni punto: revisione `reviewer` sul diff, test, aggiornamento dei documenti, rimozione del punto da `PROSSIMI_PUNTI.md` e passaggio in `PROJECT_CONTEXT.md` come stato attuale.

## 5. Decisioni prese

- Le protezioni permanenti sono **a livelli** (una scheda per barra, come i massimi) e **in percentuale** (una riduzione fissa a colpo azzererebbe le Veloci e quasi non toccherebbe le Pesanti).
- Il danno ricevuto resta con il minimo di 1 per colpo; protezioni temporanee e permanenti si **moltiplicano**.
- Il tetto del 50% alla base vale per le nemiche **non boss** dell'ondata; le boss non entrano nelle quote.
- La base cala sempre dopo l'ondata 16; fino alla 15 segue il tetto del 50%.
- Le animazioni dei props si **ridisegnano a pezzi, a fotogrammi**: niente più spostamenti di parti di un'immagine, niente shader che deformano, ognuno il suo moto.
- La vincitrice del game over: se l'ultima a colpire è una boss vince lei; altrimenti, con una o più boss vive, si sceglie a caso una boss e poi 50 e 50 tra lei e la nemica che ha colpito (già in gioco, `_pick_winner` in `game_over_sequence.gd`).
