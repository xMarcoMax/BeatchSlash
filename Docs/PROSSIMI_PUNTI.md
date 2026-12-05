# Prossimi punti

Punti decisi o proposti dall'utente, **da riprendere dall'alto**. Ogni punto ha una riga «Dove» con i documenti e i file da leggere. Quando un punto viene fatto si scrive in `PROJECT_CONTEXT.md` (e `CODE_MAP.md` per la parte tecnica) e si cancella da qui. Questo è l'unico file di piano: i vecchi piani separati non esistono più.

## Come riprendere in una nuova chat

1. `AGENTS.md` (regole fisse), poi `Docs/CODE_MAP.md` (come funziona il codice) e `Docs/PROJECT_CONTEXT.md` (come funziona il gioco e stato dei punti; le nuove classi sono descritte nella sezione 3).
2. Prima di usare uno strumento: skill `game-tools` (`C:\Users\stefa\.agent-knowledge\game-tools\SKILL.md`, guide generiche in `references/`, script generici in `scripts/`) e la guida del progetto: `Docs/GODOT.md`, `Docs/BLENDER.md`, `Docs/PIXELORAMA.md`, `Docs/GIMP.md`, `Docs/LMMS.md`, `Docs/BFXR.md`. Per Blender anche la skill `blender-skills`.
3. Le lezioni nuove vanno **sia** nella guida del progetto **sia**, in forma generica, nella guida della skill (e negli script generici, se serve codice).
4. Prove in gioco senza giocare: `game_eval` (`Docs/GODOT.md` §35 e guida generica `godot.md`), GIF degli sprite (`Docs/GODOT.md` §32), registro delle partite `PlaytestLog` (`Docs/GODOT.md` §30, `Docs/CODE_MAP.md` §4), letto con `python Tools/playtest/summarize.py <file> [--events]`.

## Stato di fine sessione (per riprendere)

- Fatti e in gioco, in attesa di valutazione: Surfista, MILF, Bagnina (sprite, animazioni, righe del catalogo, prove in gioco; bacio a distanza e morte della Bagnina approvati dall'utente), nemica base con l'attaccatura senza «cuffia», ondata massima 30 con vittoria provvisoria. Sorgenti e procedura: `Docs/BLENDER.md` §23; codice: `Docs/CODE_MAP.md` §9 e §18; descrizione: `Docs/PROJECT_CONTEXT.md` §3 e §10.2.
- **Da fare, in quest'ordine:** animazioni di `blush` e `sad` del punto 0d a partire dai riferimenti (piano in `Docs/PIANO_POSE_REAZIONI.md`), poi il punto 0 e il bilanciamento complessivo (punto 1, dopo una partita di test dell'utente con `PlaytestLog`).
- **Regole dell'utente emerse in questa sessione** (anche in `Docs/BLENDER.md` §23): capelli al millimetro dal turnaround e dalla posa, mai calotta/«cuffia» (ciocche dall'attaccatura); animazioni d'attacco dall'immagine della posa, corpo naturale come in idle con movimento sensuale, mai rigido né piegato di lato, nessun gesto che ricordi un altro (assistente di volo, squat/twerk); cadute caratteristiche di ogni classe, senza agitazione veloce né arti sollevati a terra; la Bagnina è una boss in piccolo (due righe del catalogo, o solo da vicino o solo da lontano); il nome è MILF.
- **Procedura per rifare un gruppo di un atlante:** aprire `Tools/blender/<classe>.blend`, `exec` di `blender_pipeline.py`, della ricetta `<classe>_modello.py`, di `nemica_pipeline.py` e `classi_pipeline.py`, poi `build_enemy_steps(only=('gruppo',))` consumato da un `bpy.app.timers` (sorgente per il punto 0d); niente `time.sleep` dentro Blender (blocca la build). Poi: controllo dei bordi delle celle, `filesystem_manage(op="scan")`, GIF (`game-tools/scripts/godot/spriteframes_gif.py`, aperte con `code --reuse-window`), e se cambiano i fotogrammi dei cuoricini aggiornare `kiss_from` e `attack_frames` in `Files/enemy_classes.csv`. Nelle suite dell'editor la cache statica di `EnemyClasses` resta vecchia dopo una modifica al CSV: toccare `Scripts/enemy_classes.gd` e rifare lo scan.
- **Prove in gioco:** `Docs/GODOT.md` §36 (nascita delle classi con `game_eval`, ragazzo quasi immortale). I 4 test che falliscono (`shop` ×3, `ground_shadows` ×1) erano già rotti prima.

## Decisioni già prese (non rimetterle in discussione)

- **Ondata massima per livello: 30**, schermata di vittoria provvisoria e tre nuove classi (Surfista 15, MILF 20, Bagnina 25) sono in gioco: stato e descrizioni in `Docs/PROJECT_CONTEXT.md` (sezioni 3 e 10.2). Resta da fare il vero design della schermata di vittoria.
- **Il jingle di inizio ondata con boss** è fatto e in gioco (LMMS, stessa frase in minore e più lenta, `Assets/Sfx/wave_start_boss.wav`); l'avviso scritto d'arrivo della boss (`Scripts/boss_banner.gd`) c'è già. Esito dell'ascolto del jingle: da chiedere all'utente.

## 0. Avviso d'arrivo della boss: cambiare posizione

Oggi la scritta («Attenzione, sta arrivando una delle regine della spiaggia!») sta in alto, sotto la banda dell'HUD, e all'utente non piace così in alto. L'animazione (dissolvenza con piccolo «pop», 2,6 s di permanenza, dissolvenza d'uscita) va bene: spostare la scritta **verso il centro dello schermo**. Valutare insieme se serve altro (sfondo, cornice, icona). *Dove:* `Scripts/boss_banner.gd` (`TOP_MARGIN`, ancoraggi di `_label`), `Docs/CODE_MAP.md` (voce «Avviso della boss»), `Docs/PROJECT_CONTEXT.md`. Da vedere come GIF in VS Code dopo la modifica (stessa cattura del livello vero con `Engine.time_scale` basso, `Docs/GODOT.md`, sezione «Vedere un effetto disegnato dal gioco senza giocare»).

## 0d. Pose di reazione delle nemiche (`blush` e `sad`, ricostruzione in Blender)

**Piano di implementazione, con lo stato dei lavori: `Docs/PIANO_POSE_REAZIONI.md`** (si aggiorna a ogni passo e si cancella a fine lavori). Qui sotto la specifica.

**Dove si usano.** `blush`: scenetta di game over (riceve il bacio) e abilità Fischietto (tutte le nemiche vive ferme che arrossiscono in ciclo, per 3-10 s, rivolte alla protagonista); deve quindi essere un gesto piccolo, leggibile a 64 px, che regge la ripetizione e si chiude senza salti, anche con più nemiche insieme. `sad`: scenetta di game over quando la nemica perde. Base e boss hanno già tutte le loro pose in gioco e non si rifanno.

**Riferimenti.** Un PNG per animazione in `Characters/Enemy/ReactionPoses/` (`enemy_<classe>_blush.png`, `enemy_<classe>_sad.png` per `heavy`, `fast`, `influencer`, `surfer`, `milf`, `lifeguard`): mostrano il fotogramma chiave, non vanno copiati né ritagliati (si ricostruisce). Prompt in `Tools/concept/enemy_reaction_poses_prompts.json` (stile e proporzioni dalla posa di flirt, turnaround solo per identificare il personaggio). Le dodici immagini delle sei classi sono pronte e coerenti con le descrizioni qui sotto (le `sad` di Pesante e Bagnina sono in piedi). Le immagini di base e boss (`enemy_base_*`, `enemy_boss_*`) restano nella cartella per uniformità con le altre: le loro animazioni sono già in gioco e non si rifanno.

**Regole.** Corpo naturale come in idle con movimento morbido; nessun gesto che ricordi altro (assistente di volo, squat); movimenti piccoli e pochi, prima come GIF; capelli fedeli alla posa, mai calotta; ogni classe riconoscibile; a terra niente arti sollevati; gli accessori (telefono, tavola, salvagente) si muovono con la mano che li tiene; gli occhiali dell'Influencer restano sempre sulla testa; nessun cuoricino o simbolo disegnato.

**Pesante.** *blush* «ma proprio io? hai davvero scelto me?»: peso che passa piano da un piede all'altro (dondolio del bacino, un secondo per lato), mano destra aperta al centro del petto che preme appena a ogni ciclo, sinistra sul nodo del pareo, spalle un po' alzate, testa inclinata che cambia lato a ogni dondolio, occhi spalancati e incerti, piedi fermi. *sad* in piedi, niente posa seduta: leggermente curva, peso su una gamba e spalle cadenti, con il dorso della mano destra si asciuga l'occhio destro (nessuna lacrima), la sinistra stringe il nodo del pareo, testa china e inclinata, bocca piccola all'ingiù, ogni tanto un sussulto di spalle da tirata su col naso.

**Veloce.** *blush* a saltelli a intervalli: sulle punte, pugni uniti sotto il mento, gomiti stretti; ciclo lungo con breve pausa e leggero tremito, due saltelli sul posto (piedi staccati, punte tese), di nuovo pausa; il codino vola su a ogni salto e ricade in ritardo; immagine all'apice del saltello. *sad*: in piedi a testa china verso i piedi, mani intrecciate dietro la schiena, spalle cadenti, la punta del piede destro disegna lenti cerchi nella sabbia, peso sulla sinistra, codino floscio, un sospiro per ciclo.

**Influencer.** *blush*: peso su una gamba, anche inclinate; il telefono rosa davanti alla metà inferiore del viso (dal naso in giù), occhi sopra, mano sinistra sulla guancia; il telefono si abbassa e rialza come per sbirciare, spalle strette, testa che dondola appena. *sad*: curva, testa china, telefono in entrambe le mani all'altezza del petto, sguardo basso; scorrimento su e giù **ben leggibile** (il telefono sale e scende di qualche centimetro tre volte di fila, poi pausa con sospiro e di nuovo), broncio piccolo, occhi mezzi chiusi.

**Surfista.** *blush*: tavola turchese piantata in verticale davanti al suo lato sinistro, tenuta dalla mano lontana, a farle da schermo; con la mano vicina si mette dietro l'orecchio una ciocca bagnata (sale, la ciocca ricade, ripete lento); sguardo di lato, sorriso imbarazzato, spalle che si alzano appena, peso da una gamba all'altra. *sad*: se ha la tavola già piantata (stato dell'attacco) la riprende, poi con l'idle (tavola in mano) si volta nella direzione fissa, poi la pianta (animazione `plant`) e, al partire della `sad`, appoggia la fronte alla tavola con un braccio che la abbraccia e l'altro che pende; ciclo con respiro lento e capelli bagnati in avanti. Non segue il ragazzo e guarda sempre in basso: direzione fissa, di profilo a destra come nell'immagine (decisione dell'utente). Cosa è animazione e cosa è codice (`enemy.gd`, `update_animation`, `game_over_pose`) da valutare dopo la posa.

**MILF.** *blush*: anca in fuori, peso su una gamba, l'altro piede incrociato davanti; mano destra aperta che ventaglia il viso a piccole onde rapide, sinistra che rimette una ciocca ramata dietro l'orecchio; mento basso, occhi alzati verso di lui, sorriso lusingato, testa che dondola appena; composta ma colta di sorpresa. *sad* «ah me tapina!»: prima scuote piano la testa da un lato all'altro due volte, occhi chiusi («tsk tsk»), poi dorso della mano destra sulla fronte e testa e schiena inclinate indietro (posa da diva svenevole), labbra socchiuse, mano sinistra sul fianco, peso su una gamba, posa tenuta con lieve ondeggiamento e respiro. Capelli fedeli al turnaround, non al volume dell'immagine della `sad`.

**Bagnina.** *blush* soprattutto imbarazzo con un velo di orgoglio (visibile solo in un angolo del sorriso): ginocchia vicine, peso su una gamba, anca appena accennata, spalle raccolte; entrambe le mani torcono la punta della treccia davanti al petto, gomiti al corpo, niente mano sul fianco; testa inclinata in basso, mento non alzato, sguardo di sbieco dal basso delle ciglia, piccolo sorriso a bocca chiusa, rossore marcato su guance e naso, ogni tanto uno sguardo altrove; non si copre il viso. *sad* in piedi, niente posa seduta: spalle un po' cadenti, peso su una gamba; tiene il fischietto d'argento sulla sua cordicella fra clavicola e petto, vicino alla treccia, e lo guarda abbattuta giocandoci con entrambe le mani, come chi si gira i pollici (la posa viene dall'immagine, il movimento è questo), testa china e inclinata, piccolo broncio, un sospiro per ciclo; treccia sulla spalla e salvagente appeso all'anca.

**Realizzazione.** Fasi, ordine, controlli e parametri di pipeline sono nel piano. Nessuna posa seduta, quindi nessun gruppo di ingresso a parte salvo che serva alla Surfista. *Dove:* `Docs/BLENDER.md` §17-§23, `Docs/PROJECT_CONTEXT.md` (scenetta di game over, Fischietto), `Docs/CODE_MAP.md` §7 e §9. A lavoro fatto, la descrizione passa in `PROJECT_CONTEXT.md` e la parte tecnica in `CODE_MAP.md`.

## 1. Bilanciamento complessivo (dopo una nuova partita dell'utente)

Quadro dell'ultima partita (game over all'ondata 24): poco danno fino all'ondata 14, poi le Veloci portano la moralità a zero e la partita è tesa fino alla fine; crollo improvviso all'ondata 24 (400 punti persi in 20 secondi con fino a 16 nemiche attorno); le boss pesano poco; le abilità si comprano tardi (ondata 13) e si usano poco; l'economia regge (si spende quasi tutto a ogni pausa). Va tarato sul massimo di 30 ondate e sulle nuove classi (Surfista a 15, MILF a 20, Bagnina a 25, con valori di prima taratura in `Files/enemy_classes.csv`). Obiettivi di taratura già scritti nel contesto: moralità persa 20-40% per ondata dalla 10, fedeltà toccata verso la 20. Si parte da una nuova partita dell'utente con `PlaytestLog`.

*Dove:* `Docs/PROJECT_CONTEXT.md` §10.2 («Taratura di difficoltà ed economia») e §10.3 («Bilanciamento»); partite di riferimento in `Docs/Playtests/` (`partita_2026-12-05_ondata15.txt`: persa all'ondata 15, con il sorteggio casuale delle classi e prima delle quote per ondata), `Tools/playtest/summarize.py`; `Scripts/Autoload/Formulas.gd` (crescita delle nemiche), `Files/enemy_classes.csv`, `Files/item_list.csv`, `Files/abilities.csv`.

## 1b. Composizione delle ondate: da tarare con una partita

Il sistema a percentuali per ondata (`Files/wave_mix.csv`) è in gioco con una prima taratura, con le regole di crescita e calo descritte nella sezione 3 del contesto. Da guardare in una nuova partita con `PlaytestLog`: le quote, `BASE_FALLS_FROM_WAVE` (10) e `ROUND_UP_IDS` in `Scripts/enemy_classes.gd`.

*Dove:* `Docs/PROJECT_CONTEXT.md` (sezione 3, classi di nemiche), `Docs/CODE_MAP.md` §9, `Files/wave_mix.csv`, `Scripts/enemy_classes.gd` (`wave_counts`, `draw`).

## 1c. Tre boss all'ondata 30 (idea dell'utente)

All'ondata 30, la finale, tre boss: una per tipo (da vicino e da lontano) e una terza speciale, che oltre ad attaccare fa qualcosa di particolare (da definire con l'utente). Le boss restano fuori dal limite di nemiche a schermo. Oggi `EnemyClasses.boss_count` dà 2 boss dalla 20 in poi.

*Dove:* `Scripts/enemy_classes.gd` (`boss_count`, `pick_boss`), `Scripts/level.gd` (`spawn_enemy`), `Files/enemy_classes.csv`.

## 1d. Piano di tre punti: protezioni permanenti, tetto del 50% alla base, animazioni dei props

Decisi dall'utente il 5 dicembre; il piano completo, con il metodo di lavoro da seguire, sta in `Docs/PIANO_PROPS_PROTEZIONI_ONDATE.md` (ordine: tetto del 50% alla base dall'ondata 6 alla 15, protezioni permanenti a livelli per moralità e fedeltà, poi il rifacimento delle animazioni dei props a pezzi e a fotogrammi). I props sono fermi finché non si rifanno.

*Dove:* `Docs/PIANO_PROPS_PROTEZIONI_ONDATE.md`.

## Da far valutare all'utente (niente da costruire)

- Surfista, MILF e Bagnina (modelli, GIF di ogni animazione, comportamento in gioco), nemica base con la nuova attaccatura, ondata finale 30 e schermata di vittoria provvisoria.
- Vento sui cespugli: finora solo simulato e provato in gioco senza errori, mai visto in movimento.
- Gesti di riposo del ragazzo e mare vivo.
- Jingle di inizio ondata con boss (nuova versione LMMS).
- Avviso scritto d'arrivo della boss: animazione approvata a grandi linee, posizione da cambiare (punto 0).
