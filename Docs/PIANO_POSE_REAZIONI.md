# Piano di implementazione: pose di `blush` e `sad`

Piano di lavoro del punto 0d di `PROSSIMI_PUNTI.md` (specifica di ogni posa, regole e riferimenti stanno lì). **Si aggiorna a ogni passo concluso** (spunta, note utili, valori scelti) e **si cancella quando tutto è completato**, insieme al rimando in `PROSSIMI_PUNTI.md`. Quando un passo è finito, ciò che ne risulta sul gioco va in `PROJECT_CONTEXT.md`, il funzionamento tecnico in `CODE_MAP.md`, le lezioni in `BLENDER.md` (§23) e nella guida generica `blender.md` della skill.

Legenda: `[ ]` da fare, `[~]` in corso, `[x]` fatto e approvato dall'utente.

## Indice

1. [Metodo (valido per ogni animazione)](#1-metodo-valido-per-ogni-animazione)
2. [Fase 0: preparazione della pipeline](#2-fase-0-preparazione-della-pipeline)
3. [Fase 1: le sei classi](#3-fase-1-le-sei-classi)
4. [Fase 2: logica di gioco della Surfista](#4-fase-2-logica-di-gioco-della-surfista)
5. [Fase 3: base e boss](#5-fase-3-base-e-boss)
6. [Fase 4: chiusura](#6-fase-4-chiusura)
7. [Decisioni prese](#7-decisioni-prese)

## 1. Metodo (valido per ogni animazione)

Per ogni classe, una alla volta, `blush` e `sad` insieme:

1. Leggere la specifica in `PROSSIMI_PUNTI.md` (0d), guardare le due immagini in `Characters/Enemy/ReactionPoses/` e la skill `blender-skills` (brief scritto prima di modellare, poi pipeline in ordine).
2. Aprire `Tools/blender/<classe>.blend`, `exec` di `blender_pipeline.py`, della ricetta `<classe>_modello.py`, di `nemica_pipeline.py` e `classi_pipeline.py` (procedura in `PROSSIMI_PUNTI.md`, «Procedura per rifare un gruppo di un atlante»). Posa dall'immagine, ricostruita (mai ritagliata), con il corpo naturale come in idle.
3. Costruire **solo** i gruppi voluti con `build_enemy_steps(only=(...))` consumato da `bpy.app.timers`; riattaccare gli accessori (`reattach`) dopo build e anteprime.
4. Controlli: bordi delle celle (nessun pixel opaco sul bordo), confronto con il backup che gli altri gruppi dell'atlante non sono cambiati, `filesystem_manage(op="scan")`.
5. GIF di ogni animazione in tutte le direzioni (`game-tools/scripts/godot/spriteframes_gif.py`), aperte in VS Code con `code --reuse-window`, **prima** di darla per buona. Approvazione dell'utente sulle GIF.
6. Solo dopo l'approvazione: catalogo (`Files/enemy_classes.csv`), test (`tests/test_enemy_classes.gd`), prova in gioco con `game_eval` o scenario di debug temporaneo (poi ripulito) e lettura del `PlaytestLog`, documenti.

Backup dell'atlante della classe nello scratchpad prima di ogni build.

## 2. Fase 0: preparazione della pipeline

- [ ] **Parametri per classe.** In `classi_pipeline.py` `blush` è fisso a 8 fotogrammi / 8 FPS e `sad` a 6 / 4 e usano le pose della base. Aggiungere i ganci della ricetta, con i valori di oggi come predefiniti: `class_blush`, `class_blush_frames`, `class_blush_fps`, `class_sad`, `class_sad_frames`, `class_sad_fps` (stesso schema di `class_idle` e `class_idle_frames`).
- [ ] **Gruppo di ingresso della `sad`.** Per Pesante, Bagnina e Surfista un gruppo `sad_in` (una volta) con le pose di ingresso, seguito da `sad` in loop; si aggiunge con `CLASS_EXTRA_GROUPS` (nome, posa, fotogrammi, FPS, loop). Nel catalogo `lose_anim = sad_in` e `lose_hold_anim = sad` (stesso meccanismo di `rage`/`rage_idle` della boss, `CODE_MAP.md` §9). Verificare in `enemy.gd` che l'ingresso e il passaggio al loop valgano per le nemiche normali come per la boss.
- [ ] **Larghezza dell'atlante.** `build_enemy_steps` copia il vecchio atlante in quello nuovo: se i fotogrammi massimi cambiano, ritagliare prima il PNG vecchio (lezione già in `BLENDER.md` §23).
- [ ] **Ricette.** Pesante, Veloce e Influencer non hanno un file `<classe>_animazioni.py`: crearlo (stesso schema di `surfista_animazioni.py`, `milf_animazioni.py`, `bagnina_animazioni.py`), con funzioni generiche in `game-tools/scripts/blender/` e valori della classe nella ricetta.
- [ ] **Controllo.** Rifare con i soli parametri predefiniti l'atlante di una classe e verificare che sia identico a prima (nessuna regressione).

## 3. Fase 1: le sei classi

Ordine proposto, dal più semplice al più complesso. Per ogni classe: costruzione e GIF, approvazione, poi catalogo, prova in gioco e documenti.

- [ ] **Influencer** (`influencer.blend`). `blush`: telefono davanti al viso e mano sulla guancia, sbirciata. `sad`: scorrimento su e giù ben leggibile, tre volte, pausa con sospiro. Il telefono segue le mani; gli occhiali restano sulla testa.
- [ ] **Veloce** (`veloce.blend`). `blush`: ciclo lungo con pausa e due saltelli (fotogrammi e FPS da scegliere con la GIF); codino che segue con ritardo. `sad`: testa china, mani dietro la schiena, punta del piede che disegna cerchi.
- [ ] **Pesante** (`pesante.blend`). `blush`: mano al petto e dondolio dei piedi. `sad`: gruppo `sad_in` (si lascia cadere seduta) più ciclo seduta ad abbracciarsi le ginocchia; pareo steso a terra.
- [ ] **MILF** (`milf.blend`). `blush`: ventaglio e ciocca dietro l'orecchio. `sad`: due scosse della testa, poi posa da diva con il dorso della mano sulla fronte (capelli fedeli al turnaround, non al volume dell'immagine).
- [ ] **Bagnina** (`bagnina.blend`). `blush`: mani sulla treccia, imbarazzo con un velo di orgoglio. `sad`: `sad_in` (si siede) più ciclo con il salvagente abbracciato in grembo; il salvagente si muove con le mani (accessorio rigido, `detachable_props.py`).
- [ ] **Surfista** (`surfista.blend`). `blush`: tavola piantata davanti a lei, ciocca dietro l'orecchio. `sad`: posa dell'immagine (di profilo a destra, fronte appoggiata alla tavola piantata, braccio attorno), `sad_in` se serve l'ingresso. Qui il resto della sequenza (riprendere la tavola, voltarsi) è la Fase 2.

## 4. Fase 2: logica di gioco della Surfista

- [ ] Decidere cosa è animazione e cosa è codice nella sequenza di `sad` della Surfista (`enemy.gd`: `update_animation`, `game_over_pose`; `game_over_sequence.gd`): se ha la tavola già piantata (stato dell'attacco) la riprende, si volta con l'idle, la pianta e appoggia la fronte.
- [ ] Direzione fissa: **di profilo a destra**, come l'immagine, senza seguire il ragazzo.
- [ ] Implementare, provare in gioco con uno scenario di debug temporaneo (ripulito poi), GIF o registrazione da mostrare all'utente.

## 5. Fase 3: base e boss

Le pose di base (`blush`, `sad`) e boss (`react`, `rage`, `rage_idle`) sono già in gioco; le immagini di riferimento servono a ricostruirle con la stessa qualità delle altre.

- [ ] Confrontare le GIF attuali con le immagini (`enemy_base_blush`, `enemy_base_sad`, `enemy_boss_react`, `enemy_boss_rage`) e decidere con l'utente cosa va rifatto.
- [ ] **Base:** `blush` (mani sulle guance) e `sad` (curva in avanti) dalla pipeline della nemica (`nemica_pipeline.py`).
- [ ] **Boss:** `react` e `rage_idle` da `boss_scenetta.py`; lo sguardo arrabbiato con occhi visibili (iride scura e sopracciglio che scende), da provare a 64 px e in GIF.

## 6. Fase 4: chiusura

- [ ] Prova complessiva: scenetta di game over con ogni classe come ultima nemica e Fischietto con più classi insieme (`blush` in ciclo, tutte e otto le direzioni), letta con `PlaytestLog`; ripulire gli scenari di debug.
- [ ] `PROJECT_CONTEXT.md` (animazioni di `blush` e `sad` di ogni classe, Fischietto, scenetta), `CODE_MAP.md` §7 e §9 (parametri di ricetta, gruppi `sad_in`, atlanti, catalogo), `BLENDER.md` §23, guida generica `blender.md`.
- [ ] Togliere il punto 0d da `PROSSIMI_PUNTI.md` e **cancellare questo file** (e i rimandi a lui).

## 7. Decisioni prese

- Surfista `sad`: posa come nell'immagine, di profilo a destra, direzione fissa.
- Fischietto: usa il `blush` di ogni classe; la boss non è toccata.
- Riferimenti per le immagini di posa: stile e proporzioni solo dalla posa di flirt; i turnaround identificano soltanto il personaggio.
- Le immagini sono riferimenti da ricostruire, non da ritagliare.

## Stato lavori

Nessuna fase iniziata. Prossimo passo: Fase 0 (parametri per classe), su via libera dell'utente.
