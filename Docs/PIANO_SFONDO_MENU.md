# Sfondo del menu

## Obiettivo

Preparare le due versioni dello sfondo senza personaggi né logo, con chiosco, conchiglie e sassi ridisegnati; poi realizzare una versione animata in loop per il futuro menu.

## Fasi

1. Confrontare gli elementi dello sfondo con i riferimenti, rilevandone forme, posizione e colori. Ricostruire il chiosco e i suoi accessori, le conchiglie e i sassi interessati in GIMP, con elementi separati e modificabili.
2. Controllare dettagli, raccordi e composizione alle dimensioni originali. Esportare solo i due sfondi, nella cornice e sulla tela estesa, conservando il sorgente a livelli.
3. Preparare separatamente gli elementi da muovere e le zone sottostanti eventualmente scoperte dal movimento. Animare mare, schiuma, foglie e nuvole con movimenti morbidi e ripetibili, preservando la composizione.
4. Verificare ciclo, continuità e resa dei due formati; preparare una GIF per la valutazione e mantenere una versione utilizzabile nel menu. Aggiornare le guide e la documentazione del progetto.

## Stato

Una composizione a livelli comprende il ridisegno dei principali componenti del chiosco, delle conchiglie e dei sassi. Il menu usa gruppi esportati da questa composizione per animare cielo, mare e piante e per spostare l'inquadratura tra le pagine. Il movimento del modello Blender è approvato; nel menu principale è disponibile una prova interattiva illustrata da valutare. Opzioni e Tutorial mantengono le tavolette statiche.

## Grafica e movimento delle voci

Le voci dei menu usano la stessa tavola di legno delle abilità, compresi i chiodi, con scritte dall'aspetto inciso e controlli integrati nel legno. Le tavolette sono disposte una sotto l'altra e collegate da due corde laterali che arrivano dal bordo superiore e terminano con un nodo, come nell'immagine di riferimento. Il menu principale rimane al centro dello schermo; Opzioni e i suoi sottomenu sono a sinistra, Tutorial a destra.

1. **Grafica statica realizzata:** tavole e corde sono disposte nelle tre schermate; Opzioni mantiene funzionanti volume, muto e selettore della lingua.
2. **Oscillazione, movimento approvato:** le corde sono ancorate in alto e penzolano con le tavole; queste ruotano leggermente a destra e sinistra attorno all'asse verticale con movimenti diversi: un lato si avvicina mentre l'altro si allontana, con le corde collegate ai chiodi. Restano il ricalco e l'integrazione dei testi e controlli nelle tre pagine.
3. **Ingresso, da realizzare per ultimo:** quando appare un menu, le corde scendono dall'alto con le tavolette attaccate e si assestano prima di lasciare il menu pronto all'uso.

## Proposta per la parte animata

- Usare il modello Blender per verificare la rotazione in profondità e il collegamento ai chiodi; usarne i fotogrammi come riferimento per il ricalco in GIMP e mantenere lo stile illustrato del menu.
- Progettare tavole, chiodi, corde e animazioni per il riutilizzo nelle altre schermate, con quantità e disposizione adattabili. La prova in gioco separa testo e grafica, ma usa ancora la disposizione animata del menu principale; servono i movimenti e il raccordo ai controlli specifici delle altre pagine.
- Valutare una tavola rettangolare adattabile con chiodi ai lati per i testi lunghi, mantenendo stile e movimento coerenti con le voci.
- Testi e controlli devono seguire le tavolette anche nelle aree cliccabili; verificare trascinamento del volume, focus da tastiera e posizione della tendina della lingua aperta.
- Le corde devono restare collegate ai punti di fissaggio delle tavole; raccordare i nodi in basso e l'estremità superiore al bordo dello schermo.
- Per l'ingresso, attendere l'arrivo dell'inquadratura sulla pagina, poi far scendere corde e tavole come insieme, con decelerazione e un piccolo assestamento smorzato. Coordinare la comparsa del titolo e sospendere i clic durante il movimento; l'oscillazione leggera subentra quando il menu si è assestato. Anche il ritorno al menu principale deve seguire lo stesso criterio.
- Provare prima menu principale, Opzioni e Tutorial, comprese entrambe le lingue, apertura e chiusura della tendina e cambi di dimensione della finestra. Controllare che corde, nodi, tavole e sfondo non si stacchino o escano dall'inquadratura. Mostrare il risultato con una GIF per la valutazione prima di considerare conclusa la parte animata.
