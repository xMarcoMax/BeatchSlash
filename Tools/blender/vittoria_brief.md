# Scenetta di vittoria: animazioni

- Scopo: un saltello con un braccio alzato e rimprovero della protagonista con busto inclinato, una mano sul fianco e l'indice dell'altra alzato; il ragazzo la guarda e si gratta la testa, per la scena finale in Godot.
- Riferimento: modelli, rig, palette e inquadratura già usati nel gioco; gesti comici e leggibili alla scala di gioco.
- Formato: sprite renderizzati nelle celle esistenti, 48×48 per la protagonista e 64×64 per il ragazzo. Si riutilizzano geometrie, materiali e rig; il numero di poligoni non cambia.
- Fasi: analisi dei modelli, pose chiave, verifica della silhouette e del movimento, render degli sprite e verifica in Godot. Le animazioni sono ferme sul posto; gli spostamenti sono gestiti dalla scena.
- UV, nuove collisioni ed esportazione di mesh 3D non servono: si esportano sprite con i materiali e la camera già in uso.
