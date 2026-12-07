# Grafica disegnata al posto della pixel art: prova sul ragazzo

Il punto aperto «Grafica 2D disegnata al posto della pixel art» (`Docs/PROJECT_CONTEXT.md`, punti aperti) si prova prima sul solo ragazzo, che ha meno animazioni, in due modi diversi. L'utente confronta i due risultati in gioco e sceglie il metodo da estendere agli altri personaggi.

- **Alternativa A, 2D disegnato e animato a ossa:** cinque disegni per direzione, divisi in parti, mossi da uno scheletro 2D in Godot.
- **Alternativa B, 3D rifinito con resa da illustrazione:** il modello Blender del ragazzo, rifatto a mano nei dettagli, renderizzato ad alta risoluzione con toni piatti e contorno, senza pixel art.

Entrambe partono dagli stessi nuovi riferimenti (fase 1) e arrivano allo stesso tipo di prodotto: atlanti e `SpriteFrames` con gli stessi nomi di animazione di oggi, così `boyfriend.gd` e le scenette non cambiano.

## Indice

0. [Come si lavora](#0-come-si-lavora)
1. [Il ragazzo oggi: cosa va rifatto](#1-il-ragazzo-oggi-cosa-va-rifatto)
2. [Fase 1, comune: nuovi turnaround v2](#2-fase-1-comune-nuovi-turnaround-v2)
3. [Formato degli sprite in gioco, comune alle due alternative](#3-formato-degli-sprite-in-gioco-comune-alle-due-alternative)
4. [Alternativa A: 2D disegnato e animato a ossa](#4-alternativa-a-2d-disegnato-e-animato-a-ossa)
5. [Alternativa B: 3D rifinito con resa da illustrazione](#5-alternativa-b-3d-rifinito-con-resa-da-illustrazione)
6. [Confronto e scelta](#6-confronto-e-scelta)
7. [Dopo la scelta](#7-dopo-la-scelta)

## 0. Come si lavora

Vale per Claude Code e per Codex, in ogni passo.

- **Strumenti:** prima di usare Blender, GIMP, Pixelorama o Godot AI applicare la skill `game-tools` (`C:\Users\stefa\.agent-knowledge\game-tools\SKILL.md`), la guida generica in `references/` e quella del progetto (`Docs/BLENDER.md`, `Docs/GIMP.md`, `Docs/GODOT.md`). Per Blender anche `blender-skills` (`blender-director/SKILL.md`, sequenza obbligatoria). All'inizio verificare che i server MCP necessari (`blender`, `gimp`, `godot-ai`) rispondano; se uno manca, fermarsi e dirlo all'utente.
- **Script generici:** ogni script per gli strumenti è riutilizzabile così com'è; percorsi, dimensioni, colori e valori del ragazzo stanno in un file di ricetta in `Tools/<strumento>/`. Prima di scrivere una funzione nuova controllare `C:\Users\stefa\.agent-knowledge\game-tools\scripts\<strumento>\` (per esempio `gimp/tone_trace.py`, `gimp/trace_reference.py`, `gimp/layer_ops.py`, `godot/spriteframes_gif.py`, `blender/pose_keys.py`).
- **Ricalcare, non ritagliare:** le parti si ottengono ricalcando toni e contorni dei riferimenti e ridisegnandoli come forme pulite; non si incollano pezzi delle immagini di Codex. A mano si disegna solo ciò che i riferimenti non mostrano (parti coperte, giunture).
- **Numeri prima del codice:** misurare sui riferimenti (righe di mento, occhi, attaccatura, larghezze) con una griglia di righe e colonne e confrontare modello o disegno affiancato al concept alla stessa scala. È il metodo che l'utente ritiene migliore per riprodurre fedelmente i concept.
- **Mostrare senza far entrare in gioco:** dopo ogni passo visivo aprire in VS Code (`code --reuse-window`) le immagini e le GIF animate di tutte le animazioni nelle otto direzioni, con i tempi del gioco (`spriteframes_gif.py`), senza aspettare che l'utente lo chieda. Le immagini sono statiche solo per ciò che non si muove.
- **Verifica in gioco:** a fine alternativa uno scenario di debug temporaneo con Godot AI (avvio, screenshot, log), poi rimosso.
- **File della prova:** gli asset della prova stanno in cartelle proprie (sezione 3) e non sostituiscono quelli del gioco finché l'utente non sceglie. Alla scelta si cancella la prova scartata; nel progetto restano solo le risorse in uso.
- **Animazioni:** naturali e misurate (muovere solo la parte che si muove davvero, ampiezze piccole), ma con un minimo di movimento del corpo anche nei gesti fermi, altrimenti il personaggio sembra una statua.
- **Documenti:** a ogni passo concluso aggiornare `Docs/PROJECT_CONTEXT.md` (stato del punto), `Docs/CODE_MAP.md` (file, scene, valori tecnici) e le guide degli strumenti usati, generica e di progetto, con le lezioni verificate. Spuntare qui le caselle.
- **Commit:** li fa l'utente.

## 1. Il ragazzo oggi: cosa va rifatto

Riferimenti attuali: `Assets/ConceptArt/Boyfriend/boyfriend_turnaround.png` (identità: fronte, profilo destro, retro) e `Characters/Illustrations/boyfriend_pose.png` (stile della posa idle). Il turnaround vince sui dettagli del costume: la posa ha tasche a soffietto bordate di bianco che il turnaround non ha.

Sprite in gioco: `Assets/Characters/Boyfriend/boyfriend_spritesheet.png` (celle 64×64, righe = animazione*8 + direzione nell'ordine delle nemiche: up, down, right, left, up_right, up_left, down_right, down_left), `boyfriend_frames.tres`, `boyfriend_victory_scratch.png`. In gioco l'`AnimatedSprite2D` ha scala 4, filtro nearest, offset (0, −5); la figura è alta circa 48 pixel d'arte (righe 5–53, piedi alla riga 53), cioè circa 192 pixel a schermo.

Animazioni da rifare in entrambe le alternative (fotogrammi, FPS, direzioni):

| Gruppo | Fotogrammi | FPS | Ripetizione | Direzioni | Contenuto |
|---|---|---|---|---|---|
| `idle` | 6 | 5 | loop | 8 | al sole, mani sui fianchi, mento alzato, occhi chiusi, respira solo il busto |
| `glance` | 8 | 8 | una volta | 8 | corpo verso il basso, testa (fino a 90°) e busto (fino a 30°) girati un attimo verso la nemica |
| `admire` | 8 | 6 | loop | 8 | rivolto alla nemica, sporto in avanti, testa inclinata, mano destra al mento, sinistra sul fianco, ondeggia |
| `flex` | 8 | 8 | loop | 8 | doppio bicipite col petto in fuori, a impulsi |
| `walk` | 8 | 12,8 | loop | 8 | il passo della coppia nelle scenette |
| `kiss` | 14 | 10 | una volta | 8 | mano destra alle labbra (3–4, occhi chiusi al 4), braccio disteso dal 6, poi torna giù |
| `kissed` | 24 | 10 | una volta | 8 | si china verso la boss col mento in su, occhi chiusi dal 7, dal 16 passa a `hand_ready` |
| `walk_hand` | 8 | 12,8 | loop | 8 | passo con il braccio sinistro teso in avanti |
| `hand_ready` | 6 | 6 | loop | 8 | in piedi, braccia lungo i fianchi |
| `hand_take` | 8 | 10 | una volta | 8 | il braccio sinistro viene portato avanti e in alto dalla mano di lei |
| `rest_stretch` | 20 | 10 | una volta | solo down | braccia in alto a V, schiena inarcata |
| `rest_scratch` | 28 | 10 | una volta | solo down | mano destra accanto alla testa, gratta |
| `rest_look` | 23 | 8 | una volta | solo down | testa e busto girano a sinistra e a destra |
| `victory_scratch` | come oggi | come oggi | una volta | down_left | gesto della scenetta di vittoria |

I tempi e le pose delle chiavi esistono già come tabelle in Blender (`ragazzo_pipeline.py`: `ANIMS`, `KISS`, `hands_on_hips()`; `ragazzo_riposo.py` con `pose_keys.py`; `ragazzo_scenetta.py`): sono il riferimento di tempi e gesti per entrambe le alternative.

## 2. Fase 1, comune: nuovi turnaround v2

Le tre viste attuali non descrivono in modo coerente i lati della testa (attaccatura, basette, barba, orecchie) e mancano i tre quarti. Servono due nuovi fogli generati da Codex, che **non sostituiscono** il turnaround attuale.

- **Foglio A, `Assets/ConceptArt/Boyfriend/boyfriend_turnaround_v2.png`:** cinque viste a figura intera all'altezza degli occhi, in proiezione ortografica, nella stessa posa neutra: fronte, tre quarti davanti rivolto a destra, profilo destro, tre quarti dietro rivolto a destra, retro. Serve all'alternativa B come riferimento di modellazione e a entrambe come identità.
- **Foglio B, `Assets/ConceptArt/Boyfriend/boyfriend_turnaround_top_v2.png`:** le stesse cinque viste viste dalla camera del gioco (ortografica, dall'alto di circa 25°). Serve all'alternativa A come base dei disegni per direzione e all'alternativa B come confronto del render in gioco.
- Corrispondenza con le direzioni del gioco: fronte = `down`, tre quarti davanti a destra = `down_right`, profilo destro = `right`, tre quarti dietro a destra = `up_right`, retro = `up`. Le tre direzioni a sinistra si ottengono specchiando.
- Prompt in `Tools/concept/boyfriend_turnaround_v2_prompts.json`. Ordine: prima il foglio A, approvazione dell'utente, poi il foglio B con il foglio A allegato come identità.

Passi:

- [ ] Codex genera 2-3 candidati del foglio A (fuori dal progetto), l'utente sceglie, Codex salva il file scelto.
- [ ] Controllo di coerenza sul foglio A: con la griglia di righe e colonne verificare che mento, occhi, attaccatura, orecchie e spalle stiano alla stessa altezza nelle cinque viste, e che basette, barba e ciuffo siano costruiti allo stesso modo. Ogni incoerenza si corregge in GIMP sul foglio, con ritocco localizzato, prima di andare avanti.
- [ ] Codex genera 2-3 candidati del foglio B, l'utente sceglie, controllo di coerenza come sopra (altezze relative coerenti con lo scorcio dall'alto).
- [ ] Aggiornare `Docs/PROJECT_CONTEXT.md` e `Docs/CODE_MAP.md` (nuovi concept).

**Specchiatura e asimmetrie:** il ciuffo spostato su un lato e la luce delle ombre cambiano lato quando una vista viene specchiata. Nella prova si accetta la specchiatura. Se l'utente nota il difetto, si disegnano anche le tre viste a sinistra nell'alternativa A; l'alternativa B non ha il problema perché rende le otto direzioni dal modello.

## 3. Formato degli sprite in gioco, comune alle due alternative

- **Scala e celle:** la figura resta alta circa 192 pixel a schermo. Celle 256×256 con l'`AnimatedSprite2D` a scala 1 invece di 64×64 a scala 4; offset ricalcolato in modo che i piedi cadano dove cadono oggi (oggi (0, −5) × 4 = (0, −20) a schermo, da rimisurare sul nuovo atlante). Collider, `HitZone`, origine per l'ordinamento in y e posizione nelle scenette restano invariati.
- **Filtro:** `texture_filter` lineare sul nodo del ragazzo (oggi nearest). Gli altri personaggi restano pixel art durante la prova: il contrasto è previsto e si giudica il ragazzo da solo e affiancato.
- **Atlanti:** un atlante per animazione (`boyfriend_<gruppo>.png`), perché un atlante unico con celle 256 supera il limite di 16384 pixel delle texture. Lo `SpriteFrames` usa `AtlasTexture` su atlanti diversi; i nomi delle animazioni (`idle_down`, `kiss_right`, `rest_look_down` e così via) restano quelli di oggi.
- **Ombra a terra:** il contratto attuale (alpha solo 0, 97, 255; `ground_split.gdshader` separa corpo e ombra con la soglia 0,5) non regge i bordi sfumati del filtro lineare: i pixel di bordo con alpha sotto 0,5 verrebbero disegnati come ombra. Per i nuovi sprite l'ombra va in un atlante separato con la stessa griglia (`boyfriend_<gruppo>_shadow.png`), disegnato dal nodo `GroundShadow` al posto della separazione per alpha. Adattare `Scripts/ground_shadow.gd` in modo che accetti una texture ombra dedicata, mantenendo il comportamento attuale per Player e nemiche.
- **Cartelle della prova:** `Assets/Characters/Boyfriend/Prova2D/` e `Assets/Characters/Boyfriend/Prova3D/`, ciascuna con atlanti, ombre e `boyfriend_frames.tres`. Il `boyfriend_frames.tres` attuale non si tocca fino alla scelta.
- [ ] Adattamento di `ground_shadow.gd` per la texture ombra dedicata, con verifica che Player e nemiche restino identici.
- [ ] Aggiornare `Docs/CODE_MAP.md` (formato dei nuovi atlanti, ombra dedicata).

## 4. Alternativa A: 2D disegnato e animato a ossa

Idea: cinque disegni del ragazzo (uno per direzione) divisi in parti a livelli; in Godot uno scheletro 2D per direzione muove le parti; le animazioni si «cuociono» in atlanti, così il gioco usa ancora un `AnimatedSprite2D`.

### 4.1 Disegni per direzione e parti (GIMP)

- [ ] Per ognuna delle cinque viste del foglio B creare un file GIMP `Tools/gimp/ragazzo_2d_<direzione>.xcf` alla risoluzione di lavoro: figura alta circa 384 pixel (il doppio di quella in gioco, poi ridotta a metà nella cottura per bordi puliti).
- [ ] Ricalcare la vista con `tone_trace.py` e `trace_reference.py` (zone di tono e contorni misurati sul riferimento, levigati e ridipinti come forme vettoriali con la palette campionata dal turnaround con `sample_palette.py`). Il riferimento resta un livello nascosto.
- [ ] Dividere in livelli, uno per parte: capelli dietro, testa (viso senza occhi), orecchie, capelli davanti, barba e basette, occhi aperti, occhi chiusi, sopracciglia, bocca (sorriso, labbra a bacio), collo con collanina, busto, bacino con bermuda, braccio superiore sinistro e destro, avambraccio sinistro e destro, mani (aperta, sul fianco, al mento, a pugno, alle labbra), coscia sinistra e destra (gamba dei bermuda), gamba e piede sinistro e destro.
- [ ] Completare a mano le parti coperte, nello stesso stile: dischi di spalla, anca e ginocchio che restano chiusi quando la parte ruota, interno delle braccia sotto le mani sui fianchi, retro del busto sotto i capelli.
- [ ] Varianti della testa per i gesti che girano il capo (`glance`, `rest_look`, `admire`): oltre alla vista della direzione, le teste di tre quarti e di profilo nella stessa scala, ricalcate dalle viste vicine del foglio B. In 2D le ossa non ruotano in profondità: una rotazione della testa oltre pochi gradi si fa sostituendo il disegno.
- [ ] Esportare ogni livello come PNG trasparente in `Tools/gimp/ragazzo_2d/<direzione>/<parte>.png` e un file di ricetta `Tools/gimp/ragazzo_2d_pivot.json` con il punto di rotazione di ogni parte (spalla, gomito, polso, anca, ginocchio, collo, base della testa) e l'ordine di disegno. Lo script di esportazione è generico e va in `game-tools/scripts/gimp/` (prima controllare se `layer_ops.py` lo copre già).
- [ ] Mostrare all'utente le cinque viste ricomposte dai livelli affiancate al foglio B (devono coincidere), e una tavola con le parti separate.

### 4.2 Scheletri in Godot

- [ ] Scena di lavoro `Tools/godot/ragazzo_2d_rig.tscn` (fuori dalle scene di gioco): per ogni direzione un `Node2D` con `Skeleton2D` e catena di `Bone2D`: bacino (radice), schiena, petto, collo, testa; spalla, braccio, avambraccio, mano per lato; coscia, gamba, piede per lato. Le parti sono `Sprite2D` figli delle ossa, con `z_index` dall'ordine della ricetta e il pivot dalla ricetta. Le direzioni a sinistra sono le stesse scene con `scale.x = -1`.
- [ ] Busto e bermuda che si piegano: dove una rotazione rigida apre una fessura, usare `Polygon2D` con pesi sulle ossa (schiena e petto, bacino e cosce) invece di uno `Sprite2D`.
- [ ] Controllo: ogni rig a riposo coincide con la vista del foglio B (sovrapposizione al pixel della figura ricomposta).

### 4.3 Animazioni

- [ ] Un `AnimationPlayer` per rig, un'animazione per gruppo della tabella della sezione 1 con gli stessi fotogrammi e FPS. Tracce: rotazione e posizione delle ossa, `texture` o `visible` delle parti sostituite (occhi chiusi, mani, teste girate, labbra a bacio).
- [ ] Gesti e tempi presi dalle tabelle di Blender (sezione 1): gli angoli 3D si traducono a mano in rotazioni 2D per ogni direzione, guardando il render Blender dello stesso fotogramma come riferimento della posa. Dove la rotazione rigida non basta (braccia alzate di `flex` e `rest_stretch`, braccio teso di `kiss`, `walk_hand` e `hand_take` verso la camera), disegnare la parte nella nuova posizione invece di ruotarla.
- [ ] `walk`: ciclo di otto pose per direzione, con alternanza delle gambe e del braccio; nelle viste fronte e retro le gambe si accorciano e allungano (scala verticale della parte o disegno sostituito) per dare la profondità del passo.
- [ ] GIF di ogni gruppo in ogni direzione dalla scena di lavoro e revisione dell'utente prima della cottura.

### 4.4 Cottura in atlanti

- [ ] Script `@tool` generico (`game-tools/scripts/godot/`, ricetta in `Tools/godot/`) che, per ogni rig, gruppo e fotogramma, rende la scena in un `SubViewport` trasparente 512×512, riduce a 256×256, scrive gli atlanti di `Prova2D/` e lo `SpriteFrames` con i nomi di sezione 3.
- [ ] Ombra: per ogni fotogramma la sagoma del corpo schiacciata a terra (come la proiezione verticale delle sagome di oggi) nel colore #3a1418 con alpha 97/255, scritta nell'atlante ombra.
- [ ] Verifica: numero di animazioni e fotogrammi uguale a quello del `.tres` attuale; piedi alla stessa riga in tutte le celle a riposo; GIF di tutto.

### 4.5 Costi e rischi

- Lavoro manuale per ogni direzione e ogni gesto; le animazioni sono più rigide di quelle 3D, con l'aspetto «a marionetta» dove le parti ruotano.
- Somiglianza alta ai disegni, perché sono disegni.
- Estendere agli altri personaggi moltiplica il lavoro: la nemica ha decine di gruppi e otto classi, la boss quindici gruppi.

## 5. Alternativa B: 3D rifinito con resa da illustrazione

Idea: stessa pipeline di oggi (modello e rig in Blender, render di ogni fotogramma in ogni direzione), ma con un modello rifatto a mano nei dettagli e una resa che imita il disegno, ad alta risoluzione e senza pixel art. Le animazioni esistenti si riusano.

Da non rifare: proiettare i disegni del turnaround sulla superficie della testa. È stato provato (`Docs/BLENDER.md`, «Prova: personaggi nello stile dei concept») e dà cuciture e lati incoerenti. In questa alternativa capelli, basette e barba sono forme 3D modellate; solo il viso frontale usa disegni.

### 5.1 File di lavoro

- [ ] Aprire `Tools/blender/ragazzo.blend` e salvarlo come `Tools/blender/ragazzo_illustrato.blend`: la prova non tocca il modello che genera gli sprite attuali. Script e ricetta della prova in `Tools/blender/ragazzo_illustrato.py` (valori del ragazzo) sopra funzioni generiche in `game-tools/scripts/blender/`.
- [ ] Riferimenti in scena: le cinque viste del foglio A come Empty immagine allineati al modello (`add_refs`, esteso a tre quarti ruotati di ±45°), alla scala del rig (879/759 = 1,158).

### 5.2 Modello

- [ ] Corpo: confrontare il corpo attuale con le cinque viste del foglio A sulla griglia di righe e colonne (spalle, petto, vita, cosce, polpacci) e correggere le proporzioni dove differiscono, con la scultura o spostando i vertici per fasce; le viste di tre quarti controllano i volumi che fronte e profilo non mostrano.
- [ ] Testa: forma della testa, mascella, orecchie e naso modellati sulle cinque viste.
- [ ] Capelli: ciocche modellate a mano come gruppi di volume (ciuffo spostato sul lato come nel foglio A, lati corti, nuca), non generate dalle sagome. Ogni ciocca con 2-3 toni e la banda di luce del disegno. Confronto con le cinque viste finché la sagoma coincide.
- [ ] Basette e barba: guscio separato sopra la testa (spessore di 1-2 mm nel modello), con i bordi disegnati come curve che seguono il foglio A: basette che scendono davanti alle orecchie e si uniscono alla barba, barba corta lungo la mascella, baffi uniti alla barba, pizzetto triangolare e pelle nuda sotto il labbro inferiore.
- [ ] Viso: occhi verdi, sopracciglia e bocca come decalcomanie disegnate (texture con trasparenza) ricalcate dalla vista frontale del foglio A, proiettate solo sulla parte anteriore della testa. Varianti per occhi chiusi, sorriso e labbra a bacio, scambiate dalle animazioni con un nodo di miscelazione o un indice di texture comandato da una proprietà animata.
- [ ] Bermuda: forma, coulisse con fiocco in geometria, tasche e cuciture come linee nella texture.
- [ ] Collanina: perline in geometria come oggi, ridimensionate per la risoluzione alta.
- [ ] Render del modello nelle cinque viste del foglio A, affiancato al foglio, fino all'approvazione dell'utente.

### 5.3 Resa (shader, contorno, luce)

- [ ] Materiali toon a tre toni piatti (`Shader to RGB` e `ColorRamp` CONSTANT come oggi) con i colori campionati dal foglio A; banda di luce sui capelli.
- [ ] Contorno esterno: guscio invertito (modificatore `Solidify` con normali invertite e materiale scuro con backface culling) nel colore #3a1418, spessore tarato per circa 3 pixel nella cella 256.
- [ ] Linee interne (muscoli, mento, orecchie, bordo dei bermuda): Line Art di Grease Pencil per pieghe e bordi di sovrapposizione, oppure linee disegnate nella texture dove il Line Art è irregolare. Il contorno Freestyle è già risultato irregolare e non si usa.
- [ ] Render: celle 256×256 con la stessa camera (`CamSprite`, elevazione 25°, `ORTHO = 2.2*64/48`, `TARGET_Z` 1.0), anti-aliasing acceso (più campioni, `filter_size` circa 1,5), sfondo trasparente. Luce fissa rispetto alla camera come oggi, così le otto direzioni hanno la luce dallo stesso lato.
- [ ] Il viso non è più timbrato a pixel (`stamp_face`): lo disegnano le decalcomanie.
- [ ] Prova su un solo fotogramma `idle` in tutte le direzioni, affiancata al foglio B, prima di rendere tutto.

### 5.4 Animazioni e atlanti

- [ ] Riusare `ANIMS`, `KISS`, le tabelle dei gesti di riposo e della scenetta: stesse pose e stessi tempi. Ricontrollare solo le pose in cui la nuova chioma o le mani intersecano il corpo.
- [ ] Funzione di build a lotti come `build_boyfriend_steps()` che scrive un atlante per gruppo in `Prova3D/`, l'atlante ombra (proiezione verticale del corpo come oggi, in un'immagine separata) e lo `SpriteFrames`.
- [ ] Verifica: animazioni e fotogrammi uguali al `.tres` attuale, GIF di tutto.

### 5.5 Costi e rischi

- Riusa rig, animazioni, camera e strumenti: il costo maggiore è il modello (capelli, barba, viso) e la resa.
- Animazioni fluide e otto direzioni coerenti per costruzione.
- Il risultato può sembrare un «3D cel-shaded» più che un'illustrazione: contorno di spessore uniforme, linee interne meno espressive, viso meno vivo del disegno. La somiglianza ai concept dipende dalla qualità della modellazione.
- Estendere agli altri personaggi: stesso lavoro di modello e resa per ciascuno, animazioni già pronte.

## 6. Confronto e scelta

- [ ] GIF affiancate, per ogni gruppo e direzione: pixel art attuale, alternativa A, alternativa B.
- [ ] Scenario di debug temporaneo in gioco: un tasto scambia lo `SpriteFrames` del ragazzo tra attuale, `Prova2D` e `Prova3D` (e la texture dell'ombra), con nemiche che attaccano per far partire `glance`, `admire` e `flex`, e le scenette di game over e vittoria. Screenshot con Godot AI. Lo scenario si rimuove dopo.
- [ ] Criteri da presentare all'utente: somiglianza al turnaround e alla posa, fluidità, leggibilità alla dimensione di gioco, coerenza tra le direzioni, tempo speso e stima per estendere il metodo a protagonista, nemiche e boss.
- [ ] Decisione dell'utente.

## 7. Dopo la scelta

- [ ] Il metodo scelto sostituisce gli asset del ragazzo: gli atlanti della prova vanno in `Assets/Characters/Boyfriend/` al posto di quelli attuali, `boyfriend.tscn` passa a scala 1, filtro lineare e nuovo offset.
- [ ] Cancellare la prova scartata, la cartella della prova e i file di lavoro non più usati (incluso il vecchio atlante a pixel e, se vince la B, il `ragazzo.blend` sostituito da `ragazzo_illustrato.blend` rinominato).
- [ ] Decidere con l'utente il destino dei turnaround v2 rispetto a quelli originali.
- [ ] Scrivere il piano per protagonista, nemica base, classi e boss con il metodo scelto, poi chiosco, oggetti e terreno nello stesso stile.
- [ ] Aggiornare `Docs/PROJECT_CONTEXT.md`, `Docs/CODE_MAP.md` e le guide degli strumenti.
