# Player - sprite e animazioni (approvati il 10/11/2026)

Sprite generato con Blender (modello 3D chibi + rig 17 ossa) e renderizzato a 48x48 senza anti-aliasing: materiali toon a 4 toni, contorno esterno 1 px #3a1418, occhi disegnati per pixel, ombra a terra. Sorgente: Tools/blender/personaggio.blend (versionato in Git). Script per rigenerare tutto: Tools/blender/blender_pipeline.py (anche dentro il .blend come testo).

## Risorse utilizzate dal gioco

- player_spritesheet.png: RGBA 384x768, 8 colonne e 16 righe, celle 48x48. Gruppi: Idle (6 frame), Walk (8), Dash (8), Throw (8); direzioni Nord, Sud, Est, Ovest.
- player_frames.tres: 16 animazioni (idle/walk/dash/throw _up/_down/_right/_left). Idle 5 FPS, Walk 8 FPS, Dash 12 FPS in loop; Throw 32 FPS una volta.
- player_moving_throw.png: RGBA 384x3072, 512 pose per i lanci durante Walk/Dash. Riga = azione*32 + direzione*8 + fase_del_passo; colonna = frame_del_lancio. Azioni Walk=0/Dash=1, direzioni Nord/Sud/Est/Ovest=0..3.
- Characters/player.tscn: AnimatedSprite2D e MovingThrow con scala (4, 4), filtro nearest, offset (0, -3).
- Colpo del Racchettone: player_melee_spritesheet.png e player_diagonals_melee_spritesheet.png (640×320, celle 80×80, una riga per direzione, 8 fotogrammi). player_moving_melee.png e player_diagonals_moving_melee.png (640×5120) usano lo stesso ordinamento di player_moving_throw.png. racket_contact_frames.tres contiene la sagoma della lama per ciascuna posa. Sorgenti: Tools/blender/racchettone_*.py e Tools/blender/player_contact_frames.py.
- player_backwalk.png: RGBA 448×448, celle 56×56 con la stessa scala degli sprite esistenti. Otto direzioni e otto fotogrammi per ciclo (`backwalk_<direzione>`). Sorgente: Tools/blender/player_backwalk.py.

## Ombra

Ogni frame contiene l'ombra a terra: proiezione verticale del corpo (sole a picco), colore #3a1418 con alpha 97/255, disegnata sotto il contorno. Si rimpicciolisce quando i piedi si staccano da terra (corsa).

## Comportamento

Rilascio del proiettile al frame indice 3 (throw_release_frame in player.gd), con mira campionata al rilascio. La palla è visibile in mano nei frame 0-2, tranne nelle viste di spalle (N, NE, NO) quando risulterebbe isolata in mezzo ai capelli (regola `ball_lost_in_hair` della pipeline). Il mouse sceglie la vista del gesto e la fase resta la stessa durante il cambio di direzione. Gli ultimi due frame del lancio riportano il busto alla posa base (idle o passo corrente), quindi il ritorno all'animazione base è continuo.
