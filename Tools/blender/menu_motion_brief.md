# Prova del movimento delle voci del menu

- Scopo: prototipo isolato per valutare la rotazione in profondità di tavole e corde, non ancora una risorsa di gioco.
- Riferimento: grafica illustrata delle tavole e delle corde già usata dal menu; le proporzioni derivano dalla scena Godot.
- Struttura: quattro tavole e otto chiodi distinti con gambi, collegati da due corde deformabili agli attacchi posteriori. Ogni tavola ha un'oscillazione lieve e indipendente intorno all'asse verticale; i chiodi seguono la propria tavola e le corde passano dietro le tavole, con lasco tra gli attacchi.
- Stile: illustrazione dell'interfaccia, colori e contorni esistenti. La resa grafica finale va confrontata con il menu prima di scegliere la pipeline.
- Target della prova: Blender come riferimento da ricalcare in GIMP, anteprima animata; nessuna esportazione definitiva. Budget indicativo: meno di 10.000 triangoli; camera frontale prospettica, un perno verticale per tavola, ciclo senza interruzioni.
- Sequenza: proporzioni e inquadratura, geometria e attacchi, materiali, animazione ciclica, render e verifica visiva. Il movimento di ingresso resta successivo.
