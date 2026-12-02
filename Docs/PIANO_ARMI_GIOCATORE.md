# Piano del giocatore per armi, interfaccia e abilità

Piano di lavoro di Beatch Slash! per i potenziamenti delle armi, il riassetto dell'interfaccia e le abilità attive acquistabili al Chiosco da Sandro. Il riassetto dell'HUD è in gioco. Le abilità e la Fatica entrano in una fase avanzata del progetto.

File di lavoro per Claude Code e Codex. **Lo elimina solo l'utente.** Le regole del gioco e lo stato dei lavori sono in `PROJECT_CONTEXT.md`. Il funzionamento tecnico corrente è in `CODE_MAP.md`, sezioni 8 (Giocatore), 15 (Negozio) e 16 (Interfaccia).

## Indice

1. [Secchiello Senza Fondo](#1-secchiello-senza-fondo)
2. [Racchettone](#2-racchettone)
3. [Bonus divisi per arma](#3-bonus-divisi-per-arma)
4. [Interfaccia](#4-interfaccia)
5. [Fatica e abilità attive](#5-fatica-e-abilità-attive)
6. [Punti per nemica](#6-punti-per-nemica)
7. [Sviluppo del blocco armi](#7-sviluppo-del-blocco-armi)
8. [Da completare: abilità e bilanciamento [DA RIPRENDERE SUBITO]](#8-da-completare-abilità-e-bilanciamento-da-riprendere-subito)

## 1. Secchiello Senza Fondo

**In gioco.** Tenere premuto il tasto destro lancia in continuo allo stesso ritmo del lancio normale. Il Corso di Schiacciata accelera entrambi. Il Secchiello dà solo il lancio continuo. Si compra una volta e dura tutta la partita.

- In gioco costa **250¢** e si sblocca dopo l'ondata **6**.
- L'ipotesi iniziale prevedeva un prezzo alto e uno sblocco fra le ondate 6 e 8.
- Se i clic ripetuti affaticano già nelle prime ondate, durante il bilanciamento si possono provare uno sblocco anticipato e un prezzo medio.

## 2. Racchettone

**In gioco.** Attacco con il tasto sinistro, un clic per colpo. Il fendente spazza un semicerchio e segue il mouse durante il gesto. La lama ha una sagoma di collisione per posa e infligge il danno al contatto, una volta per nemica per colpo. Il danno base è 20. La classe della nemica determina la sua salute e quanto arretra quando viene colpita.

- Serve a liberare spazio nelle ondate alte, quando le nemiche si accumulano attorno al ragazzo. Le nemiche attaccano il ragazzo, quindi la protagonista può avvicinarsi.
- Costa **450¢** dopo l'ondata **10** e si acquista una volta. Il fendente dura 1 s di base. Le Lezioni di Rovescio raddoppiano la velocità a ogni acquisto, con un fendente da 0,5 s e poi da 0,25 s. Il gesto del lancio parte alla stessa velocità e segue la stessa progressione con il Corso di Schiacciata.
- In partita si valutano leggibilità della spazzata, forma e portata del contatto, danno base e durata della ricarica.
- La scelta del Racchettone chiude le alternative Tavola da Surf e Ombrellone come armi.

## 3. Bonus divisi per arma

**In gioco.** Il tab Giocatore distingue Abilità, Lancio, Corpo a corpo e Premi.

- A distanza, il **Sacchetto Umido** aumenta il danno e il **Corso di Schiacciata** la velocità di lancio.
- Nel corpo a corpo, il **Racchettone in Carbonio** aumenta il danno e le **Lezioni di Rovescio** accelerano il gesto e il ciclo. La colonna `requires` rende visibili questi oggetti dopo l'acquisto del Racchettone.
- La **Barretta Energetica** aggiunge il 10% del danno iniziale a entrambe le armi. In gioco è un premio gratuito con credito condiviso con i ripristini del Partner. La proposta di un prezzo più alto va valutata nella taratura economica della Barretta.
- Due o tre potenziamenti corpo a corpo potrebbero bastare per mantenere il catalogo leggibile. È un'ipotesi da verificare.
- Usare PlaytestLog per tarare prezzi, sblocchi, massimi di acquisto, danni, cicli e bonus della Barretta.

## 4. Interfaccia

**In gioco, in attesa di valutazione.** Il riassetto funzionale dell'HUD è indipendente dall'introduzione delle abilità.

- In alto a sinistra le nemiche rimaste e sconfitte, al centro il numero dell'ondata e a destra le monete.
- In basso moralità, fedeltà e Fatica, poi una trave di legno con gli slot di attacco e supporto.
- Il punteggio è un dato di fine partita. Il contatore compare sotto il titolo nella schermata di game over. La futura vittoria mostrerà lo stesso totale.
- Il restyling estetico di interfaccia e menu si affronta dopo il riassetto funzionale.

## 5. Fatica e abilità attive

Le abilità rappresentano azioni fisiche ed equipaggiamento da spiaggia, nel tono goliardico del gioco. La protagonista parte senza abilità. Le compra al Chiosco da Sandro dopo aver concluso l'ondata 10, poi le attiva cliccando le rispettive icone in basso a destra. Il primo acquisto sblocca il livello 1. La stessa scheda permette di acquistare il livello 2 e poi il 3 e descrive l'effetto del prossimo livello. Il prezzo del primo potenziamento è 150¢ per Telo e Secchiata e 120¢ per Fischietto e Borsa. Il secondo cresce del 15%, arrotondato a multipli di 5¢.

La **Fatica** è la risorsa spesa dalle abilità. La barra ambra va in basso a sinistra, dopo moralità e fedeltà, con un fulmine dorato sul lato sinistro e solo valore e massimo al centro. Movimento e attacchi normali sono gratuiti. La Fatica si rigenera nel tempo di gioco. Il chiosco vende potenziamenti per capienza e recupero. Schede, prezzi di base e limiti d'acquisto sono nella [sezione Negozio del contesto](PROJECT_CONTEXT.md#4-negozio). La [mappa del codice](CODE_MAP.md#fatica-e-abilità-scriptsbeach_abilitiesgd) contiene i punti di integrazione. Il catalogo esclude consumabili per ripristinarla.

| Oggetto acquistabile | Effetto | Progressione da provare |
| --- | --- | --- |
| **Telo Schioccante** | Colpisce tutte le nemiche in un cerchio centrato sulla protagonista, più ampio del Racchettone. Il danno si calcola sulla salute massima di ciascuna nemica. A livello massimo una nemica con 100 di salute massima e 40 rimanenti subisce 50 danni e viene sconfitta. | 10%, 20%, 30% della salute massima, arrotondato per difetto. |
| **Fischietto da Bagnino** | Blocca movimento e attacchi di tutte le nemiche vive, comprese quelle che arrivano durante l'effetto. | 3, 6, 10 secondi. |
| **Borsa di Conchiglie** | Sparge conchiglie attorno alla protagonista. Le nemiche rallentano mentre attraversano la zona. | 3, 6, 10 secondi, rallentamento 25%, 33%, 50% e superficie pari a un terzo, due terzi e il massimo (raggio massimo 260 px). |

Valori iniziali da provare: Fatica massima 100, recupero 6 al secondo, costi di attivazione 50/30/35 per Telo, Fischietto e Borsa, ricarica individuale di 10 secondi. **Circuito da Spiaggia** aggiunge il 25% del massimo di base e **Lezioni di Respirazione** il 25% del recupero di base. Sono acquistabili fino a tre volte, con massimo a 125, 150 o 175 e recupero a 7,5, 9 o 10,5 punti al secondo.

Le illustrazioni riprendono lo stile del frullato e occupano slot con cornice color sabbia e fondale turchese. La trave arrotondata è sempre visibile dentro la fascia inferiore. Due chiodi, uno per estremità, la fanno apparire fissata alla fascia. La trave riserva uno spazio per ogni abilità. Un divisore separa attacco a sinistra e supporto a destra. Ogni icona compare dopo il suo acquisto. Al passaggio del mouse, il riquadro fisso sopra la trave mostra nome, costo e descrizione breve, aggiornata ai potenziamenti acquistati. Lo slot pronto ha luminosità normale. Cornice, fondale e illustrazione si illuminano assieme al passaggio del mouse e danno un lampo al clic. Durante la ricarica l'intero slot è grigio e disabilitato. Il colore torna dal basso verso l'alto con un bordo orizzontale. A riempimento completato, il pulsante torna attivo con Fatica sufficiente. Le animazioni dedicate della protagonista si affrontano in una fase successiva.

**Secchiata di Sabbia** è l'abilità di attacco a distanza. Lancia palle di sabbia a ventaglio, con il vertice sulla protagonista. Le palle viaggiano più veloci di quelle del lancio normale anche a cadenza massima e arrivano a metà della portata utile normale. Ogni palla che colpisce infligge il 10%, 20% o 30% della salute massima della nemica raggiunta secondo il livello, arrotondato per difetto. I tre livelli lanciano 3, 6 e 10 palle in un ventaglio di 60°, a 1,8 volte la velocità normale. Il costo è 50 Fatica e la ricarica 10 secondi. Si sblocca dopo l'ondata 10, al prezzo base di 350¢. Il clic usa la direzione dell'ultimo lancio normale o, prima del primo lancio, l'ultima mira sul campo.

Verificare soglia ondata 10, acquisto di tutti e tre i livelli sulla stessa scheda e blocco del quarto acquisto, icone assenti prima dell'acquisto, clic senza fendente, consumo e recupero di Fatica, progressione, morte di una nemica ferita con il Telo, arresto e ripresa di movimento e attacchi dopo il Fischietto e velocità normale fuori dalle conchiglie. In Godot, mostrare barra e stati delle icone con una GIF.

### Bilanciamento delle ricariche

In gioco le quattro abilità hanno una ricarica di 10 secondi dall'attivazione.

- **Vincolo deciso.** I tempi di ricarica, espressi in secondi interi, devono essere pari oppure multipli di 5.
- **Da valutare per abilità.** Usare la Fatica per regolare quante abilità si possono combinare e la ricarica per regolare quanto spesso si può ripetere un effetto. Per il Fischietto considerare anche quanti secondi le nemiche possono agire tra due utilizzi.
- **Da decidere per i livelli 2 e 3.** Per ciascuna abilità si potrà mantenere la ricarica del livello 1, allungarla oppure accorciarla. Il vincolo sui secondi vale per ogni livello.
- **Esempio da valutare.** Telo Schioccante 12 s, Secchiata di Sabbia 14 s, Fischietto da Bagnino 15 s e Borsa di Conchiglie 12 s. Con 15 s, il Fischietto al livello 3 lascia 5 s tra la fine dell'effetto e il primo riutilizzo possibile.

### Modifiche dopo il playtest (in gioco, da provare)

Fatte: ricariche per abilità (Telo 12 s, Secchiata 15 s, Fischietto 20 s, Borsa 15 s, uguali per livello), sblocco dell'HUD (barra e trave solo con la prima abilità; i potenziamenti di Fatica si vendono solo dopo la prima abilità), mira della Secchiata (annullamento con il tasto destro, che non lancia la palla, o con un nuovo clic su uno slot), posa durante il Fischietto (animazione del rossore verso la protagonista), Circuito da Spiaggia a quattro acquisti (Fatica massima 200) e countdown dei secondi nel tooltip. Il log dei playtest ora registra anche abilità, sorgenti del danno, tempi di pausa e picchi di nemiche (`Tools/playtest/summarize.py` ne stampa le tabelle). Resta la taratura di economia e difficoltà.

Specifiche originali:

- **Sblocco dell'HUD.** Mostrare la barra della Fatica e la trave degli slot al primo acquisto di un'abilità attiva. Prima dello sblocco, la fascia inferiore mostra solo moralità e fedeltà.
- **Mira della Secchiata di Sabbia.** Il primo clic sullo slot entra in modalità mira. Dal punto di lancio della protagonista parte un'anteprima triangolare che segue il puntatore e rappresenta l'ampiezza e la portata della raffica. Un secondo clic sul campo conferma la direzione e lancia le palle. Fatica e ricarica partono alla conferma. Il comando di annullamento è da decidere.
- **Posa durante il Fischietto.** Per tutta la durata del blocco, ogni nemica viva assume la posa e l'animazione di attesa. Resta ferma e rivolge lo sguardo alla protagonista anche mentre lei si sposta. Lo stesso vale per le nemiche che compaiono durante l'effetto. Alla scadenza riprendono movimento e attacchi.
- **Tetto della Fatica.** Portare la Fatica massima potenziata a 200, come moralità e fedeltà. Il Circuito da Spiaggia aggiunge il 25% del valore di base per acquisto. Il limite attuale di tre acquisti dà 175 partendo da 100. Un quarto acquisto è la modifica più diretta per arrivare a 200. Tarare disponibilità e prezzo nel bilanciamento del negozio.
- **Ricariche.** Il giocatore trova troppo forte il Fischietto al livello 3: i 10 secondi dell'effetto coincidevano con i 10 secondi di ricarica, quindi lo si poteva riattivare a catena (stesso problema per la Borsa al livello 3). I nuovi tempi lasciano una finestra di azione alle nemiche: con 20 s il Fischietto al livello 3 lascia 10 s tra la fine dell'effetto e il riutilizzo. Da verificare in partita con il log (`WAVE_ABILITY`: secondi attivi e secondi pronti inutilizzati).

#### Partita di riferimento

Il [log del playtest](Playtests/2026-11-30-ondata-30.txt) copre l'intera partita. Il Fischietto arriva al livello 3 dopo l'ondata 20. Il Circuito da Spiaggia e le Lezioni di Respirazione raggiungono entrambi il terzo acquisto dopo l'ondata 26. L'ondata 30 si chiude con 20 nemiche su 20 sconfitte, moralità 90/200, fedeltà 200/200 e 2.671 monete. La partita termina con l'evento RUN_LEFT a circa 32 minuti dall'inizio.

#### Analisi del bilanciamento

Il giocatore riferisce di aver completato l'ondata 30 con relativa facilità, accumulando molte monete, e attribuisce buona parte del vantaggio all'uso del Fischietto.

Claude deve partire dal log e confrontare, ondata per ondata, entrate, spese, saldo, danni inflitti e subiti e progressione degli acquisti delle abilità. Verificare in particolare come cambiano questi valori prima e dopo il livello 3 del Fischietto, tenendo conto della crescita delle ondate e degli altri acquisti. Usare l'analisi per proporre una taratura congiunta di economia, danni e abilità, incluse le ricariche.

Il registro rileva acquisti, lanci e danni aggregati. L'effetto attribuito al Fischietto è un'ipotesi del giocatore, perché il log non registra le singole attivazioni né il tempo effettivo di blocco. La percentuale `accuracy` include i colpi di altre fonti di danno oltre ai lanci, quindi può superare il 100%.

## 6. Punti per nemica

Il conteggio è di **10 punti per nemica sconfitta**, per ogni classe e ondata. Il riassetto dell'HUD riguarda dove si legge il totale. La schermata di vittoria sarà il momento per valutare se serve rivedere il sistema di punteggio.

## 7. Sviluppo del blocco armi

Le note seguenti conservano le specifiche, i compiti e le prove del primo blocco di lavoro. Per il puntamento, il contatto della lama e le righe del chiosco in uso valgono le sezioni 8 e 15 di `CODE_MAP.md`.

Prima di intervenire, leggere `AGENTS.md`, le sezioni pertinenti dei due file di contesto e le guide degli strumenti effettivamente usati. Per il blocco armi, i riferimenti di lavoro sono `Scripts/player.gd`, `Scripts/projectiles.gd`, `Scripts/enemy.gd`, `Scripts/upgrades_purchase.gd`, `Objects/Items/item.gd`, `Files/item_list.csv`, `tests/test_shop_items.gd` e `Scripts/Autoload/playtest_log.gd`.

### Specifiche del primo blocco

Da correggere se non vanno bene. Tutti i valori sono provvisori e si tarano con il log dei playtest.

- **Catalogo.** Nuova colonna `requires` (id dell'oggetto che deve essere stato acquistato) in fondo a `Files/item_list.csv`. Effetti nuovi, al posto di `damage`:

  | id | nome | riga | effetto | bonus | prezzo | max | da ondata | requires |
  | --- | --- | --- | --- | --- | --- | --- | --- | --- |
  | `continuous_fire` | Secchiello Senza Fondo | Lancio | `continuous_fire` | – | 250 | 1 | 6 | – |
  | `ball_damage` | Sacchetto Umido | Lancio | `ball_damage` | 0,2 | 120 | 5 | 4 | – |
  | `throw_speed` | Corso di Schiacciata | Lancio | `throw_speed` | 1 | 120 | 2 | 2 | – |
  | `melee_unlock` | Racchettone | Corpo a corpo | `melee_unlock` | – | 450 | 1 | 10 | – |
  | `melee_damage` | Racchettone in Carbonio | Corpo a corpo | `melee_damage` | 0,2 | 120 | 5 | 10 | `melee_unlock` |
  | `melee_speed` | Lezioni di Rovescio | Corpo a corpo | `melee_speed` | 1 | 120 | 2 | 10 | `melee_unlock` |
  | `damage_item` | Barretta Energetica | Premi | `all_damage` | 0,1 | 0 (premio) | – | 5 | – |
  | `move_speed` | Infradito Conchiglia | Abilità | `move_speed` | 1 | 225 | 2 | 4 | – |

  La Barretta ha `group` = `reward`, `per_waves` 5, `min_wave` 5 e prezzo 0 (pulsante "Premio"): condivide i crediti con i ripristini. Oggi ha un credito ogni 4 ondate; con questo passa a uno ogni 5, quindi il danno cresce più piano: si ritara alla fine, come da decisione.
- **Giocatore.** `damage` resta il danno della palla; nuovo `melee_damage` (`@export`, 20). Ogni oggetto somma `roundi(danno_base_dell_arma × bonus)`; `all_damage` somma a entrambe. `melee_speed_level` e `throw_speed_level` da 0 a 2 usano la stessa tabella `ATTACK_FPS_LEVELS = [8.0, 16.0, 32.0]`. Nuove variabili `has_continuous_fire`, `has_melee`.
- **Input.** Nuova azione `melee` (tasto sinistro del mouse) in `project.godot`. Il lancio resta su `shoot_sand`.
- **Un attacco alla volta.** Se è in corso un lancio o un colpo, un nuovo clic è ignorato fino alla fine (regola di `is_attacking`, `_can_throw_again()` per il lancio). Niente coda di clic.
- **Lancio continuo.** In `_physics_process`, se `has_continuous_fire` e il tasto destro è premuto, richiama `start_throw(mouse)` quando il lancio precedente lo consente; senza l'oggetto il lancio parte solo dal clic.
- **Colpo del Racchettone.** `Area2D` `MeleeArea` figlia del Player con un `CollisionPolygon2D` a semicerchio, ruotata verso la mira quando parte il colpo. `monitoring` attivo solo nei fotogrammi del fendente (come `throw_release_frame` per la palla). Ogni nemica viva si colpisce una volta sola per colpo (elenco azzerato a ogni colpo). Colpisce la `Hurtbox` delle nemiche (come la palla); `Global.game_over_sequence` lo disattiva.
- **Spinta.** `enemy.take_damage(amount, from_direction, push := 1.0)`: la spinta diventa `HIT_KNOCKBACK × knockback_mult × push`. Palla: `push` 0,5; Racchettone: 1,0 (direzione dalla protagonista alla nemica).
- **Negozio.** `SECTIONS` per il tab Player con quattro righe (chiavi `Abilities`, `Throw`, `Melee`, `Rewards`) al posto della riga unica; `Player` esce da `SECTIONLESS_TABS` oppure si dà al tab più righe senza titolo (da scegliere guardando `add_section`/`add_row`). Le icone di riga stanno in `ROW_ICONS`, con `PLACEHOLDER_ROW_ICON` per quelle senza voce. Gli oggetti nuovi usano come `image` il percorso `res://Assets/icon.svg`.
- **Riga Premi.** Oggi `populate_tab()` mette i premi (`group` = `reward`) nella riga `REWARD_ROW` (`Both`) del tab Partner, nell'ordine di `REWARD_ORDER`. Si generalizza: la chiave della riga diventa `Rewards` (la riga si chiama Premi) e vale per ogni tab; un oggetto con `group` = `reward` finisce nella riga Premi del proprio tab. `REWARD_ORDER` sarà esteso (Shield, Health, Both, Damage). L'icona della riga Premi deve poter essere diversa per tab: Partner mantiene quella attuale (`shield_health.png`), Giocatore usa `row_rewards.png`. Verificare in `_refresh_items()` che i crediti del gruppo si sommino tra tab diversi.
- **`requires`.** `_update_visibility()` nasconde una scheda se l'oggetto richiesto non è stato acquistato, e si richiama anche dopo ogni acquisto. `Item.can_buy()` rifiuta comunque. `has_new_items(wave)` oggi è vero se una scheda ha `min_wave == wave`: deve ignorare le schede nascoste da `requires`, altrimenti Sandro dice che ci sono oggetti nuovi che non si vedono (la frase è sempre generica, senza elenco). Punto fragile da controllare.
- **Test.** `tests/test_shop_items.gd` ha un test che legge `damage_item` (riga 227): da adattare al nuovo effetto. Nuovi test per `requires`, per la riga Premi in due tab e per i danni arrotondati (20 × 0,2 = 4; 20 × 0,1 = 2; 10 × 0,2 = 2; 10 × 0,1 = 1).

### Compiti del primo blocco

#### Fase 1: basi (codice e catalogo, con segnaposto)

1. **Catalogo e oggetti.** Aggiungere la colonna `requires` e le righe nuove; aggiornare `Item`, il caricamento (`load_item_file`), `_update_visibility()` e `has_new_items()`. Cambiare la Barretta in premio; nuove righe del tab Giocatore.
2. **Giocatore.** `melee_damage`, `melee_speed_level`, `has_continuous_fire`, `has_melee`; gestire i nuovi effetti in `_on_item_purchased`; separare il danno di palla e Racchettone (`projectiles.gd` usa `damage`, il colpo corpo a corpo usa `melee_damage`).
3. **Secchiello.** Lancio continuo con il tasto destro tenuto premuto. Prova in gioco: ritmo identico al lancio normale a ogni livello di velocità.
4. **Racchettone con segnaposto.** Azione `melee`, `MeleeArea` con semicerchio, finestra di colpo, un colpo per nemica, ciclo da otto fotogrammi, `is_attacking` condiviso con il lancio. Come segnaposto visivo un `Polygon2D` semitrasparente (o `_draw`) che mostra l'area durante il colpo e, per l'animazione, quella di lancio. Nessun asset nuovo.
5. **Spinta.** Parametro `push` in `take_damage`; palla 0,5; Racchettone 1,0.
6. **Negozio.** Righe Abilità, Lancio, Corpo a corpo e Premi nel tab Giocatore, con icone segnaposto; la riga dei ripristini nel tab Partner diventa Premi; la Barretta come premio nella riga Premi del tab Giocatore.
7. **Test e prova in gioco.** Aggiornare i test, poi un giro con scenario di debug temporaneo (ondata alta, monete a disposizione): comprare tutto, verificare danno, ritmo, spinta, `requires`, premio condiviso, che il Racchettone colpisca più nemiche insieme e che dopo la fine dell'ondata non colpisca. Controllare `PlaytestLog` e togliere le righe di debug.
8. **Documenti.** Aggiornare `CODE_MAP.md` (giocatore, nemica, negozio, catalogo) e `PROJECT_CONTEXT.md` (stato dei punti).

#### Fase 2: parti complicate (grafica, animazioni, effetti)

1. **Animazione del colpo in 8 direzioni**, sia da fermi sia in movimento (atlante come `MovingThrow`: righe = azione × 32 + direzione × 8 + fase del passo). Il semicerchio è davanti alla protagonista, verso la mira. Sorgenti in `Tools/blender/` (skill `blender-skills`, sequenza obbligatoria dall'inizio e brief prima di modellare), ritocchi a livello di pixel in Pixelorama. Fotogramma di rilascio e fotogrammi di colpo da decidere insieme all'animazione; la durata si adatta ai tre cicli con la velocità di riproduzione.
2. **Racchettone in mano** (modello e sprite, stile del Player).
3. **Effetto slash** (Pixelorama): mezzaluna che segue il semicerchio, sincronizzata con la finestra di colpo; un solo sprite ruotato verso la mira, salvo che la prospettiva imponga viste diverse.
4. **Icone** dei sei oggetti nuovi e delle tre righe, nel metodo già usato per le altre icone.
5. **Verifica visiva** come GIF animate aperte in VS Code (`code --reuse-window`), poi in gioco con Godot AI (screenshot e log).
6. **Documenti.** Aggiornare `Docs/BLENDER.md`, `Docs/PIXELORAMA.md`, `Docs/GIMP.md` (se servono) e le guide generiche della skill con le lezioni verificate.

#### Fase 3: suoni

1. **Fendente del Racchettone** (Bfxr, `bfxr-mcp`): un suono nuovo con varianti, riprodotto all'inizio del colpo.
2. **Colpo a segno.** Si prova prima `Sfx.ENEMY_HIT` già usato per le palle; verificare che non si accumulino troppe riproduzioni quando un colpo prende più nemiche insieme (limitare la polifonia o farlo suonare una volta sola per colpo). Se non basta, un suono dedicato con varianti.
3. **Bilanciamento** di volume rispetto agli altri effetti, a orecchio.
4. **Documenti.** `Docs/BFXR.md` e la guida generica della skill.

### Esiti del primo blocco

Il primo blocco ha portato in gioco armi e potenziamenti. Restano le icone e il bilanciamento.

Fase 1 (fatta): catalogo con la colonna `requires` e gli oggetti nuovi; Barretta come premio (+10% a entrambe le armi); righe Abilità, Lancio, Corpo a corpo e Premi nel tab Giocatore (riga Premi anche nel tab Partner); `player.gd` con danni separati, Secchiello (lancio continuo) e Racchettone; parametro `push` in `take_damage` (palla 0,5, Racchettone 1); test del negozio aggiornati (16 test) e sonda headless con 22 controlli superati.

Scostamenti dal piano scritto:
- raggio del semicerchio 130 px (non 160-170: la racchetta disegnata arriva a circa 96 px, più mezza larghezza della nemica) e `MeleeArea` e scia centrate sull'origine del Player;
- l'area segue la direzione in cui la protagonista è disegnata (otto direzioni), non l'angolo esatto del mouse;
- le nemiche vengono colpite quando la racchetta le raggiunge lungo la spazzata (posizioni 2,0-6,0 dell'animazione), non tutte al primo istante;
- un clic sul tasto sinistro passa da `_unhandled_input` (la barra della nemica non lo blocca più: `mouse_filter` ignore in `LiquidBar`); `Sfx.play()` ignora lo stesso suono entro 60 ms;
- la scia non è un nodo del Player ma fa parte degli sprite (richiesta dell'utente: deve partire dalla racchetta e dissolversi con lei), e le celle del colpo sono 80×80 perché la racchetta usciva dalla cella 48×48;
- il colpo può partire durante un lancio già rilasciato e un clic prima del rilascio resta in attesa 0,4 s (con il Secchiello tenuto premuto non partiva mai); la spazzata ha un passaggio finale che colpisce chi resta nell'area.

Fase 2 (fatta): racchetta `Paddle` e animazione in Blender (quattro atlanti nuovi e otto animazioni `melee_<dir>`), scia disegnata in Blender dal percorso della lama (nello sprite), GIF di controllo (`Tools/blender/racchettone_preview.py`). Le icone illustrate degli oggetti e delle righe sono nel catalogo.

Fase 3 (fatta): fruscio del colpo (4 varianti Whooshr `heavy_swing`, `Assets/Sfx/racket_swing_*.wav`); il colpo a segno riusa il suono delle palle. L'ascolto è dell'utente.

Da provare in partita: vedi `Docs/PROJECT_CONTEXT.md`, sezione 10.2.

## 8. Da completare: abilità e bilanciamento [DA RIPRENDERE SUBITO]

Punti decisi dall'utente, da riprendere in un secondo momento.

- **Animazioni delle abilità:** fatte per Fischietto, Secchiata, Borsa e Telo (elenco sotto), da approvare in gioco le ultime tre. Ordine deciso dall'utente per questa sezione: prima le animazioni delle abilità, poi la scenetta di game over della boss (`PIANO_BOSS.md` sezione 8), poi il bilanciamento.
- **Piano delle animazioni:** vedi qui sotto.

### Animazioni delle abilità: piano deciso

Il gesto si muove con la protagonista (può camminare e correre), quindi servono atlanti con tutte le fasi del passo come per il lancio e il Racchettone; lancio e Racchettone restano bloccati durante il gesto. L'effetto scatta a un fotogramma chiave; la Fatica si spende lì. Direzioni: Fischietto e Telo usano la direzione in cui si muove o guarda (il Telo parte da ognuna delle otto e fa un giro completo di 360°); Secchiata e Borsa vanno verso la mira.

Ordine, dal più semplice al più complesso, ognuno con GIF da approvare e suono (Bfxr) prima del successivo:
1. Borsa nuova (mira, cerchio, conchiglie, rallentamento) e meccanismo comune del gesto: **fatti**, con gesto segnaposto di 0,6 s.
2. Sprite delle conchiglie in Pixelorama con scomparsa sotto la sabbia: **fatto**.
3. Fischietto (animazione e suono): **fatto**, da approvare dall'utente in gioco.
4. Secchiata (animazione e suono): **fatto**, da approvare dall'utente in gioco. La secchia è tenuta con due mani (destra sotto il fondo, sinistra sul bordo) e il polso la inclina in avanti al lancio; le GIF sono approvate dall'utente, resta la prova in gioco.
5. Borsa (gesto del lancio e suono, compreso il tintinnio delle conchiglie all'atterraggio): **fatto**, da approvare dall'utente in gioco (sacco marrone con conchiglie rosa, tenuto davanti alla pancia con la sinistra; la destra si infila dentro, prende le conchiglie e le lancia di rovescio; fruscio al lancio e un tic per conchiglia all'atterraggio).
6. Telo Schioccante (giro a 360° da ogni direzione, schiocco): **fatto**, da approvare dall'utente in gioco. La protagonista gira su se stessa con le mani unite; il telo è un vero telo da mare largo, a strisce, che nasce dalle mani (nel punto in cui stanno in ogni fotogramma), si apre fino al limite dell'area, resta indietro rispetto alla rotazione, passa davanti e dietro di lei con l'ombra a terra e rientra nelle mani quando il giro finisce; l'area e la lunghezza del telo crescono con il livello (raggio 121, 171, 210 px); un anello a terra compare con il gesto, si apre con il telo e porta un arco luminoso che ne segue la punta; il danno parte quando il telo è tutto aperto e dura finché resta aperto (colpo unico per nemica); suono del giro e dello schiocco.

Decisioni in sospeso e cose da sapere per riprendere:
- **Colore del fischietto:** l'icona dell'abilità è turchese con laccio arancione; lo sprite ha il fischietto giallo per distinguerlo dai capelli rossi. Da chiedere all'utente se uniformarlo (rifare gli atlanti del Fischietto costa circa 7 minuti di Blender, molto di più con un gioco pesante aperto).
- **Fischietto e Secchiata** vanno approvati dall'utente in gioco; le GIF (fermo, camminata e corsa, otto direzioni) si rigenerano con `python Tools/blender/gesto_gif.py <radice progetto> <nome gesto: whistle o sand_burst> <cartella uscita> 14`, poi si aprono in VS Code.
- **Meccanismo comune** già pronto in `player.gd` (`ABILITY_GESTURES`, `GESTURE_ATLASES`, `begin_ability`, `_attack_frame`): per una nuova abilità basta una voce in `ABILITY_GESTURES` e in `GESTURE_ATLASES`, la ricetta Blender (`abilita_animazione.py` + file dell'abilità), i quattro atlanti e `*_frames.py`. Il segnaposto di 0,6 s (`ABILITY_KEY_TIME` 0,35 s) resta per le abilità future senza gesto disegnato.
- **Prova in gioco:** `game_eval` con `Engine.time_scale` basso permette gli screenshot dei fotogrammi; il livello va avviato e provato subito, perché dopo circa due minuti le nemiche battono il ragazzo e il gioco va in pausa (game over). I test `shop` (3) e `ground_shadows` (1) falliscono con errori in `upgrades.gd`/`test_shop.gd`, file non toccati da queste modifiche; non è stato verificato se falliscano anche senza di esse.

- **Bilanciamento:** all'ondata 10 si arriva già con quasi tutti i potenziamenti di danno e le abilità, e i bonus si ottengono quasi sempre, anche tenendo conto dei trucchi per partire bene. È eccessivo: dovrebbero servire molto più di quindici ondate per avere tutto. Di conseguenza anche la boss e le altre nemiche non risultano pericolose. Da rivedere con `PlaytestLog` (`Tools/playtest/summarize.py`): ritmo delle monete e dei punti, prezzi e sblocchi (ondate minime degli oggetti), massimi di acquisto, bonus di fine ondata, durezza e danno delle nemiche e della boss (compreso il danno della raffica, 18 per raffica all'ondata 5), numero di nemiche e intervallo di nascita.
