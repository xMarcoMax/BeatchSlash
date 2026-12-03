"""Ricetta: colora il Fischietto da Bagnino negli atlanti della protagonista con i toni turchesi dell'icona dell'abilità
(Assets/Icons/lifeguard_whistle.png). Usa lo script generico game-tools/scripts/pixelorama/palette_remap.py.
Uso: python Tools/pixelorama/whistle_recolor.py [--dry-run]
"""
import os, sys
sys.path.insert(0, r"C:\Users\stefa\.agent-knowledge\game-tools\scripts\pixelorama")
from palette_remap import remap_png, count_matches

PLAYER = os.path.join(os.path.dirname(__file__), "../../Assets/Characters/Player")
WHISTLE_ATLASES = ["player_whistle_spritesheet.png", "player_diagonals_whistle_spritesheet.png",
                   "player_moving_whistle.png", "player_diagonals_moving_whistle.png"]
OTHER_ATLASES = ["player_spritesheet.png", "player_diagonals_spritesheet.png", "player_moving_throw.png", "player_diagonals_moving_throw.png"]
# toni gialli del corpo e grigio-bianchi del bocchino (WHISTLE_RECIPE) -> turchesi e crema dell'icona
MAPPING = {"#b8791c": "#027785", "#e9a826": "#03a8b5", "#ffd04a": "#31f1e2", "#fff09a": "#fdfce5",
           "#a39aa6": "#027785", "#d2cbd6": "#0295aa", "#f2eef4": "#0dd7ca", "#ffffff": "#fdfce5"}

if __name__ == "__main__":
    dry = "--dry-run" in sys.argv
    for f in OTHER_ATLASES:
        n = count_matches(os.path.join(PLAYER, f), MAPPING.keys())
        assert n == 0, f"{f}: {n} pixel dei toni del fischietto negli atlanti che non devono cambiare"
    for f in WHISTLE_ATLASES:
        print(f, remap_png(os.path.join(PLAYER, f), MAPPING, dry_run=dry))
