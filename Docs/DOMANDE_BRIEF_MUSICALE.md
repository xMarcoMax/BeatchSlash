# Domande per il brief musicale

Elenco delle domande da fare prima di comporre o generare musica, valido per qualunque strumento (LMMS, ACE-Step o altri). Copia in italiano della guida generica della skill `game-tools` (`C:\Users\stefa\.agent-knowledge\game-tools\references\music-brief.md`, da tenere allineata). Le risposte e le scelte di Beatch Slash! non stanno qui: sono in `Docs/PROJECT_CONTEXT.md` (decisioni) e `Docs/CODE_MAP.md` (funzionamento tecnico).

## Come si usa

1. Prima di chiedere, leggere il piano e le guide: riusare le risposte già date, non farle ripetere. Chiedere solo ciò che manca, con una proposta predefinita per ogni punto.
2. Registrare risposte e scelte ancora aperte nel piano del progetto.
3. Il brief guida la composizione ma non garantisce musica bella o realistica. Io non sento: ascolta l'utente.
4. Prima di promettere un risultato, fare il controllo di fattibilità in fondo.

## Domande

1. **Scopo e atmosfera.** Dove suona la musica nel gioco, che emozione deve provocare, genere, sottogenere, atmosfera, cosa evitare.
2. **Riferimenti.** Brani, artisti, colonne sonore o epoche; quali qualità piacciono o no (melodia, armonia, ritmo, strumenti, struttura, mix, atmosfera). Sono ispirazione, non copia di materiale protetto. Se lo strumento accetta un solo audio di riferimento, scegliere quale è il principale; i nomi di artisti di solito non sono accettati dai generatori: tradurli in descrizioni di stile.
3. **Suono.** Strumenti acustici credibili, elettronici, retro, orchestrali, da videogioco o misti; strumenti da privilegiare o escludere e quelli che devono suonare naturali.
4. **Ritmo.** Tempo (o tempo del riferimento), metro, groove, energia e intensità; costanti o in evoluzione. Per i brani che devono susseguirsi, decidere un solo tempo e una sola tonalità.
5. **Melodia e armonia.** Tema memorabile o discreto, tolleranza alla ripetizione, tonalità, accordi, tensione o dissonanza.
6. **Arrangiamento e ruoli.** Melodia, armonia, basso, percussioni, texture, controcanto; densità, registro, pause, contrasti dinamici, cosa sta in primo piano e cosa sullo sfondo.
7. **Forma.** Introduzione, sezioni, temi ricorrenti, variazioni, passaggi, crescita, culmine, finale; come evitare di ripetere una frase uguale.
8. **Voce.** Strumentale o cantata; se cantata, lingua, testo, stile, presenza.
9. **Insieme dei brani.** Quanti, durata di ciascuno, quanto diversi, contesti speciali (menù, livello, pausa, boss, scenette, vittoria, sconfitta), quante versioni per brano, se approvare il primo brano completo prima di fare gli altri.
10. **Riproduzione nel gioco.**
    - Loop e punti di giunzione, silenzi tra i brani, dissolvenze, scelta casuale (e se lo stesso brano può ripetersi subito), interruzione e ripresa.
    - Quali eventi avviano, cambiano o fermano la musica e cosa fanno i jingle alla musica (si dissolve sotto di loro, riparte dopo, con quale ritardo).
    - Comportamento nei menù di pausa e dove la musica deve tacere.
11. **Musica adattiva.** Il tono deve cambiare in momenti precisi (una scenetta, una nemica che appare, una boss)? In tal caso scegliere il metodo: clip separate con lo stesso tempo e la stessa tonalità cambiate dal gioco con una breve dissolvenza incrociata, oppure strati (stem) accesi e spenti. Indicare quante clip, chi fa scattare ogni cambio e quale clip gira in loop in attesa del successivo.
12. **Produzione e mix.** Esecuzione naturale o stilizzata, intima o ampia, pulita o ruvida, asciutta o con riverbero, moderna o vintage; volume rispetto agli effetti; controlli del volume per il giocatore.
13. **Risorse e consegna.** Software, strumenti e librerie disponibili; tempo e budget; licenza e attribuzione (anche della musica generata); sorgenti modificabili, tracce separate, formati, punti di loop, limiti della piattaforma.
14. **Ascolto e correzioni.** Dove e come l'utente ascolta una prima proposta, quante varianti, punti di controllo, decisioni ancora aperte.

## Controllo di fattibilità

- Confrontare il brief con lo strumento reale: strumenti e campioni (LMMS), cosa può e non può controllare un modello (generatori), modifica e rendering, licenze. Spiegare i limiti e concordare un metodo realistico.
- Un generatore produce di solito un solo file mixato per richiesta, con struttura e tempi non controllabili al secondo, risultato diverso a ogni tentativo e nessun modo di togliere uno strumento dopo. Quindi: i cambi di tono previsti da un copione diventano clip separate cambiate dal gioco; una versione «ridotta» di un brano è una nuova generazione in una modalità che ne mantiene struttura e melodia; la coerenza tra brani viene da tempo, tonalità, stile e file di riferimento fissi.
- Gli strumenti a partitura (LMMS) danno sorgenti modificabili, tracce separate e tempi esatti, ma il suono è buono quanto gli strumenti disponibili.
- I controlli tecnici (clipping, volume, giunzione del loop, tempo) trovano solo problemi strutturali, non la qualità musicale, il realismo o il gusto: serve l'ascolto.
- Conservare le sorgenti, annotare seme e parametri dei risultati scelti, usare solo riferimenti e materiali consentiti.
