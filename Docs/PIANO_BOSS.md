# Piano della boss Miss Spiaggia: sprite e animazioni

Piano di lavoro di Beatch Slash! per dare alla boss i suoi sprite e le sue animazioni, al posto del segnaposto. Le regole del gioco e lo stato dei lavori sono in `PROJECT_CONTEXT.md` (sezioni 3, 6 e 10.2). Il funzionamento tecnico corrente è in `CODE_MAP.md` (sezione 9, Nemica).

File di lavoro per Claude Code e Codex. **Lo elimina solo l'utente.**

## Indice

1. [Obiettivo e regole fisse](#1-obiettivo-e-regole-fisse)
2. [Materiale di partenza](#2-materiale-di-partenza)
3. [Animazioni previste](#3-animazioni-previste)
4. [Fasi di lavoro](#4-fasi-di-lavoro)
5. [Integrazione in Godot](#5-integrazione-in-godot)
6. [Verifiche](#6-verifiche)
7. [Punti da confermare](#7-punti-da-confermare)
8. [Da completare: scenetta di game over della boss [DA RIPRENDERE SUBITO]](#8-da-completare-scenetta-di-game-over-della-boss-da-riprendere-subito)

## Stato

Tutte le fasi sono eseguite: modello, atlante (`enemy_boss_spritesheet.png`, `enemy_boss_frames.tres`), catalogo e raffica di tre cuoricini sono in gioco e approvati dall'utente. Restano da tarare in partita danno e tempi della raffica e la durezza della boss. Dettagli tecnici in `CODE_MAP.md` e `BLENDER.md` §19.

## 1. Obiettivo e regole fisse

Miss Spiaggia ha un modello 3D proprio, reso in sprite 2D con la stessa pipeline Blender delle altre classi, e animazioni che la rendono la nemica più seducente del gioco. Le animazioni sono **solo animazioni**: non introducono meccaniche nuove.

- **Carezza (attacco da vicino):** è il solo movimento dell'animazione. Il danno segue le regole delle altre nemiche da vicino (`boss_melee`).
- **Triplo bacio (attacco da lontano):** sono tre baci normali, identici per meccanica a quello dell'Influencer, lanciati in successione rapida con una breve pausa tra l'uno e l'altro. Ognuno fa un po' più danno di quello dell'Influencer. Non esiste un tiro diverso e nessun'area d'effetto.
- **Rotazione del busto:** è solo animazione. Il cuoricino del primo e del secondo bacio parte quando il busto arriva a metà della rotazione. Quello del terzo parte quando lei tende le due braccia in avanti.
- **Statura:** più alta di tutte le altre ragazze e al massimo quanto il ragazzo. L'altezza si imposta nel modello, non ingrandendo il nodo in Godot.
- **Seno:** le misure giuste sono quelle delle tre pose, non quelle del profilo del turnaround, che sono un po' più piccole.
- **Capelli:** devono sembrare un oggetto fluido e non rigido, più morbidi di quelli delle altre ragazze.
- **Costume:** top con la sola parte anteriore (due coppe unite dall'anello centrale, punte alte appuntite) e senza filo, stringa o laccio; slip con anelli d'oro; smalto rosso sulle unghie di mani e piedi.
- **Regole degli strumenti:** Blender con la skill `blender-skills` (brief scritto prima di modellare, pipeline in ordine, validazione finale), script generici con i valori della boss in una ricetta (`Tools/blender/boss_modello.py`), anteprime sempre come GIF aperte in VS Code, ritocchi a pixel in Pixelorama e mai ritagli dell'illustrazione.

## 2. Materiale di partenza

- **Turnaround** `Assets/ConceptArt/Enemies/enemy_boss_turnaround.png`: tre viste (fronte, profilo destro, retro), approvato, senza filo anche di profilo. Riferimento per corpo, viso, costume, tiara e capelli.
- **Tre pose** in `Characters/Enemy/FlirtPoses/`, approvate: `enemy_boss_flirt_queen.png` (idle e camminata), `enemy_boss_flirt_kiss.png` (primo bacio) e `enemy_boss_flirt_close.png` (carezza). Danno il riferimento per espressione, mani, proporzioni del seno e linee del corpo in movimento.
- **Base tecnica:** `Tools/blender/classi_modello.py` e `classi_pipeline.py` (ricetta di classe, rig, pose, render a 64×64 con scala di pixel del Player), `nemica_pipeline.py` (gruppi di animazione, caduta, blush, sad) e `veloce_modello.py` (ricetta di riferimento con il bacio lanciato). L'atlante delle classi ha un gruppo per animazione e otto righe per le direzioni (up, down, right, left, up_right, up_left, down_right, down_left).

## 3. Animazioni previste

Tutte nelle otto direzioni, celle 64×64, scala 4 in Godot come le altre nemiche. Numero di fotogrammi e FPS sono proposte da affinare guardando le GIF.

| Gruppo | Fotogrammi | Descrizione |
| --- | --- | --- |
| `walk` | 8 | Dalla posa Regina: una mano tra i capelli, l'altra sul fianco che accarezza il gluteo, bacino che ondeggia in modo ben visibile (camminata da passerella). |
| `idle` | 8 | Posa Regina da ferma: mano tra i capelli, l'altra sul costume, respiro lento, peso che passa da un fianco all'altro, capelli che ondeggiano. |
| `flirt` (carezza) | 12 | Si ferma davanti al ragazzo. La mano destra accarezza il seno sul top, la sinistra scende sul gluteo e sulla coscia, con S-curve del corpo e sguardo ammiccante. Dalla posa Close. |
| `kiss` (triplo bacio) | 24 circa | Rotazione del busto a sinistra, primo bacio con il braccio destro girando il busto a destra (cuoricino a metà rotazione), poi lo stesso al contrario verso l'altro lato (secondo cuoricino a metà rotazione), poi le due mani alla bocca e le braccia tese in avanti come una regina che manda un bacio ai sudditi (terzo cuoricino all'estensione). Breve pausa tra i tre baci. |
| `dead` | 8 | Caduta a sedere, come le altre nemiche, riadattata alla statura e ai capelli lunghi. Non in loop. |
| `blush`, `sad` | 8 e 6 | Pose della scenetta di game over, richieste dal codice quando la boss è l'attaccante. |

Capelli e gioielli seguono ogni animazione con movimento secondario: ritardo e oscillazione rispetto al capo, più marcati nella camminata, nel bacio largo e nella caduta.

## 4. Fasi di lavoro

Ogni fase si chiude con GIF per l'utente e con l'aggiornamento della documentazione secondo `AGENTS.md`.

### Fase 0. Misure e brief

- Misurare altezza del ragazzo e della nemica base nel modello e in pixel di sprite (`GIRL_H` della base, cella 64, scala 4). Fissare la statura della boss: più alta di tutte le nemiche, poco sotto il ragazzo, così lo sprite sta nella cella 64×64 come il suo.
- Ricavare dalle tre pose le misure del seno, dei fianchi e dei glutei e usarle ovunque.
- Scrivere il brief Blender (skill `blender-skills`): sagoma, proporzioni, materiali, ossa, pose chiave. Verificare che gli strumenti `blender`, `pixelorama` e `godot-ai` siano collegati.

### Fase 1. Modello

- Nuova ricetta `Tools/blender/boss_modello.py` sopra `classi_modello.py`, su `boss.blend` partendo da `base_personaggio.blend`. Corpo e testa dal turnaround, volumi di seno e glutei dalle pose (`BODY_VOLUMES`).
- **Statura:** `classi_modello.py` fissa la scala sul mento della base, quindi tutte le classi hanno la stessa altezza. Aggiungere un parametro generico di altezza (gambe e busto più lunghi, testa invariata), con 1.0 come valore predefinito, senza valori della boss dentro la logica.
- Costume: top a due coppe senza filo, slip con anelli d'oro, bracciali, cavigliera, cerchi alle orecchie, tiara a conchiglia con gemme magenta, smalto rosso. Palette dal turnaround.
- **Capelli:** un'unica massa lunga fino ai fianchi, con ciocche e riflessi blu notte, pesata su una catena di più ossa invece del solo osso `hair` delle altre classi, per ricevere il movimento secondario. Controllare che davanti non copra il seno.
- Controlli a 64 px: costume leggibile (non deve sembrare nuda), viso, tiara e smalto riconoscibili.

### Fase 2. Rig e pose chiave

- Pose di riferimento tratte dalle tre illustrazioni (Regina, Bacio, Close), confrontate sovrapposte al modello.
- Estendere il rig con i controlli necessari: mano nei capelli senza compenetrazione, mano sul gluteo e sul seno, due mani alla bocca, rotazione del busto sinistra e destra.

### Fase 3. Animazioni

Nell'ordine, ognuna con GIF nelle otto direzioni e conferma dell'utente prima della successiva.

1. `idle`: la più semplice, serve a validare la posa Regina e la catena dei capelli.
2. `walk`: stesso gesto in movimento. Il passo delle gambe e il movimento del bacino sono quelli del Player, come per le altre ragazze, con la rotazione del bacino aumentata solo un po' (eccezione approvata per la boss): l'ondeggiare deve vedersi chiaramente mentre cammina.
3. `flirt` (carezza): dalla posa Close, con un fotogramma chiave in cui parte il danno.
4. `kiss` (triplo bacio): è la più complessa, con tre fotogrammi chiave dei cuoricini e il punto di partenza di ognuno ricavato in Blender dalla mano tesa (`classi_pipeline.py:bone_anchor_offsets`).
5. `dead`, `blush`, `sad`: riuso di `fall()`, `blush()` e `sad()` della pipeline, adattati alla statura.

### Fase 4. Atlante e metadati

- Render con `classi_pipeline.py` (o una sua estensione generica per più gruppi di attacco) in `Assets/Characters/Enemy/enemy_boss_spritesheet.png` e `enemy_boss_frames.tres`. I gruppi sono walk, flirt, kiss, idle, dead, blush e sad.
- `verifica_nemica.py:check_enemy()` esteso ai nuovi gruppi: mesh finite, piedi, braccia, nessun pixel opaco sul bordo della cella, tempi e loop, numero di regioni.
- Pixelorama solo per pixel isolati da ritoccare (occhi, tiara, gioielli).

## 5. Integrazione in Godot

- **Catalogo** `Files/enemy_classes.csv`: le righe `boss_melee` e `boss_ranged` passano da segnaposto a `frames` = `enemy_boss_frames.tres`, con `hair_tones` e `costume_tones` dell'atlante, e perdono `placeholder_tint` e `placeholder_scale`. I due modi di attacco condividono lo stesso atlante.
- **Animazione per modo:** oggi ogni classe gioca `flirt_<dir>`. Servono una colonna che scelga il gruppo (`attack_anim`: `flirt` per la carezza, `kiss` per il triplo bacio) e una colonna con i fotogrammi dei tre cuoricini (`attack_frames`), più i tre punti di partenza `kiss_from` (uno per cuoricino e per direzione).
- **`Scripts/enemy.gd`:** `attack()` per la classe con più fotogrammi riavvia il gruppo `kiss` da zero e lancia un `KissProjectile` a ogni fotogramma chiave, invece di uno solo all'inizio. Il ciclo del gruppo dura `attack_time`. Il danno di ogni cuoricino atterra all'arrivo, come per l'Influencer. Il Fischietto e la Borsa di Conchiglie restano senza effetto su di lei e vanno controllati con tre cuoricini.
- **Sistema di attacco a distanza:** diventa una raffica. Una raffica sono tre cuoricini in rapida successione, ognuno con il proprio danno, seguita da una pausa fino alla raffica successiva. `attack_time` è l'intervallo tra l'inizio di due raffiche e comprende la sequenza e la pausa. L'Influencer resta con un cuoricino per attacco.
- **Danno e tempi:** oggi `boss_ranged` fa danno ×1,6 per attacco ogni 2,4 s. Con la raffica il danno è per cuoricino e deve restare superiore a quello del cuoricino dell'Influencer (×0,8). Taratura con `PlaytestLog` (evento `ATTACK` per cuoricino), vedi sezione 7.
- **Statura in scena:** verificare collider (52), `Hurtbox` e `ring_radius` con lo sprite più alto, `puff_scale` dello sbuffo, ombra a terra e anello rosa dell'aura sulle altre nemiche.
- **Scenetta di game over:** `blush` e `sad` della boss devono esistere, altrimenti la scenetta cerca animazioni mancanti.
- **Test** `tests/test_enemy_classes.gd`: aggiornare le attese di catalogo e SpriteFrames della boss.

## 6. Verifiche

- GIF di ogni animazione nelle otto direzioni con `spriteframes_gif.py` (`Docs/GODOT.md`), aperte in VS Code senza che l'utente le chieda.
- `check_enemy()` in Blender e test `enemy_classes` e `enemy_frames` in Godot.
- Scenario di debug temporaneo all'ondata 5, una volta per modo di attacco: la boss arriva, attacca, cade, e per il triplo bacio si contano i tre cuoricini, i loro tempi e il danno. Poi si pulisce.
- `PlaytestLog` per leggere danni, intervalli e durezza della boss. Le righe di debug nel codice di gioco si tolgono a test finito.

## 7. Decisioni e punti da tarare

Approvati: la camminata con bacino mosso come quello del Player e un po' più ampio, i gesti con le mani come da piano, il danno per cuoricino superiore a quello dell'Influencer e il sistema a raffica di tre colpi.

- **Triplo bacio:** valore del danno per cuoricino, intervallo tra i tre colpi, pausa tra una raffica e l'altra e `attack_time` complessivo, da tarare in partita.
- **Leggibilità a 64 px:** mano tra i capelli, mano sul gluteo e due mani alla bocca devono restare chiare anche nelle direzioni di spalle (up, up_left, up_right). Se un gesto non si legge, si ingrandisce o si semplifica, non si perde il tono dell'animazione.
- **Cella:** 64×64 basta se la boss resta più bassa del ragazzo con le braccia alzate. Altrimenti si allarga la cella per la sola boss, con offset da ricalcolare.

## 8. Da completare: scenetta di game over della boss [DA RIPRENDERE SUBITO]

Oggi la boss ha nell'atlante i gruppi `blush` e `sad` generici, derivati dalla nemica base: nessuna animazione di game over propria. Va completata la scenetta (`Scripts/game_over_sequence.gd`, `CODE_MAP.md` sezione 7), che ora fa baciare la nemica vincente dal ragazzo, la fa arrossire e li fa uscire in diagonale, e fa piangere (`sad`) le altre.

**Se la boss è l'ultima nemica che ha colpito il ragazzo (vince lei) (fatto)**
- Reazione `react`: con il dorso della mano destra solleva la chioma e gira la testa dalla parte opposta, occhi chiusi e sorriso da diva; niente rossore.
- Bacio `kiss_win`: lei si avvicina in linea retta (le collisioni non contano), gli prende il mento con la mano sinistra, lo tira a sé e lo bacia, alzando una gamba piegata all'indietro; il ragazzo gioca `kissed` (si china verso di lei, non si ritrae) e sopra la sua testa compaiono i cuoricini. Poi si girano sul posto mano nella mano (`hand_ready`) prima di partire.
- Uscita: è lei a prendere la mano di lui (`hand_take`: gliela afferra e la solleva, lui ha il braccio lungo il fianco e si lascia portare) e poi `walk_hand` (lei e lui) nella direzione solita, con la sua camminata sculettando, lei con la destra e lui con la sinistra; dalla testa di lui escono cuoricini uno alla volta come fumo. I nomi dei gruppi stanno nel catalogo (`win_react_anim`, `win_kiss_anim`, `win_walk_anim`).

**Se la boss è tra le perdenti (fatto, da approvare in gioco con le GIF)**
- Dall'inizio della scenetta, mentre il ragazzo e la ragazza che ha vinto si avvicinano, la boss resta in una posa di stupore in loop (`shock_idle`): incredula e sconvolta perché un'altra l'ha battuta, si prende la testa tra le mani con la bocca aperta, tremando appena. Disegnata nelle otto direzioni, perché guarda il ragazzo che si muove.
- Nel momento in cui il ragazzo fa partire il bacio verso la vincitrice (stesso istante del suo `kiss_right`), la boss gioca `rage` una volta sola (la disperazione con i piedi che battono a terra), poi resta in `rage_idle` per sempre, sempre con lo sguardo su di lui.
- La sequenza è stupore → bacio → rabbia → rabbia in idle e vale solo per la boss; le altre perdenti restano ferme fino alla partenza della coppia e poi giocano `sad`. La colonna `lose_wait_anim` del catalogo (accanto a `lose_anim` e `lose_hold_anim`) indica il gruppo di stupore (dettagli in `CODE_MAP.md`).

**Animazioni della boss perdente già disponibili (fatto)**
- Si dispera e sbatte i piedi a terra con il movimento congiunto delle braccia, poi resta a guardare il ragazzo arrabbiata e non triste: braccia tese verso il basso, appena piegata in avanti, sguardo duro. Gruppi `rage` (una volta sola) e `rage_idle` (in loop), scelti dalle colonne `lose_anim` e `lose_hold_anim` del catalogo (`CODE_MAP.md`).

**Cosa serve**
- Nuovi gruppi nell'atlante della boss (Blender, `Tools/blender/boss_animazioni.py` e `boss_morte.py` come base): reazione al bacio (capelli sollevati con il dorso della mano, faccia girata), bacio al ragazzo con la gamba alzata, camminata mano nella mano, disperazione con i piedi che battono a terra. Le direzioni da fare sono quelle che la scenetta usa.
- Animazioni del ragazzo: il bacio con lei, la camminata mano nella mano; un effetto di cuoricini che svolazzano sopra la sua testa.
- `game_over_sequence.gd`: scelta della coreografia per la boss e per le perdenti, spostamenti, tempi, uscita; nuove animazioni nel catalogo (nome del gruppo di reazione e di disperazione per classe, in modo che `GameOverSequence` non conosca la boss).
- Sprite a 64 px: la gamba alzata e le mani nei capelli devono restare leggibili; controllarle con GIF.
