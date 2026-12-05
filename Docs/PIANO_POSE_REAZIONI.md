# Piano di implementazione: pose di `blush` e `sad`

Piano di lavoro del punto 0d di `PROSSIMI_PUNTI.md` (specifica di ogni posa, regole e riferimenti stanno lì). **Si aggiorna a ogni minimo passaggio** (appena finito un sotto-passo, prima di iniziare il successivo), perché se si raggiunge il limite settimanale si riparte da qui senza perdere nulla. **Si cancella quando tutto è completato**, insieme al rimando in `PROSSIMI_PUNTI.md`. Quando un passo è finito, ciò che ne risulta sul gioco va in `PROJECT_CONTEXT.md`, il funzionamento tecnico in `CODE_MAP.md`, le lezioni in `BLENDER.md` (§23) e nella guida generica `blender.md` della skill.

Legenda: `[ ]` da fare, `[~]` in corso, `[x]` fatto. Le GIF non richiedono più l'approvazione dell'utente (vedi «Decisioni prese»): `[x]` significa fatto, GIF generata e controllata da me.

## Indice

0. [Dove siamo (da leggere per prima, per ripartire)](#0-dove-siamo-da-leggere-per-prima-per-ripartire)
1. [Orchestrazione: chi fa cosa, subagenti, modelli](#1-orchestrazione-chi-fa-cosa-subagenti-modelli)
2. [Metodo (valido per ogni animazione)](#2-metodo-valido-per-ogni-animazione)
3. [Fase 0: preparazione della pipeline](#3-fase-0-preparazione-della-pipeline)
4. [Fase 1: le sei classi](#4-fase-1-le-sei-classi)
5. [Fase 2: logica di gioco della Surfista](#5-fase-2-logica-di-gioco-della-surfista)
6. [Fase 3: chiusura](#6-fase-3-chiusura)
7. [Limite settimanale: registro di consumo](#7-limite-settimanale-registro-di-consumo)
8. [Decisioni prese](#8-decisioni-prese)
9. [Per riprendere in una nuova chat](#9-per-riprendere-in-una-nuova-chat)

## 0. Dove siamo (da leggere per prima, per ripartire)

**Aggiornare questa sezione a ogni sotto-passo concluso.**

- **Fase in corso:** correzioni della Surfista chieste dall'utente dopo le GIF (tutte le altre classi approvate):
  1. `sad`: dopo aver appoggiato la fronte accarezza la tavola come consolazione (mano sinistra su e giù sulla faccia della tavola) — l'utente l'ha chiamata «Bagnina», ma descrive la Surfista;
  2. idle (e camminata) in direzione ovest: la tavola portata sembra piatta e si allunga e accorcia di qualche pixel → orientamento fisso (segue solo la posizione della mano) e inclinazione rivista;
  3. morte: le braccia partono alte e poi la destra sparisce → braccia visibili per tutta la caduta, la destra ricade sopra il viso e ci resta, la sinistra come ora;
  4. morte: la tavola deve stare separata da lei (vista sud) → cade all'indietro (alla sua sinistra le finirebbe sotto il corpo, verso l'esterno esce dalla cella).
- **Ultimo passo concluso:** Surfista: tavola portata sotto il braccio sul bordo (`CARRY_TILT` −90, utente), rifatti `walk`, `idle`, `plant`, `sad_in`; dita sulla tavola come passaggio di pixel (`held_object_fingers.py`, ricetta `Tools/pixelorama/surfista_dita.json`, `Docs/PIXELORAMA.md` §15) con filtro sul polso dopo che la prima versione faceva strisce di pelle dalle gambe (utente). Regola dell'utente salvata: le correzioni di pochi pixel si fanno sullo sprite (Pixelorama/GIMP/script), annotandole, non rifacendo il modello.
- **Log dei playtest ampliato** (richiesta dell'utente, `playtest_log.gd` + `summarize.py`, documentato in `CODE_MAP.md`): `last_attacker` e vive per classe nel `GAME_OVER`, nate/vive a fine ondata/vita/moralità e fedeltà tolte per classe, `WAVE_PERF`, impronta dei dati nel `RUN_START`, effetto del Fischietto. Verificato su una prova breve (ondata 1 completa: tutte le righe presenti e lette da `summarize.py`); nessuna prova in gioco è stata fatta per la Fase 3, per scelta dell'utente («lascia perdere questi test»).
- **Prossimo passo esatto:** playtest dell'utente con il log nuovo; poi bilanciamento e punto 0 (avviso della boss); i test della Fase 3 si rilanciano dall'editor ricaricato.
- *(testo precedente)* valutazione dell'utente sulle GIF della Surfista (approvate); poi Fase 3 (riavvio editor e `test_enemy_classes`, prova con ogni classe vincitrice e Fischietto, `reviewer`, cancellazione del piano e del punto 0d).
- **Stato git alla partenza:** commit `285a87a` («preparazione sad e blush»), albero pulito.
- **Note da portare avanti:** i ganci in `classi_pipeline.py` sono una modifica di due righe: fatta direttamente dal thread principale invece che da `implementer` (regola «modifica piccola: non delegare»).

## 1. Orchestrazione: chi fa cosa, subagenti, modelli

### Orchestratore

**Il thread principale: Opus, effort high** (con `/model` se la sessione parte su un altro modello). Pianifica, modella le pose in Blender, decide, integra e rilegge ogni risultato dei subagenti prima di spuntare un passo. Aggiorna questo piano. Se il consumo settimanale preoccupa, l'effort si abbassa a medium per Fase 0 e documenti, **mai** per le pose.

### Cosa resta sempre al thread principale

- Tutto il lavoro con **Blender, Pixelorama e GIMP**: ogni strumento ha una sola istanza, quindi mai due agenti insieme su uno di essi, e i subagenti non li toccano.
- Posa dall'immagine, brief, ricetta `<classe>_animazioni.py`, scelta di fotogrammi e FPS, controllo visivo delle GIF.
- Fase 2 (logica della Surfista in `enemy.gd` e `game_over_sequence.gd`): codice delicato.
- Integrazione dei risultati, controllo dei diff dei documenti, aggiornamento del piano.

### Cosa si delega, a chi, con quale effort

| Compito | Agente | Modello / effort | Quando |
|---|---|---|---|
| Ganci `class_blush*` / `class_sad*` in `classi_pipeline.py`, scheletro delle tre ricette mancanti, taglio dell'atlante vecchio | `implementer` | Sonnet, medium | Fase 0, con spec scritta dal thread principale |
| Confronto pixel fra atlanti (non regressione), controllo bordi delle celle, `filesystem_manage(op="scan")` | `test-runner` | Haiku, low | Dopo ogni build di atlante |
| Generare le GIF (`spriteframes_gif.py`) e aprirle in VS Code (`code --reuse-window`) | `test-runner` | Haiku, low | Dopo ogni build, prima di passare oltre |
| Voci `Files/enemy_classes.csv` (`lose_anim`, `lose_hold_anim`, fotogrammi) e `tests/test_enemy_classes.gd`, poi lancio dei test | `implementer` poi `test-runner` | Sonnet medium / Haiku low | Subito dopo le GIF della classe, in parallelo al lavoro Blender della classe successiva (file diversi) |
| Aggiornare `PROJECT_CONTEXT.md`, `CODE_MAP.md`, `BLENDER.md`, guida generica della skill | `implementer` | Sonnet, medium | In blocco ogni due classi, con riassunto scritto dal thread principale; **un solo agente alla volta sui documenti** |
| Revisione finale di Fase 0 e Fase 2 | `reviewer` | Opus, medium | Una volta, in Fase 3 |

`Explore` e `researcher` non servono: la mappa del codice è già in `CODE_MAP.md`.

### Regole di delega

- Ogni delega contiene: obiettivo, file e perimetro consentiti, formato dell'output atteso. Il subagente parte a freddo: gli si dà solo il contesto che gli serve (sezione di `CODE_MAP.md`, file da toccare), non «leggi tutto».
- Mai due subagenti in parallelo sullo stesso file. I file dei documenti toccano un agente alla volta.
- Nessun subagente usa Blender, Pixelorama o GIMP. Godot AI solo `test-runner` per i test, e non mentre il thread principale ha il gioco in esecuzione.
- Gli script per gli strumenti restano **generici** (regola fissa): valori della classe nella ricetta, funzioni riusabili in `game-tools/scripts/blender/`. Lo ricordo nella spec di ogni delega.
- Il thread principale rilegge sempre l'output prima di spuntare. Se un agente contraddice un vincolo del progetto, si rifà, non si adatta il piano.

### Quando NON delegare

Modifica piccola e mirata, un solo file, un grep, passi dipendenti con molto contesto condiviso (pose, ricette), tutto ciò che richiede avanti e indietro con l'utente.

## 2. Metodo (valido per ogni animazione)

Per ogni classe, una alla volta, `blush` e `sad` insieme:

1. Leggere la specifica in `PROSSIMI_PUNTI.md` (0d), guardare le due immagini in `Characters/Enemy/ReactionPoses/` e applicare la skill `blender-skills` (brief scritto prima di modellare, poi pipeline in ordine) e `game-tools`.
2. Aprire `Tools/blender/<classe>.blend`, `exec` di `blender_pipeline.py`, della ricetta `<classe>_modello.py`, di `nemica_pipeline.py` e `classi_pipeline.py` (procedura in `PROSSIMI_PUNTI.md`, «Procedura per rifare un gruppo di un atlante»). Posa dall'immagine, ricostruita (mai ritagliata), con il corpo naturale come in idle.
3. Backup dell'atlante della classe nello scratchpad prima di ogni build. Costruire **solo** i gruppi voluti con `build_enemy_steps(only=(...))` consumato da `bpy.app.timers`; riattaccare gli accessori (`reattach`) dopo build e anteprime.
4. Controlli (`test-runner`): bordi delle celle (nessun pixel opaco sul bordo), confronto con il backup che gli altri gruppi dell'atlante non sono cambiati, `filesystem_manage(op="scan")`.
5. **GIF di ogni animazione in tutte le direzioni** (`game-tools/scripts/godot/spriteframes_gif.py`), aperte in VS Code con `code --reuse-window`, controllate da me (foglio di fotogrammi letto come immagine: posa fedele al riferimento, accessori che seguono la mano, nessun salto nel ciclo, gesto leggibile a 64 px). **Non si aspetta l'approvazione dell'utente**: se la GIF non convince io, correggo e rifaccio; se l'utente commenta dopo, si corregge in un passo a parte.
6. Subito dopo: catalogo (`Files/enemy_classes.csv`), test (`tests/test_enemy_classes.gd`), prova in gioco con `game_eval` o scenario di debug temporaneo (poi ripulito) e lettura del `PlaytestLog`.
7. Documenti: ogni due classi, in blocco (vedi §1).

Dopo **ogni** sotto-passo: aggiornare §0 e la scheda della classe (spunta, valori scelti come fotogrammi/FPS, lezioni, problemi aperti).

## 3. Fase 0: preparazione della pipeline

- [x] **Parametri per classe** (fatto dal thread principale: due righe). In `classi_pipeline.py` `blush` è fisso a 8 fotogrammi / 8 FPS e `sad` a 6 / 4 e usano le pose della base. Aggiungere i ganci della ricetta, con i valori di oggi come predefiniti: `class_blush`, `class_blush_frames`, `class_blush_fps`, `class_sad`, `class_sad_frames`, `class_sad_fps` (stesso schema di `class_idle` e `class_idle_frames`, riga 112 circa).
- [x] **Ingresso della `sad` solo se serve** (usato per la MILF: `sad_in` + `sad`, verificato che `enemy.gd` lo gestisce per ogni classe). Nessuna posa è più seduta, quindi di norma non serve un gruppo di ingresso. Se la `sad` di una classe ne richiede uno (la Surfista, o una posa nuova di Pesante o Bagnina), si aggiunge `sad_in` con `CLASS_EXTRA_GROUPS` e nel catalogo `lose_anim = sad_in`, `lose_hold_anim = sad` (stesso meccanismo di `rage`/`rage_idle` della boss, `CODE_MAP.md` §9), verificando in `enemy.gd` che valga anche per le nemiche normali. Decisione presa quando serve, non prima.
- [x] **Larghezza dell'atlante** (fatto dal thread principale). `build_enemy_steps` in `nemica_pipeline.py` ora ritaglia da solo il PNG vecchio alla misura del nuovo e pulisce le righe dei gruppi rifatti (niente celle vecchie oltre i nuovi fotogrammi). La lezione in `BLENDER.md` §23 va aggiornata a fine classe (non serve più ritagliare a mano).
- [x] **Ricette mancanti** (create dal thread principale all'inizio di ogni classe, insieme al contenuto: uno scheletro vuoto non serve). Pesante, Veloce e Influencer non hanno un file `<classe>_animazioni.py`: crearlo (stesso schema di `surfista_animazioni.py`, `milf_animazioni.py`, `bagnina_animazioni.py`), con funzioni generiche in `game-tools/scripts/blender/` e valori della classe nella ricetta.
- [x] **Controllo di non regressione.** Influencer, `build_enemy_steps(only=['blush','sad'])` con i predefiniti (14 pose, 97 s): 0 pixel diversi in tutti i gruppi (anche con `held_object_grip` sulle sole righe `blush`/`sad`: 0 pixel cambiati), nessun pixel opaco sui bordi, `.tres` identico. PNG originale rimesso al suo posto. Confronto fatto dal thread principale con `atlas_diff.py` (un comando: delegarlo a `test-runner` costava più del comando).

## 4. Fase 1: le sei classi

Niente pose sedute. Ordine, dal più semplice al più complesso. Ogni scheda ha i sotto-passi da spuntare uno per uno; «Note» raccoglie valori scelti (fotogrammi, FPS), lezioni e problemi aperti.

Sotto-passi di ogni classe: **A** brief scritto · **B** `blush` modellato · **C** `sad` modellata · **D** build atlante, backup e controlli · **E** GIF generate e controllate · **F** catalogo e test · **G** prova in gioco e `PlaytestLog` · **H** documenti (a blocchi di due classi).

- [x] **Influencer** (`influencer.blend`). `blush`: telefono davanti al viso e mano sulla guancia, sbirciata. `sad`: scorrimento su e giù ben leggibile, tre volte, pausa con sospiro. Il telefono segue le mani; gli occhiali restano sulla testa.
  Stato: A `[x]` B `[x]` C `[x]` D `[x]` E `[x]` F `[x]` G `[→ Fase 3]` H `[x]`. Note:
  - *Fatto:* build di `blush` e `sad` (28 pose, 188 s), `held_object_grip` solo sulle righe nuove (25 pixel nella `sad`, 0 nel `blush`), altri gruppi identici al pixel, nessun pixel sui bordi; atlante grezzo senza presa salvato nello scratchpad come `influencer_raw_new.png`. GIF in scratchpad `gif/enemy_influencer_frames_{blush,sad}.gif`, aperte in VS Code. Catalogo invariato (`win_react_anim`/`lose_anim` già `blush`/`sad` per default); `test_enemy_classes` 18 passati, 0 falliti. Prova in gioco spostata nella prova complessiva di Fase 3: cambiano solo atlante e `.tres`, non il codice.
  - *Valori scelti* (tutti in `influencer_animazioni.py`): `blush` 12 fotogrammi a 8 FPS; `sad` 16 a 8 FPS. Lezioni da portare in `BLENDER.md` (H): (1) per mostrare lo schermo di un oggetto tenuto in mano serve anche la torsione della mano (`hand.R` Y −60): con i soli angoli del braccio era di taglio; (2) le mani davanti al viso vanno 8-10 cm davanti al marcatore `Mouth`, più vicine o più di lato finiscono dentro la chioma; (3) a 64 px un movimento di 4 cm è circa 1 pixel: per un gesto «ben leggibile» servono 10 cm; (4) cercare la posa alta vicino a quella bassa (griglia stretta) o con il solo punto e poi il polso: le soluzioni migliori della griglia larga sono spesso lontane tra loro e il gomito gira; (5) ricaricando la ricetta bisogna rieseguire anche `classi_pipeline.py` (i gruppi tengono le funzioni vecchie).
  - *Brief.* Pose in `influencer_animazioni.py` (nuovo, caricato in fondo a `influencer_modello.py`). Telefono legato a `hand.R`: nel `blush` la mano destra lo tiene davanti a bocca e mento (gli occhi timbrati restano sopra), la sinistra sulla guancia sinistra (come il `blush` della base, un lato solo); peso su una gamba e fianco in fuori come nel flirt (`pin_feet`); ciclo da 12 fotogrammi a 8 FPS: il telefono scende di 3-4 cm (sbirciata) e risale, testa che dondola appena, spalle strette. `sad`: busto curvo come la `sad` della base ma meno, testa china moderata (camera dall'alto: viso visibile), telefono al centro del petto con la destra, la sinistra accanto; 16 fotogrammi a 8 FPS: tre scorrimenti su e giù del telefono (avambracci) nei primi 10, poi sospiro (spalle su e giù) nei restanti 6. Niente rotazioni verticali di testa, busto o bacino (timbro degli occhi). Angoli delle mani cercati con `arm_search.py:search_pose`. Dopo la build: `held_object_grip` solo sulle righe di `blush` e `sad` (le altre righe dell'atlante sono già ritoccate: il passaggio non è idempotente).
  - *Fase 0 sull'Influencer:* backup in scratchpad `influencer_atlas_backup.png` e `influencer_frames_backup.tres` (`C:\Users\stefa\AppData\Local\Temp\claude\s\417663864521\scratchpad\`); script di confronto `atlas_diff.py` nella stessa cartella.
- [x] **Veloce** (`veloce.blend`). `blush`: ciclo lungo con pausa e due saltelli (fotogrammi e FPS da scegliere con la GIF); codino che segue con ritardo. `sad`: testa china, mani dietro la schiena, punta del piede che disegna cerchi.
  Stato: A `[x]` B `[x]` C `[x]` D `[x]` E `[x]` F `[x]` G `[→ Fase 3]` H `[x]`. Note:
  - *Fatto:* build (blush+sad 215 s, poi solo blush 120 s), altri gruppi identici al pixel, atlante largo 20 celle (1280 px), bordi: solo i 3 pixel già presenti nella `dead`. Il primo `blush` con salto 0,12 faceva uscire il codino dal bordo superiore (la cella ha 3 pixel sopra la testa nell'idle): ora apice 0,07 e piegamento `CROUCH` 0,05. GIF in scratchpad `gif/enemy_fast_frames_{blush,sad}.gif`, aperte in VS Code. Catalogo invariato; `test_enemy_classes` 18 passati.
  - *H (Influencer + Veloce):* fatto da `implementer` (Sonnet, medium, 112 mila token, 3 minuti) e riletto: `CODE_MAP.md` §18, `BLENDER.md` §17 e nuova §24, `PROJECT_CONTEXT.md` §3 (Veloce, Influencer) e punto 0d, guida generica `blender.md`. Corretta a mano una frase inventata sull'Influencer.
  - *Brief e valori* (in `veloce_animazioni.py`, caricato in fondo a `veloce_modello.py`): `blush` 20 fotogrammi a 10 FPS (pausa sulle punte con tremito alternato di 4 mm, saltelli a 0,30-0,50 e 0,50-0,70 del ciclo, alti 0,12 con piegamento allo stacco e all'atterraggio, punte tese; codino `hair` X = −12 × velocità con un fotogramma di ritardo; pugni sotto il mento cercati a 2,6 cm). `sad` 16 fotogrammi a 8 FPS (mani dietro la schiena a 1,3 cm, peso a sinistra, caviglia destra su un cerchio di 5 cm alzata di 5 cm con `foot.R` X 45, sospiro nell'ultimo terzo, codino −8).
  - *Lezioni:* (1) con la coda alta la testa china nasconde il viso già a 10°: testa a 2°, l'abbattimento lo danno spalle e inclinazione laterale della testa; (2) inclinazioni laterali di bacino e busto insieme alle braccia dietro la schiena facevano sparire gli occhi da davanti (le ciocche pesano solo su `head` e `hair`: causa non chiarita, probabilmente il timbro degli occhi); tolte; (3) per la punta del piede in giù `foot` X positivo.
  - *Backup:* `veloce_atlas_backup.png`, `veloce_frames_backup.tres` nello scratchpad.
- [x] **Pesante** (`pesante.blend`). `blush`: mano al petto e dondolio dei piedi. `sad`: in piedi, si asciuga l'occhio con il dorso della mano, l'altra stringe il nodo del pareo.
  Stato: A `[x]` B `[x]` C `[x]` D `[x]` E `[x]` F `[x]` G `[→ Fase 3]` H `[x]`. Note:
  - *Fatto:* build 32 pose in 138 s, altri gruppi identici al pixel, bordi: solo i 60 pixel già presenti nella `dead`; atlante largo 16 celle (1024 px). GIF in scratchpad `gif/enemy_heavy_frames_{blush,sad}.gif`, aperte in VS Code. Catalogo invariato; `test_enemy_classes` 18 passati. Documenti (H) fatti dal thread principale (poche righe): `CODE_MAP.md` §18, `BLENDER.md` §23-§24, `PROJECT_CONTEXT.md` §3 e punto 0d, guida generica `blender.md`.
  - *Valori* (in `pesante_animazioni.py`): mano al petto (−80, −20, −90, 20), nodo (−30, 0, −30, 0), occhio (−130, −45, −145, 100) → strofinio (−134, −25, −100, 90), tutte cercate su `mesh_point` (0,3-2 cm). Backup `pesante_atlas_backup.png` / `pesante_frames_backup.tres` nello scratchpad.
  - *Difetto del modello trovato e corretto:* le braccia alzate davanti al corpo diventavano blu (anche nel vecchio `blush` della base): le spalline sulla spalla, con peso sul braccio sotto 0,5, seguivano il braccio. `mask_suit_on_arms()` in `pesante_animazioni.py` (eseguita al caricamento della ricetta, idempotente, non salvata nel `.blend`) mette `suit_arm` = 1 dove il peso sulle braccia supera 0,25. Vale anche per i gruppi che si rifaranno in futuro.
  - *Brief.* Pose in `pesante_animazioni.py` (nuovo, in fondo a `pesante_modello.py`). Mani cercate sulla **mesh** (corpo allargato: l'osso della mano sta 10-15 cm fuori dalla mano visibile) con `arm_search.mesh_point` + `search_pose(point=...)` (aggiunti in forma generica, copia identica in `game-tools/scripts/blender/arm_search.py`). Nodo del pareo sul fianco sinistro: mano sinistra sul nodo in entrambe le pose. `blush` 16 fotogrammi a 8 FPS (2 s: un secondo per lato): bacino che passa da un piede all'altro con `pin_feet`, mano destra aperta al centro del petto che preme appena a ogni passaggio, spalle un po' alzate, testa inclinata che cambia lato col dondolio, niente colpo d'anca. `sad` 16 fotogrammi a 8 FPS: un po' curva, peso su una gamba, dorso della mano destra all'occhio destro con un piccolo strofinio, sinistra stretta sul nodo, testa china e inclinata quanto basta a lasciare il viso visibile dall'alto, un sussulto di spalle a metà ciclo.
- [x] **MILF** (`milf.blend`). `blush`: ventaglio e ciocca dietro l'orecchio. `sad`: due scosse della testa, poi posa da diva con il dorso della mano sulla fronte (capelli fedeli al turnaround, non al volume dell'immagine).
  Stato: A `[x]` B `[x]` C `[x]` D `[x]` E `[x]` F `[x]` G `[→ Fase 3]` H `[x]`. Note:
  - *Fatto:* build di `blush`, `sad`, `sad_in` (42 pose, 291 s) e di nuovo `sad_in` con `slerp_euler` (14 pose, 108 s); atlante 7 gruppi (3584 px di altezza), gruppi vecchi identici al pixel, nessun pixel sui bordi. GIF in scratchpad `gif/enemy_milf_frames_{blush,sad_in,sad}.gif`, aperte in VS Code. Test: `test_losing_animation_columns` fallisce **solo nell'editor già aperto** perché `EnemyClasses._catalog` è una cache statica letta all'avvio dell'editor; nel gioco avviato da zero (`game_eval`) `milf` ha `sad_in`/`sad`, `sad_in` 14 fotogrammi senza ripetizione, `sad` in ciclo. Da rilanciare dopo un riavvio dell'editor (Fase 3).
  - *Scelta:* la `sad` è divisa come la rabbia della boss: `sad_in` (14 fotogrammi a 8 FPS, una volta: due scosse della testa, poi mano alla fronte) e `sad` (12 a 6 FPS, ciclo della posa da diva). Catalogo: `lose_anim = sad_in`, `lose_hold_anim = sad` (fatto in `Files/enemy_classes.csv`; il meccanismo di `enemy.gd` è già generico); test aggiunto in `test_losing_animation_columns`. `classi_pipeline.py`: `CLASS_CONTOUR_GROUPS` ora impostabile dalla ricetta (MILF: `flirt`, `sad_in`, `sad`, così il contorno non scatta al passaggio).
  - *Quaternioni (indicazione dell'utente: usarli per le braccia quando servono):* la prima build di `sad_in` interpolava gli angoli per componenti e a metà strada il braccio usciva di lato in orizzontale. Aggiunta `slerp_euler` (percorso di rotazione più breve, verificata contro `mathutils`, self-check nel file) a `game-tools/scripts/blender/pose_keys.py`, caricata dalla ricetta; `_arm_slerp` la usa per il passaggio riposo → diva. **Regola per le classi successive:** ogni interpolazione fra pose di braccio lontane (più di ~40° su un asse) passa da `slerp_euler`.
  - *Valori:* ventaglio (−90, 20, −80, 80) ±14° di avambraccio Z, quattro onde per ciclo; ciocca (−110, 10, −90, −60); piede destro incrociato `CROSS_FOOT` (0,15, −0,08, 0); fronte `SAD_BROW` (−150, 10, −10, 20) (le braccia arrivano 4 cm sopra gli occhi, 6 cm davanti al viso: più in alto non arrivano); fianco `SAD_HIP` (40, 0, −120, −60); testa indietro di 8°. Backup `milf_atlas_backup.png`/`milf_frames_backup.tres`.
  - *Brief.* Pose aggiunte a `milf_animazioni.py` (esiste già). `blush` 16 fotogrammi a 10 FPS: anca in fuori, peso sulla gamba sinistra, piede destro incrociato davanti (`pin_feet` con bersaglio spostato verso il centro e avanti); mano destra aperta davanti al viso che ventaglia a piccole onde rapide (quattro per ciclo, avambraccio Z); sinistra alla tempia sinistra che rimette la ciocca dietro l'orecchio (sale una volta per ciclo); mento basso, testa che dondola appena. `sad` 24 fotogrammi a 8 FPS (3 s): fotogrammi 0-7 due scosse della testa (inclinazione laterale ±8°, nessuna rotazione verticale per il timbro degli occhi), poi la mano destra sale al dorso sulla fronte/tempia (braccio alto: omero ≈ −160, come la mano alla tempia della caduta, specchiato), testa e busto indietro, sinistra sul fianco, peso su una gamba, posa tenuta con lieve ondeggiamento e respiro, ritorno morbido nell'ultimo fotogramma per chiudere il ciclo. Occhi chiusi non possibili (timbro degli occhi): niente espressioni nuove. Capelli: quelli del modello (turnaround), non si toccano.
- [x] **Bagnina** (`bagnina.blend`). `blush`: mani sulla treccia, imbarazzo con un velo di orgoglio. `sad`: posa di base dall'immagine (in piedi, abbattuta, guarda il fischietto sulla sua cordicella fra clavicola e petto), ma **il movimento lo decide l'utente:** gioca con il fischietto con **entrambe le mani**, come chi si gira i pollici; il fischietto segue le mani che lo tengono (accessorio rigido, `detachable_props.py`).
  Stato: A `[x]` B `[x]` C `[x]` D `[x]` E `[x]` F `[x]` G `[→ Fase 3]` H `[x]`. Note:
  - *Valori* (in fondo a `bagnina_animazioni.py`, braccia a 4 angoli con `_arm4` e `slerp_euler`): `blush` 16 fotogrammi a 8 FPS, mani sulla treccia `BRAID_R` (−30, −70, −110, −40) e `BRAID_L` (−100, −90, −40, 20), due torsioni per ciclo (avambracci Z ±12 in controfase), sguardo altrove nella seconda metà (inclinazione della testa). `sad` 16 a 8 FPS: mani attorno al fischietto, due «giri dei pollici» per ciclo (`FIDDLE_R`/`FIDDLE_L`, estremi su/giù in controfase), fischietto tenuto (`_hold_whistle`: blocco rigido 5 cm avanti e 2 su, inclinazione ±8°; la catenina resta al collo), sospiro nell'ultimo terzo. Fischietto: `class_pose_reset` lo riattacca prima di ogni posa; dopo la build `reattach(_props_home())`. Backup `bagnina_atlas_backup.png`/`bagnina_frames_backup.tres`.
- [x] **Surfista** (`surfista.blend`). `blush`: tavola piantata davanti a lei, ciocca dietro l'orecchio. `sad`: posa dell'immagine (di profilo a destra, fronte appoggiata alla tavola piantata, braccio attorno). Qui il resto della sequenza (riprendere la tavola, voltarsi) è la Fase 2; la documentazione (H) si fa dopo la Fase 2.
  Stato: A `[x]` B `[x]` C `[x]` D `[x]` E `[x]` F `[x]` G `[x]` H `[x]`. Note:
  - *Fatto finora:* `BOARD_LENGTH` 1,45 e `BOARD_WIDTH` 0,30 in `surfista_modello.py`, oggetto `Board` ricostruito e `surfista.blend` salvato (backup `surfista_backup.blend` nello scratchpad); `LEAN_ARM` = presa laterale (−20, 0, −40)/(−150, 0, −20); `_fallen` verso `FALL_DIR` (0,5, 0,866); `class_blush`, `class_sad`, `class_sad_in` in fondo a `surfista_animazioni.py`; `class_pose_reset` azzera anche `Rig.location`. Build completa (96 pose) avviata **prima** di aggiungere `sad_in`: dopo va rifatto `only=['sad', 'sad_in']` (contorno delle braccia cambiato con `CLASS_CONTOUR_GROUPS`).
  - *Fatto:* build completa (96 pose, 671 s) e poi `sad`+`sad_in` (28 pose, 228 s); atlante 2304×4096, 8 gruppi, nessun pixel sui bordi; GIF di tutti i gruppi in scratchpad `gif/enemy_surfer_frames_*.gif`; striscia `sad_in_up`+`sad_up` controllata: pianta la tavola di spalle, si volta a destra e finisce di profilo verso destra con la fronte sulla tavola. Documenti fatti (`PROJECT_CONTEXT` §3, `CODE_MAP` §9 e §18, `BLENDER` §23-§24).
  - *Fase 2 (fatta in codice):* colonna `lose_dir` nel catalogo (`enemy_classes.gd` la documenta; vuota = guarda il ragazzo), `enemy.gd` la usa per `lose_anim`/`lose_hold_anim`; Surfista `lose_anim = sad_in`, `lose_hold_anim = sad`, `lose_dir = up`; test aggiunti in `test_losing_animation_columns`. Da provare in gioco (Fase 3).
  - *Decisione dell'utente:* **allungare la tavola** fino a circa la bocca e adattare le animazioni già approvate: `flirt` con la mano che regge la tavola di lato all'altezza del petto (non più l'avambraccio sulla cima), morte con la tavola che cade dietro di lei in diagonale (resta nella cella), `plant`, camminata e idle rifatti con la tavola nuova; poi `blush` (tavola-schermo a destra, mano destra che la regge, sinistra all'orecchio) e `sad` (fronte sulla tavola).
  - *Situazione prima della decisione:* nel modello la tavola è lunga 0,98 e piantata (`PLANT_AT` (−0,37, −0,14), alla sua destra, bordo interno a x −0,235) arriva alla vita (cima a z 0,95; occhi a 1,56), mentre nelle immagini di `blush` e `sad` arriva alla testa (schermo; fronte appoggiata). Opzioni proposte: allungare la tavola (rifare tutti i gruppi in cui si vede), oppure adattare le pose alla tavola attuale (appoggiata con l'avambraccio sulla cima come nel `flirt`, testa china verso la tavola). Backup `surfista_atlas_backup.png`/`surfista_frames_backup.tres` già fatti; `surfista.blend` aperto con la pipeline in `bpy.app.driver_namespace['_ns']`.
  - *Valori* (in fondo a `bagnina_animazioni.py`, braccia a 4 angoli con `_arm4` e `slerp_euler`): `blush` 16 fotogrammi a 8 FPS, mani sulla treccia `BRAID_R` (−30, −70, −110, −40) e `BRAID_L` (−100, −90, −40, 20), due torsioni per ciclo (avambracci Z ±12 in controfase), sguardo altrove nella seconda metà (inclinazione della testa). `sad` 16 a 8 FPS: mani attorno al fischietto, due «giri dei pollici» per ciclo (`FIDDLE_R`/`FIDDLE_L`, estremi su/giù in controfase), fischietto tenuto (`_hold_whistle`: blocco rigido 5 cm avanti e 2 su, inclinazione ±8°; la catenina resta al collo), sospiro nell'ultimo terzo. Fischietto: `class_pose_reset` lo riattacca prima di ogni posa; dopo la build `reattach(_props_home())`. Backup `bagnina_atlas_backup.png`/`bagnina_frames_backup.tres`.

## 5. Fase 2: logica di gioco della Surfista

- [x] Animazione: `sad_in` (pianta la tavola, si volta, appoggia la fronte) + `sad` in ciclo; codice: colonna `lose_dir` del catalogo (Surfista `up`) letta da `enemy.gd` per `lose_anim`/`lose_hold_anim`. Se aveva la tavola già piantata la riprende di colpo (primo fotogramma di `sad_in` con la tavola in mano).
- [x] Provata in gioco (scenario temporaneo via `game_eval`, nessuna modifica al codice da ripulire): con la base vincitrice la Surfista finisce su `sad_up`, la MILF su `sad_up_right` (dopo `sad_in`), Bagnina e Pesante su `sad`.

## 6. Fase 3: chiusura

- [~] Prova complessiva: scenetta di game over con base vincitrice e Surfista, MILF, Bagnina, Pesante perdenti fatta (vedi Fase 2). **Non fatte:** ogni classe come vincitrice (`blush_left`) e Fischietto con più classi insieme; `test_enemy_classes` va rilanciato **dopo un riavvio dell'editor** (la cache statica del catalogo nell'editor aperto non vede `sad_in`/`lose_dir`).
- [ ] `reviewer` (Opus, medium) su Fase 0 e Fase 2 (`classi_pipeline.py`, `nemica_pipeline.py`, `enemy.gd`, `enemy_classes.gd`, CSV); correggo i punti validi.
- [x] `PROJECT_CONTEXT.md`, `CODE_MAP.md`, `BLENDER.md` §23-§24, guida generica `blender.md` (aggiornati classe per classe).
- [ ] Togliere il punto 0d da `PROSSIMI_PUNTI.md` e **cancellare questo file** (e i rimandi a lui).

## 7. Limite settimanale: registro di consumo

Il consumo reale lo vede solo l'utente. A inizio e fine di ogni sessione chiedere la percentuale e annotarla qui, per calibrare il costo di una classe.

Stima iniziale (bassa confidenza): una classe 8-15 milioni di token elaborati, tutto il lavoro 50-90 milioni, 16-24 ore di sessione. Partenza al 76% del limite settimanale: con il 24% rimasto probabilmente non basta per tutto.

| Data | % a inizio | % a fine | Cosa è stato fatto |
|---|---|---|---|
| 2026-12-05 | 76% | | check preliminare e piano |
| 2026-12-05 | non comunicata | da chiedere | Fase 0, Influencer, Veloce, Pesante complete (con documenti); un solo subagente (documenti, 112 mila token) |

**Se il limite è vicino:** non iniziare una classe nuova. Chiudere il sotto-passo in corso, aggiornare §0 con il prossimo passo esatto, e se una classe è finita (E) far partire prima i passi F e H; lasciare nel piano ogni valore scelto e ogni cosa rimasta a metà (backup dell'atlante nello scratchpad: annotarne il percorso).

## 8. Decisioni prese

- **GIF senza approvazione dell'utente.** Le GIF si generano e si aprono in VS Code, le controllo io e si procede; l'utente commenta quando vuole e si corregge in un passo a parte.
- Surfista `sad`: posa come nell'immagine, di profilo a destra, direzione fissa.
- Fischietto: usa il `blush` di ogni classe; la boss non è toccata.
- Riferimenti per le immagini di posa: stile e proporzioni solo dalla posa di flirt; i turnaround identificano soltanto il personaggio.
- Le immagini sono riferimenti da ricostruire, non da ritagliare.
- Nessuna posa seduta. `sad` della Pesante: si asciuga l'occhio. `sad` della Bagnina: guarda il fischietto e ci gioca con entrambe le mani, come girandosi i pollici (posa dall'immagine, movimento scelto dall'utente).
- Pesante `sad` rifatta (indicazione dell'utente; fatto: gomito davanti, testa china 16° e inclinata 18°, strofinio su e giù con `slerp_euler`, solo il gruppo `sad` ricostruito, GIF aperta): il braccio sembrava comparire sopra la testa e muoversi di lato, non suo, e non era la posa dell'immagine; gomito basso davanti al petto, avambraccio in su, dorso del pugno all'occhio, strofinio piccolo.
- Braccia: interpolazioni fra pose lontane con i quaternioni (`slerp_euler`), indicazione dell'utente.
- Veloce `blush`: il tratto fra i due saltelli era troppo lungo (indicazione dell'utente): apici a 0,3 s, contatto in un fotogramma piegato. Influencer, Veloce e Pesante approvate dall'utente sulle GIF.
- Base e boss non si toccano: hanno già le loro animazioni in gioco; le loro immagini restano nella cartella per uniformità con le altre.
- Orchestratore Opus high; subagenti solo per i compiti della tabella in §1; Blender, Pixelorama e GIMP solo dal thread principale.

## 9. Per riprendere in una nuova chat

Leggere `AGENTS.md`, poi **§0 di questo piano** e §1 (orchestrazione). Di `Docs/CODE_MAP.md` e `Docs/PROJECT_CONTEXT.md` leggere solo le sezioni utili guidandosi con l'indice (sono molto grandi), più la specifica in `PROSSIMI_PUNTI.md` (punto 0d) della classe in corso. Prima di usare Blender: skill `game-tools` e `blender-skills`, `Docs/BLENDER.md` §17-§23 (Bagnina, bacio e morte, come esempio di ricetta e di prop rigidi). Verificare che `blender`, `godot-ai` e, se serve, `pixelorama` siano collegati. Chiedere all'utente la percentuale del limite settimanale e annotarla in §7. Ogni lezione nuova su uno strumento va sia nella guida di progetto in `Docs/` sia, in forma generica, nella guida di `game-tools` (e negli script generici, se serve codice).
