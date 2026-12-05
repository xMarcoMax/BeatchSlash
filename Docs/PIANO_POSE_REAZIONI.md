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

- **Fase in corso:** nessuna, lavori non iniziati. Check preliminare fatto: le 12 immagini di riferimento ci sono, Blender, Godot AI e Pixelorama rispondono, mancano i ganci `class_blush*` / `class_sad*` in `classi_pipeline.py` e le ricette di Pesante, Veloce e Influencer.
- **Ultimo passo concluso:** check preliminare.
- **Prossimo passo esatto:** via libera dell'utente, poi Fase 0 (§3), primo punto: spec e delega a `implementer` per i ganci in `classi_pipeline.py`.
- **Prima di partire (utente):** committare lo stato attuale (immagini `heavy_sad` e `lifeguard_sad` rigenerate in piedi, documenti modificati).
- **Note da portare avanti:** nessuna.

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

- [ ] **Parametri per classe** (`implementer`). In `classi_pipeline.py` `blush` è fisso a 8 fotogrammi / 8 FPS e `sad` a 6 / 4 e usano le pose della base. Aggiungere i ganci della ricetta, con i valori di oggi come predefiniti: `class_blush`, `class_blush_frames`, `class_blush_fps`, `class_sad`, `class_sad_frames`, `class_sad_fps` (stesso schema di `class_idle` e `class_idle_frames`, riga 112 circa).
- [ ] **Ingresso della `sad` solo se serve.** Nessuna posa è più seduta, quindi di norma non serve un gruppo di ingresso. Se la `sad` di una classe ne richiede uno (la Surfista, o una posa nuova di Pesante o Bagnina), si aggiunge `sad_in` con `CLASS_EXTRA_GROUPS` e nel catalogo `lose_anim = sad_in`, `lose_hold_anim = sad` (stesso meccanismo di `rage`/`rage_idle` della boss, `CODE_MAP.md` §9), verificando in `enemy.gd` che valga anche per le nemiche normali. Decisione presa quando serve, non prima.
- [ ] **Larghezza dell'atlante** (`implementer`). `build_enemy_steps` copia il vecchio atlante in quello nuovo: se i fotogrammi massimi cambiano, ritagliare prima il PNG vecchio (lezione già in `BLENDER.md` §23).
- [ ] **Ricette mancanti** (scheletri a `implementer`, contenuto a me). Pesante, Veloce e Influencer non hanno un file `<classe>_animazioni.py`: crearlo (stesso schema di `surfista_animazioni.py`, `milf_animazioni.py`, `bagnina_animazioni.py`), con funzioni generiche in `game-tools/scripts/blender/` e valori della classe nella ricetta.
- [ ] **Controllo di non regressione** (io in Blender, confronto pixel a `test-runner`). Rifare con i soli parametri predefiniti l'atlante di una classe e verificare che sia identico a prima.

## 4. Fase 1: le sei classi

Niente pose sedute. Ordine, dal più semplice al più complesso. Ogni scheda ha i sotto-passi da spuntare uno per uno; «Note» raccoglie valori scelti (fotogrammi, FPS), lezioni e problemi aperti.

Sotto-passi di ogni classe: **A** brief scritto · **B** `blush` modellato · **C** `sad` modellata · **D** build atlante, backup e controlli · **E** GIF generate e controllate · **F** catalogo e test · **G** prova in gioco e `PlaytestLog` · **H** documenti (a blocchi di due classi).

- [ ] **Influencer** (`influencer.blend`). `blush`: telefono davanti al viso e mano sulla guancia, sbirciata. `sad`: scorrimento su e giù ben leggibile, tre volte, pausa con sospiro. Il telefono segue le mani; gli occhiali restano sulla testa.
  Stato: A `[ ]` B `[ ]` C `[ ]` D `[ ]` E `[ ]` F `[ ]` G `[ ]` H `[ ]`. Note: —
- [ ] **Veloce** (`veloce.blend`). `blush`: ciclo lungo con pausa e due saltelli (fotogrammi e FPS da scegliere con la GIF); codino che segue con ritardo. `sad`: testa china, mani dietro la schiena, punta del piede che disegna cerchi.
  Stato: A `[ ]` B `[ ]` C `[ ]` D `[ ]` E `[ ]` F `[ ]` G `[ ]` H `[ ]`. Note: —
- [ ] **Pesante** (`pesante.blend`). `blush`: mano al petto e dondolio dei piedi. `sad`: in piedi, si asciuga l'occhio con il dorso della mano, l'altra stringe il nodo del pareo.
  Stato: A `[ ]` B `[ ]` C `[ ]` D `[ ]` E `[ ]` F `[ ]` G `[ ]` H `[ ]`. Note: —
- [ ] **MILF** (`milf.blend`). `blush`: ventaglio e ciocca dietro l'orecchio. `sad`: due scosse della testa, poi posa da diva con il dorso della mano sulla fronte (capelli fedeli al turnaround, non al volume dell'immagine).
  Stato: A `[ ]` B `[ ]` C `[ ]` D `[ ]` E `[ ]` F `[ ]` G `[ ]` H `[ ]`. Note: —
- [ ] **Bagnina** (`bagnina.blend`). `blush`: mani sulla treccia, imbarazzo con un velo di orgoglio. `sad`: in piedi, solleva con la mano destra il fischietto sulla sua cordicella (fra clavicola e petto) e lo guarda abbattuta; il fischietto segue la mano che lo tiene (accessorio rigido, `detachable_props.py`).
  Stato: A `[ ]` B `[ ]` C `[ ]` D `[ ]` E `[ ]` F `[ ]` G `[ ]` H `[ ]`. Note: —
- [ ] **Surfista** (`surfista.blend`). `blush`: tavola piantata davanti a lei, ciocca dietro l'orecchio. `sad`: posa dell'immagine (di profilo a destra, fronte appoggiata alla tavola piantata, braccio attorno). Qui il resto della sequenza (riprendere la tavola, voltarsi) è la Fase 2; la documentazione (H) si fa dopo la Fase 2.
  Stato: A `[ ]` B `[ ]` C `[ ]` D `[ ]` E `[ ]` F `[ ]` G `[ ]` H `[ ]`. Note: —

## 5. Fase 2: logica di gioco della Surfista

Tutto al thread principale.

- [ ] Decidere cosa è animazione e cosa è codice nella sequenza di `sad` della Surfista (`enemy.gd`: `update_animation`, `game_over_pose`; `game_over_sequence.gd`): se ha la tavola già piantata (stato dell'attacco) la riprende, si volta con l'idle, la pianta e appoggia la fronte.
- [ ] Direzione fissa: **di profilo a destra**, come l'immagine, senza seguire il ragazzo.
- [ ] Implementare, provare in gioco con uno scenario di debug temporaneo (ripulito poi), GIF o registrazione.

## 6. Fase 3: chiusura

- [ ] Prova complessiva: scenetta di game over con ogni classe come ultima nemica e Fischietto con più classi insieme (`blush` in ciclo, tutte e otto le direzioni), letta con `PlaytestLog` (`test-runner` per i test, io per la lettura); ripulire gli scenari di debug.
- [ ] `reviewer` (Opus, medium) su Fase 0 e Fase 2; correggo i punti validi.
- [ ] `PROJECT_CONTEXT.md` (animazioni di `blush` e `sad` di ogni classe, Fischietto, scenetta), `CODE_MAP.md` §7 e §9 (parametri di ricetta, atlanti, catalogo), `BLENDER.md` §23, guida generica `blender.md`.
- [ ] Togliere il punto 0d da `PROSSIMI_PUNTI.md` e **cancellare questo file** (e i rimandi a lui).

## 7. Limite settimanale: registro di consumo

Il consumo reale lo vede solo l'utente. A inizio e fine di ogni sessione chiedere la percentuale e annotarla qui, per calibrare il costo di una classe.

Stima iniziale (bassa confidenza): una classe 8-15 milioni di token elaborati, tutto il lavoro 50-90 milioni, 16-24 ore di sessione. Partenza al 76% del limite settimanale: con il 24% rimasto probabilmente non basta per tutto.

| Data | % a inizio | % a fine | Cosa è stato fatto |
|---|---|---|---|
| 2026-12-05 | 76% | | check preliminare e piano |

**Se il limite è vicino:** non iniziare una classe nuova. Chiudere il sotto-passo in corso, aggiornare §0 con il prossimo passo esatto, e se una classe è finita (E) far partire prima i passi F e H; lasciare nel piano ogni valore scelto e ogni cosa rimasta a metà (backup dell'atlante nello scratchpad: annotarne il percorso).

## 8. Decisioni prese

- **GIF senza approvazione dell'utente.** Le GIF si generano e si aprono in VS Code, le controllo io e si procede; l'utente commenta quando vuole e si corregge in un passo a parte.
- Surfista `sad`: posa come nell'immagine, di profilo a destra, direzione fissa.
- Fischietto: usa il `blush` di ogni classe; la boss non è toccata.
- Riferimenti per le immagini di posa: stile e proporzioni solo dalla posa di flirt; i turnaround identificano soltanto il personaggio.
- Le immagini sono riferimenti da ricostruire, non da ritagliare.
- Nessuna posa seduta. `sad` della Pesante: si asciuga l'occhio. `sad` della Bagnina: guarda il fischietto.
- Base e boss non si toccano: hanno già le loro animazioni in gioco; le loro immagini restano nella cartella per uniformità con le altre.
- Orchestratore Opus high; subagenti solo per i compiti della tabella in §1; Blender, Pixelorama e GIMP solo dal thread principale.

## 9. Per riprendere in una nuova chat

Leggere `AGENTS.md`, poi **§0 di questo piano** e §1 (orchestrazione). Di `Docs/CODE_MAP.md` e `Docs/PROJECT_CONTEXT.md` leggere solo le sezioni utili guidandosi con l'indice (sono molto grandi), più la specifica in `PROSSIMI_PUNTI.md` (punto 0d) della classe in corso. Prima di usare Blender: skill `game-tools` e `blender-skills`, `Docs/BLENDER.md` §17-§23 (Bagnina, bacio e morte, come esempio di ricetta e di prop rigidi). Verificare che `blender`, `godot-ai` e, se serve, `pixelorama` siano collegati. Chiedere all'utente la percentuale del limite settimanale e annotarla in §7. Ogni lezione nuova su uno strumento va sia nella guida di progetto in `Docs/` sia, in forma generica, nella guida di `game-tools` (e negli script generici, se serve codice).
