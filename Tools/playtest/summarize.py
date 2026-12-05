#!/usr/bin/env python3
"""Tabelle per ondata dal log dei playtest (Scripts/Autoload/playtest_log.gd).

Uso: python summarize.py <log> [--run N] [--all-runs] [--events]
  <log>        file playtest_log.txt (o una sua copia in Docs/Playtests)
  --run N      N-esima partita del file (1 = la prima; predefinita: l'ultima)
  --all-runs   elenca le partite del file e esce
  --events     stampa anche acquisti e abilita' in ordine cronologico

Legge anche i log del formato precedente (senza WAVE_SRC, WAVE_ABILITY, WAVE_ENEMIES): le colonne mancanti restano vuote.
"""
import argparse
import re
import sys
from collections import defaultdict

LINE = re.compile(r"t=(\S+) (\w+)\s*(.*)")
PAIR = re.compile(r"(\w+(?:\([^)]*\))?)=(\S+)")


def parse(path):
    runs, current = [], None
    with open(path, encoding="utf8") as handle:
        for raw in handle:
            match = LINE.match(raw.strip())
            if not match:
                continue
            time, event, rest = float(match.group(1)), match.group(2), match.group(3)
            if event == "RUN_START":
                current = []
                runs.append(current)
            if current is not None:
                current.append((time, event, dict(PAIR.findall(rest)), rest))
    return runs


def num(text, default=0.0):
    try:
        return float(str(text).rstrip("%"))
    except (TypeError, ValueError):
        return default


def counts(text):
    """'a:1,b:2' -> {'a': 1, 'b': 2}"""
    result = {}
    if not text or text == "-":
        return result
    for part in text.split(","):
        key, _, value = part.partition(":")
        result[key] = value
    return result


def build_waves(events):
    waves = defaultdict(lambda: {"buys": [], "abilities": []})
    for time, event, data, rest in events:
        wave = int(num(data.get("wave", 0)))
        if event in ("WAVE_START", "WAVE_END", "WAVE_SRC", "WAVE_ABILITY", "WAVE_ENEMIES", "WAVE_PERF"):
            waves[wave][event] = data
        elif event == "BUY":
            waves[wave]["buys"].append("%s#%s@%s" % (data["item"], data["n"], data["cost"]))
        elif event == "ABILITY":
            waves[wave]["abilities"].append(data)
    return waves


def table(header, rows):
    widths = [max(len(str(row[i])) for row in [header] + rows) for i in range(len(header))]
    for row in [header] + rows:
        print(" ".join(str(cell).rjust(widths[i]) for i, cell in enumerate(row)))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("log")
    parser.add_argument("--run", type=int)
    parser.add_argument("--all-runs", action="store_true")
    parser.add_argument("--events", action="store_true")
    args = parser.parse_args()
    runs = parse(args.log)
    if not runs:
        sys.exit("nessuna partita nel file")
    if args.all_runs:
        for index, run in enumerate(runs, 1):
            last = max((int(num(d.get("wave", 0))) for _, e, d, _ in run if e == "WAVE_END"), default=0)
            print("partita %d: %d righe, %.0f s, ultima ondata finita %d, %s" % (
                index, len(run), run[-1][0], last, run[0][2].get("date", "")))
        return
    events = runs[(args.run - 1) if args.run else -1]
    waves = build_waves(events)
    start = next((d for _, e, d, _ in events if e == "RUN_START"), {})
    print("== Partita: ondata finale %s, dati %s (due partite sono confrontabili solo con gli stessi dati)\n" % (start.get("final_wave", "?"), start.get("data", "?")))

    print("== Ondate (durata attiva = senza pausa; danno = sul totale effettivo; sorgenti = colpi/danno/eccesso)")
    header = ["w", "en", "act_s", "kill/s", "hp_tot", "dealt", "over%", "alive", "att", "raw", "morale-", "loy-", "income", "coins_end",
              "ball", "burst", "melee", "towel", "acc%", "swings"]
    rows = []
    for wave in sorted(waves):
        end = waves[wave].get("WAVE_END")
        if not end:
            continue
        src = {k: counts_v for k, counts_v in ((k, v.split("/")) for k, v in counts(waves[wave].get("WAVE_SRC", {}).get("by_src(hits/dmg/over)", "")).items())}
        enemies = waves[wave].get("WAVE_ENEMIES", {})
        extra = waves[wave].get("WAVE_SRC", {})
        active = num(end.get("active", end.get("duration")))
        dealt = num(end.get("damage_dealt"))
        raw_dealt = num(extra.get("raw_dealt", dealt))
        row = [wave, end["enemies"], "%.0f" % active, "%.2f" % (num(end["kills"]) / active if active else 0),
               enemies.get("hp_total", ""), "%d" % dealt, "%.0f" % (100 * (raw_dealt - dealt) / raw_dealt if raw_dealt else 0),
               enemies.get("alive_peak", ""), end["attacks"], end["raw_damage"], end["morale_lost"], end["loyalty_lost"],
               end["income"], end["coins_now"]]
        for name in ("ball", "burst", "melee", "towel"):
            row.append("/".join(src[name][:2]) if name in src else "")
        row += [end["accuracy"].rstrip("%"), extra.get("swings", "")]
        rows.append(row)
    table(header, rows)

    print("\n== Abilita' per ondata (usi, secondi attivi di Fischietto e Conchiglie, secondi pronte e inutilizzate, Fatica a fine ondata)")
    header = ["w", "uses", "whistle_s", "whis_en_s", "whis_dmg", "shells_s", "full_s", "ready_s", "fatigue", "skills@start"]
    rows = []
    for wave in sorted(waves):
        ability = waves[wave].get("WAVE_ABILITY")
        if not ability:
            continue
        rows.append([wave, ability.get("uses", "-"), ability.get("whistle_s"), ability.get("whistle_enemy_s", ""), ability.get("whistle_dmg", ""), ability.get("shells_s"), ability.get("full_s"),
                     ability.get("ready_s", "-"), ability.get("fatigue", ""), waves[wave].get("WAVE_START", {}).get("skills", "")])
    if rows:
        table(header, rows)
    else:
        print("(log senza dati sulle abilita')")

    print("\n== Nemiche per classe (nate / uccise / vive a fine ondata / vita media-massima in s / attacchi / danno grezzo / moralita' e fedelta' tolte)")
    for wave in sorted(waves):
        enemies = waves[wave].get("WAVE_ENEMIES")
        if enemies:
            print("w%-2d spawned=%s kills=%s alive_end=%s life=%s attacks=%s raw=%s morale-=%s loyalty-=%s" % (
                wave, enemies.get("spawned_by_class", "?"), enemies.get("kills_by_class"), enemies.get("alive_end", "?"),
                enemies.get("life_by_class", "?"), enemies.get("attacks_by_class"), enemies.get("raw_by_class"),
                enemies.get("morale_by_class", "?"), enemies.get("loyalty_by_class", "?")))

    print("\n== Prestazioni per ondata (tempo di frame: nell'editor pesa di piu'; slow > 20 ms, very_slow > 34 ms; max_alive = nemiche vive nel frame peggiore)")
    header = ["w", "frames", "avg_ms", "max_ms", "max_alive", "slow", "very_slow", "draws_max", "nodes_max"]
    rows = []
    for wave in sorted(waves):
        perf = waves[wave].get("WAVE_PERF")
        if perf:
            rows.append([wave] + [perf.get(k, "") for k in header[1:]])
    if rows:
        table(header, rows)
    else:
        print("(log senza dati sulle prestazioni)")

    print("\n== Pausa dopo ogni ondata: secondi di pausa e di negozio aperto, monete spese e acquisti")
    for wave in sorted(w for w in waves if waves[w].get("WAVE_END")):
        following = waves.get(wave + 1, {}).get("WAVE_START", {})
        end = waves[wave].get("WAVE_END", {})
        print("dopo w%-2d coins=%s pause_s=%s shop_s=%s spent=%s  %s" % (
            wave, end.get("coins_now", "?"), following.get("pause_s", "?"), following.get("shop_s", "?"),
            following.get("pause_spent", "?"), " ".join(waves[wave]["buys"])))

    if args.events:
        print("\n== Eventi")
        for time, event, data, rest in events:
            if event in ("BUY", "ABILITY", "GAME_OVER", "VICTORY", "RUN_PURCHASES", "RUN_ABILITY_USES", "RUN_LEFT"):
                print("t=%7.1f %s %s" % (time, event, rest))

    for time, event, data, rest in events:
        if event in ("GAME_OVER", "VICTORY", "RUN_LEFT"):
            print("\n%s a t=%.0f: %s" % (event, time, rest))


if __name__ == "__main__":
    main()
