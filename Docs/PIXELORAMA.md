# Pixelorama per Beatch Slash! — guida operativa

- **Scenetta di vittoria:** `Tools/pixelorama/player_victory_cheer.pxo` e `player_victory_scold.pxo` sono copie dei render Blender senza ritocchi: il braccio alzato e l'indice vengono dal modello (`Docs/BLENDER.md`), non sono dipinti. Dopo un nuovo render basta riaprire i PNG di `Assets/Characters/Player/` e salvarli come `.pxo`.

Come si usa Pixelorama via MCP in questo progetto: installazione, metodo di disegno, file, errori incontrati. Si aggiorna ogni volta che si impara qualcosa. Le lezioni valide in ogni progetto vanno (in forma generale) anche nella guida generica `C:\Users\stefa\.agent-knowledge\game-tools\references\pixelorama.md`, da leggere prima di questa. Lo stile grafico vincolante è in `Docs/PROJECT_CONTEXT.md` (sezione "Pipeline grafica e stile visivo").

## 1. Strumenti e collegamento

- **Pixelorama 1.2.3** (NON 1.2.4: l'estensione richiede l'API 9) con estensione **pixelorama-mcp** (github.com/CyberIce2077/pixelorama-mcp, server `node <repo>\dist\index.js`, porta 7651). Nome atteso del server MCP: `pixelorama`. Pixelorama deve essere aperto; se lo strumento non risponde, dirlo all'utente.
- Strumenti: `get_project`, `open_file` (.pxo o immagini), `new_project`, `read_pixels` (griglia di caratteri + palette, max 16384 px per chiamata), `draw_pixels`, `fill_rect`, `clear_cel`, `add_layer`, `add_frame`, `select_cel`, `get_image` (anteprima ingrandita nearest), `export_png` (frame o tutti i frame affiancati), `save_project`.

## 2. Quando usarlo

- Oggetti piccoli, effetti, icone (es. puff, caduta della palla di sabbia): disegnati interamente qui.
- **Personaggi: solo ritocchi dello sprite ottenuto da Blender, dentro la silhouette** (ciocche, viso, dettagli del costume, linee muscolari leggere col tono d'ombra della pelle). Le correzioni di forma e proporzione si riportano nel modello Blender (vedi `Docs/BLENDER.md`): ridisegnare a mano la silhouette vista per vista rende le direzioni incoerenti (N/S ed E/O sembrano persone diverse) e non si trasferisce agli altri frame delle animazioni.
- Per i concept basta ImageGen con i turnaround esistenti come riferimento; Pixelorama serve solo per ritocchi o pixel art.

## 3. Metodo di disegno

- `draw_pixels(x, y, rows, palette)`: ogni stringa di `rows` è una riga a partire da (x, y); ogni carattere è cercato in `palette`. I caratteri non in palette (es. `.`) lasciano il pixel invariato: usare `.` per "non toccare" e una lettera mappata a `"transparent"` (es. `t`) per cancellare. **Attenzione agli spazi** dentro le stringhe: non sono in palette, quindi lasciano il pixel com'era (residui di contorno).
- Contare sempre la lunghezza delle righe: una riga più corta o più lunga sposta il bordo destro. Per griglie lunghe conviene generarle con uno script (come `Tools/pixelorama/puff_gen.py`) e controllare le lunghezze.
- Prima di ritoccare: `read_pixels` della zona (palette con i colori presenti) per conoscere coordinate di contorni, occhi, orecchie ecc.; dopo: `get_image` con `scale` 8 per controllare l'insieme.
- Ombra semitrasparente dei personaggi: colore `#3a141861` (#3a1418 con alpha 97/255); sotto i piedi usare questo colore al posto della trasparenza per non bucare l'ombra.
- Lo shading segue la luce dall'alto a sinistra anche nelle viste specchiate: specchiare una vista laterale per ottenere l'altra inverte la luce e la pettinatura (es. la riga dei capelli); va valutato caso per caso.

## 4. File (cartella `Tools/pixelorama/`, versionata)

| File | Contenuto |
| --- | --- |
| `puff.pxo`, `puff_gen.py` | Nuvoletta del puff della nemica (6 frame 32x32, palette sabbia #fff6e8 #f6e2b0 #e3c084, contorno #3a1418); lo script genera le griglie da incollare con `draw_pixels`. Esportato in `Assets/Effects/Puff/puff.png`. |
| `sand_ball_land.pxo`, `sand_ball_land_gen.py` | Caduta della palla di sabbia (8 frame 24x24). Esportato in `Assets/Projectiles/SandBall/sand_ball_land.png`. |
| `notice_icon.pxo`, `notice_icon.json` | Icona di avviso del tab Premi (16×16: cerchio rosso con punto esclamativo bianco, palette contorno #3a1418, base #e8283c, luce #ff6a78, ombra #a8243f, punto #fff6e8, luce in alto a sinistra); la ricetta `notice_icon.json` (maschera di contorno per riga, glifo, palette) passa allo script generico `game-tools/scripts/pixelorama/round_icon_grid.py`, che stampa la griglia per `draw_pixels` (con una soglia sulla distanza a 16 px il cerchio veniva a punte). Esportata a scala 1 in `Assets/Icons/reward_notice.png`. |
| `props.pxo` (rocce) | Le rocce (`rock_*`) si ombreggiano per pixel dalla normale di un ellissoide (luce in alto a sinistra) con un piccolo scarto per faccia: prima il tono veniva dal seme della faccia e le facce scure diventavano grandi rettangoli viola. Si rigenera con `props_gen.py` in una cartella temporanea, si copiano nell'atlante esistente solo le regioni delle rocce (il resto resta com'era) e si passa da Pixelorama (`open_file`, `save_project` su `props.pxo`, `export_png`): l'export cambia solo il canale rosso dell'ombra (57 invece di 58). |
| `props_animation_catalog.json`, `props_wind.json`, `props_wind.pxo` | Parametri, metadati e sorgente Pixelorama delle 24 varianti animate in `Assets/Props/props_wind.png`, generati con `game-tools/scripts/pixelorama/parametric_leaf_animation.py`. Foglie e poligoni variano prima del disegno e l'ombra è ricalcolata. Le scene si rigenerano tramite `game-tools/scripts/godot/staged_scene_pipeline.py` con `Tools/level/prop_animation_pipeline.json`. |
| `boyfriend.pxo` | Ritocco a mano di un modello del ragazzo ormai superato: non usarlo come base. |
| `surfista_dita.json` | Ricetta del passaggio delle dita sulla tavola della Surfista (`held_object_fingers.py --recipe`): colori, righe, polsi per cella (§15). |

## 5. Errori incontrati

- L'ambiente Python del progetto `.sprite-tools-env` è ricreato con il Python di sistema 3.14 (Pillow e NumPy installati): `.sprite-tools-env/Scripts/python.exe` per gli script di `Tools/`. Se l'interprete cambia di nuovo e l'ambiente non parte: `python -m venv --clear .sprite-tools-env` e `pip install pillow numpy`.
- Pixel orfani dopo un ritocco (vecchi contorni fuori dalla nuova silhouette): cercarli con `get_image` e cancellarli con `fill_rect` `transparent`.

## 6. Ispezione della nemica dal concept

- Pixelorama 1.2.3 collegato via MCP; aperti il render di prova e `Assets/Characters/Enemy/enemy_spritesheet.png` (768x2048, celle 64x64) per ispezione. `read_pixels` ha confermato palette e timbri di occhi/bocca nel render.
- Tutte le correzioni condivise tra direzioni e frame sono nei sorgenti Blender: fronte e ciocche, volumi, bikini e passo. Nessun ritocco raster persistente e nessun nuovo `.pxo`; per rigenerare usare `Docs/BLENDER.md` §11.
## 7. Ispezione del negoziante

Pixelorama1.2.3/MCP collegato: aperto `Assets/Objects/Shop/shopkeeper.png` (2560×480, celle160×160) e letta una regione25×25 della prima posa con read_pixels. L'atlante contiene idle e due gesti su tre righe; l'edificio statico è separato. Nessun ritocco raster e nessun nuovo .pxo: geometria, volto e gesti sono riproducibili da `Tools/blender/shop_pipeline.py` e `shop.blend`. La composizione con tetto/tenda/bancone e la leggibilità finale sono verificate in Blender e Godot; Pixelorama mostra qui il solo livello del negoziante.
## 8. Atlante del terreno (tile 16×16 da concept)

- **Procedura usata:** ritagliando i campioni del concept di ImageGen (box ricavati dalle righe/colonne vuote dell'immagine) e riducendoli a 16×16 con media d'area si ottengono tile leggibili, ma i campioni non combaciano tra loro: nuvolette di sabbia tagliate ai bordi, costa che attraversa il bordo a quote diverse. Per questo `Tools/pixelorama/terrain_gen.py` usa il concept solo per palette, spessori e aspetto, e **calcola** le tile: costa che passa sempre per il punto medio dei bordi (distanza con segno da un cerchio o da un semipiano, con ondulazione nulla agli estremi) e riempimenti periodici. Palette fissa di circa 20 colori (4 toni per materiale, contorno #3a1418): una quantizzazione k-means libera dava 6 sabbie quasi uguali e contorni di colori diversi.
- **Flusso con Pixelorama:** lo script scrive l'atlante a 16 px/tile (144×80); `open_file` lo apre, `save_project` in `Tools/pixelorama/terrain.pxo`, `export_png` con `scale: 4` produce `Assets/Tiles/terrain/terrain_atlas.png` (576×320). Confronto pixel per pixel con l'uscita dello script: nessuna differenza, alpha solo 0/255. Dopo ogni rigenerazione ripetere apertura, salvataggio ed esportazione e fare un `reimport` in Godot.
- **Dipendenze dello script:** Python di sistema 3.14 con pillow e numpy (oggi anche nell'ambiente `.sprite-tools-env`, ricreato). Uso: `python Tools/pixelorama/terrain_gen.py <cartella_di_uscita>`; lo script scrive anche `terrain_preview.png`, una mappa di prova per controllare le giunzioni.
- **Ritocchi a mano:** modificare l'atlante in Pixelorama vale solo finché non si rigenera dallo script; per conservare un ritocco, riportarlo nello script.

Aggiornamento 17/11/2026: l'atlante non contiene più scogli ed erba (richiesta dell'utente: saranno sprite), ma solo sabbia, sabbia bagnata, acqua e costa; 9×5 tile, 144×80 px a 16 px/tile, 576×320 dopo l'esportazione a scala 4. Ricaricato in Pixelorama (`open_file`), salvato in `terrain.pxo` e riesportato con `export_png` `scale: 4`.

Aggiornamento 18/11/2026: atlante 9×7 (righe 5-6 = sabbia extra, 22 varianti totali; 144×112 px, 576×448 esportato). Python con pillow e numpy: l'ambiente `.sprite-tools-env` era rotto e si è ricreato con `python -m venv --clear` e `pip install pillow numpy`. Il confronto atlante esportato/uscita dello script è a zero pixel diversi.

## 9. Pixel di pelle isolato sulla chioma del ragazzo

- **Sintomo (segnalato dall'utente):** quando il ragazzo muove la testa (animazioni glance, admire, flex, anche le viste di schiena) compare in cima alla testa un puntino del colore della pelle (`#f8b47a`, `#e99d63`, `#c97847`) in mezzo ai capelli.
- **Ricerca:** nessuna componente connessa isolata (anche con 4-connessione), quindi non è un pixel staccato dalla sagoma. Si trova cercando, in ogni cella 64×64 e nelle prime 12 righe (la chioma), i pixel con colore di pelle i cui quattro vicini sono tutti capelli o contorno (`#3a1418`, `#6b3a26`, `#9b573b`, `#4d2a1e`...). Nelle righe più in basso quel criterio prende orecchie e sopracciglia, che sono legittime.
- **Correzione:** `Tools/pixelorama/boyfriend_crown_fix.py` (pillow, numpy) rimpiazza ognuno di quei pixel con il colore di capelli più frequente tra i suoi vicini (escluso il contorno). Corretti **160 pixel** in `boyfriend_spritesheet.png`; confronto prima/dopo: 160 pixel diversi, alpha identico ovunque, nessun'altra modifica. Reimport in Godot senza errori.
- **Seconda segnalazione dell'utente** ("puntino rosa sopra i capelli in alcuni movimenti"): restavano **54 pixel** di pelle in gruppi da 1 o 2 pixel (orizzontali) nelle righe 6-12 di 24 celle; il criterio dei quattro vicini non li prendeva perché due pixel di pelle affiancati sono vicini l'uno dell'altro. Lo script ora cerca i gruppi 4-connessi di al massimo `MAX_SPOT` (4) pixel di pelle nelle prime `CROWN_MAX_Y` righe, con tutti i vicini esterni capelli, contorno o trasparenti, e li riempie col colore di capelli più frequente tra i vicini (escluso il contorno). Verificato: 54 pixel diversi, alpha identico, nessun'altra modifica; confronto visivo prima/dopo su 16 celle (viso, orecchie e attaccatura dei capelli intatti); reimport senza errori; ricontrollo dopo la correzione: 0 pixel da correggere.
- **Terza segnalazione:** dopo un'altra rigenerazione dell'atlante lo script ha trovato di nuovo 116 pixel in 98 celle (le animazioni di movimento); corretti con lo stesso metodo, alpha identico, controllo visivo prima/dopo.
- **Attenzione:** la causa sta nel modello Blender (un'isola di materiale pelle sulla chioma); rigenerando l'atlante con `build_boyfriend()` i pixel ricompaiono, quindi dopo ogni rigenerazione rilanciare lo script (`python Tools/pixelorama/boyfriend_crown_fix.py <radice>`, con `--dry-run` per solo contare) finché non si corregge il materiale nel modello.

## 10. Atlante degli elementi di scena (props)

- `Tools/pixelorama/props_gen.py` (pillow, numpy; stesso metodo di `terrain_gen.py`) disegna a codice tutti i props in pixel d'arte: primitive (ellissi, poligoni, tratti a larghezza variabile, foglie a bezier con denti e bordo scuro sopra le foglie già disegnate), 4 toni per materiale dalla stessa palette del resto, luce in alto a sinistra, contorno esterno #3a1418 aggiunto automaticamente, ombra a terra calcolata proiettando il corpo in basso a destra (alpha 97). Le varianti escono da parametri e semi fissi (colori, ribaltamento, inclinazione, disegni delle tavole). Per le tavole da surf ogni pixel è calcolato da coordinate (u lungo la tavola, v di traverso) e quindi ruota senza scalettature; la calotta degli ombrelloni è una cupola a spicchi con luce per spicchio.
- Flusso con Pixelorama: lo script scrive `props_atlas.png` (art a 1 px, impaccato in righe con 2 px di margine) e `props.json`; `open_file` → `save_project` in `Tools/pixelorama/props.pxo` → `export_png` con `scale: 1` in `Assets/Props/props_atlas.png`. Il confronto con l'uscita dello script dà alpha identico e RGB identico sul corpo; i pixel d'ombra (alpha 97) escono con il verde di 1 diverso (#391418 al posto di #3a1418), irrilevante perché Godot li separa per alpha.
- Ogni apertura con `open_file` aggiunge una scheda a Pixelorama: prima di `save_project` ed `export_png` verificare che quella corrente sia il file appena aperto (il risultato lo dice).
- Ambiente Python: `.sprite-tools-env` è ricreato con il Python 3.14 di sistema; se si rompe di nuovo, `python -m venv --clear .sprite-tools-env` e `pip install pillow numpy`.
- Lezioni di stile: foglie e fronde vanno disegnate a strati (dietro scuro, davanti chiaro) con un bordo scuro sopra le sottostanti, altrimenti diventano una macchia; una chioma di palma resta leggibile con fronde ad arco che cadono e denti sul bordo; il tronco deve partire verticale dalla base (curva cubica) perché il ciuffo d'erba resti allineato; una tela chiara degli ombrelloni con tono scuro marrone sembra sporca: usare una palette di crema dedicata più chiara.
- Animazioni nell'atlante dei props: i fotogrammi (`shell_crab_0..3`) devono avere la stessa cella e lo stesso punto d'appoggio, altrimenti l'animazione salta: `pack()` li riempie alla dimensione massima prima dell'impaccamento. Il granchio cambia solo chele (alzate/aperte con un pixel scuro) e occhi (steli alzati di 1 px).

## 11. Cuoricini della scenetta di game over

- `Tools/pixelorama/kiss_heart.pxo` (11×10) e `small_heart.pxo` (7×6) disegnati a mano con `draw_pixels` (palette: contorno #3a1418, ombra #a8243f, base #e8436a, luce #ff8fab, riflesso #fff6e8; luce in alto a sinistra) ed esportati a scala 1 in `Assets/Effects/Hearts/`. In gioco sono scalati ×4 come i personaggi; volo, scoppio e dissolvenza sono tween nel codice, quindi un solo frame per cuore.
- `export_png` fallisce con "File not found" se la cartella di destinazione non esiste: crearla prima.
- Non esiste uno strumento per cambiare scheda: per esportare un progetto aperto prima di un altro si riapre il suo `.pxo` con `open_file` (diventa la scheda corrente).

## 12. Presa del telefono dell'Influencer (passaggio ripetibile)

Ritocco di pixel su tutte le celle dell'atlante (`Assets/Characters/Enemy/enemy_influencer_spritesheet.png`): dove la pelle della mano tocca il telefono rosa, le dita coprono un pixel del bordo, così il telefono sembra stretto in mano e non sospeso o incollato sopra la mano. Su circa 400 celle si fa con lo script generico `game-tools/scripts/pixelorama/held_object_grip.py`, rieseguito dopo ogni build sull'atlante non ritoccato (procedura in `Docs/BLENDER.md` §17); Pixelorama resta per controllare e per ritocchi puntuali a mano su singoli fotogrammi.

## 15. Dita sulla tavola della Surfista (passaggio ripetibile)

Nella camminata, nell'idle e nei primi fotogrammi di `plant` e `sad_in` la Surfista porta la tavola sotto il braccio, appoggiata sul bordo. Uscita da Blender, la mano sta sopra il bordo superiore e sembra appoggiata; una persona la regge con le dita che scendono sulla faccia della tavola. Non si rifà il modello per pochi pixel (regola dell'utente): lo script generico `game-tools/scripts/pixelorama/held_object_fingers.py` prolunga in giù di 2-3 pixel la pelle della mano dove tocca il bordo della tavola, solo vicino al polso destro.

- **Ricetta:** `Tools/pixelorama/surfista_dita.json` (atlante, colori della tavola `1fc4b8 62e0d2 f1ead2`, pelle `e3874f c06738 ffa063`, lunghezza 3, larghezza massima 4, raggio 5, righe e fotogrammi, posizione del polso per ogni cella). Comando, dalla cartella del progetto: `python <game-tools>/scripts/pixelorama/held_object_fingers.py --recipe Tools/pixelorama/surfista_dita.json`.
- **Quando:** subito dopo ogni build che rifà `walk`, `idle`, `plant` o `sad_in` della Surfista, **una volta sola** (non è idempotente: a ogni giro le dita si allungano). Se la build rifà solo alcuni di quei gruppi, gli altri sono copiati dall'atlante già ritoccato: lasciare in `cells` solo le righe dei gruppi rifatti.
- **Polsi:** `anchors` = testa dell'osso `hand.R` proiettata in pixel di cella, da `classi_pipeline.bone_anchor_offsets(fn, fotogramma, fotogrammi, bone='hand.R', point='head')` (x/4 + 32, y/4 + 35). Vanno ricalcolati se cambiano le pose di quei gruppi.
- **Escluse:** le viste nord e sud (tavola di taglio, uno o due pixel: le dita sembravano una sbavatura), le diagonali in basso (la mano sta sopra le gambe: le dita sembravano la gamba vista attraverso la tavola, errore visto dall'utente) e le gambe nelle altre viste: senza il filtro sul polso, cosce e piedi sopra la tavola facevano strisce di pelle nelle viste diagonali (errore visto dall'utente).

## 7. Scia del Racchettone: non in Pixelorama

- La scia del colpo del Racchettone è stata prima disegnata qui (mezzaluna 64x64, due direzioni base ruotate con lo script generico `arc_slash_frames.py`) come sprite separato centrato sulla protagonista. L'utente l'ha scartata: la scia deve partire dalla racchetta e dissolversi con lei, cosa che uno sprite fisso non può fare. Ora è disegnata in Blender dal percorso reale della lama e fa parte degli sprite del colpo (`Docs/BLENDER.md` §18); il progetto `.pxo` e l'atlante dell'effetto sono stati tolti.

## 13. Conchiglie della Borsa di Conchiglie (generatore + Pixelorama)

- **File:** `Tools/pixelorama/shell_gen.py` (pillow, numpy; importa `Cv`, `PAL` e `outline()` da `props_gen.py`), `Tools/pixelorama/shells.pxo`, uscita `Assets/Effects/Shells/shells.png`.
- **Contenuto:** celle 14×12 con punto d'appoggio (7, 10), sei varianti disegnate da capo con le palette dei props (`shell`, `pink`, `cream`) e un tono scuro dedicato per spirali e nervature (i toni della palette sono troppo vicini per leggersi a 10 px); cinque colonne: ferma e quattro di sprofondamento. Nessuna ombra nella cella (la disegna il gioco).
- **Sprofondamento:** la conchiglia scende di 2, 4, 6 e 9 px, tutto ciò che sta sotto la linea di sabbia viene tolto e un cumulo ellittico con contorno (semilarghezza 5, 5, 4,2, 2,6) copre il resto. All'inizio il taglio era fatto sulla parte bassa e il primo fotogramma era identico alla conchiglia ferma: la sabbia deve coprire dal basso mentre la conchiglia scende.
- **Passaggio:** `python Tools/pixelorama/shell_gen.py <cartella>` → `open_file` di `shells.png` → `save_project` in `shells.pxo` → `export_png` scala 1 in `Assets/Effects/Shells/` (cartella da creare prima). Verificato: 0 pixel diversi dall'uscita dello script, alpha 0/255.
- **Dimensione:** circa 10×8 px d'arte (40×32 a schermo); più grandi di così a 70 conchiglie formano un tappeto.


## 14. Fischietto ricolorato negli atlanti della protagonista (scambio di palette)

- **Obiettivo:** il fischietto del gesto aveva il corpo giallo e il bocchino bianco; ora ha i toni turchesi dell'icona dell'abilità (`Assets/Icons/lifeguard_whistle.png`: `#027785`, `#03a8b5`, `#31f1e2`, crema `#fdfce5`; bocchino `#027785`, `#0295aa`, `#0dd7ca`, crema).
- **Metodo:** i toni del fischietto sono unici negli atlanti (nessun pixel corrispondente negli atlanti senza fischietto), quindi basta uno scambio esatto di colori su quattro PNG (`player_whistle_spritesheet`, `player_diagonals_whistle_spritesheet`, `player_moving_whistle`, `player_diagonals_moving_whistle`): 77, 63, 1323 e 1040 pixel. Non si ritocca a mano in Pixelorama: sono circa 2500 pixel in 16 viste per atlante. Script generico `game-tools/scripts/pixelorama/palette_remap.py` (tolleranza 3 per canale, per i toni sfalsati di un'unità dal ricampionamento) chiamato dalla ricetta `Tools/pixelorama/whistle_recolor.py`, che prima controlla che gli atlanti da non toccare non contengano quei toni.
- **Sorgente Blender:** `WHISTLE_RECIPE` in `Tools/blender/fischietto_modello.py` ha gli stessi toni, quindi rifare il gesto dà lo stesso colore.

## Segni di sorpresa della scenetta introduttiva

`Tools/pixelorama/surprise_signs.json` (maschere dei glifi `!` e `?`, palette contorno #3a1418, base #ffd83a, luce #fff6a8, ombra #e09a1c) passa a `game-tools/scripts/pixelorama/glyph_sprite.py`, che genera i PNG (contorno, luce in alto a sinistra e ombra derivati dalla maschera). I PNG si aprono in Pixelorama con `open_file`, si controllano con `get_image` a scala 16, si salvano in `sign_exclamation.pxo` e `sign_question.pxo` e si esportano con `export_png` (scala 1) in `Assets/Effects/Signs/`.
