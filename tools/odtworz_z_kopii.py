#!/usr/bin/env python3
"""15.3.1 (DR1): odtworzenie JEDNEJ fermy z codziennej, zaszyfrowanej kopii
calej bazy albo z kopii godzinowej ferm (prywatne repo sodorn/kury-backups).

Uruchamia go workflow "Odtworz z kopii bazy". Zmienne srodowiska:
  KOD          kod fermy (6 cyfr)
  PLIK         sciezka do odszyfrowanego baza.json
  TYLKO_POKAZ  "true" = tylko pokaz (domyslnie), "false" = zapisz w bazie
  NADRABIAJ    "false" = gra nie nadrabia czasu od godziny kopii (domyslnie)
  SERVICE_KEY  klucz service_role Supabase
Zapisywany jest TYLKO wiersz tej fermy (tabela saves). Obecny stan fermy
trafia do logu przebiegu, zeby dalo sie cofnac.
"""
import json
import os
import re
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from przywroc_ferme import Api, summary  # noqa: E402


def main() -> int:
    code = os.environ.get("KOD", "").strip()
    if not re.fullmatch(r"\d{6}", code):
        raise SystemExit("Kod musi miec 6 cyfr")
    dry = os.environ.get("TYLKO_POKAZ", "true").strip().lower() != "false"
    catch_up = os.environ.get("NADRABIAJ", "false").strip().lower() == "true"
    dump = json.load(open(os.environ["PLIK"], encoding="utf-8"))
    rows = [r for r in dump["tabele"].get("saves", []) if r.get("player_id") == code]
    print("Kopia bazy z %s UTC." % dump.get("czas_utc", "?"))
    if not rows:
        print("W tej kopii nie ma fermy %s." % code)
        return 1
    saved = rows[0]
    payload = saved["payload"]
    print("Ferma %s w kopii: %s" % (code, summary(payload)))
    key = os.environ["SERVICE_KEY"]
    cfg = json.load(open("data/backend.json", encoding="utf-8"))
    api = Api(cfg["url"], key, cfg.get("table", "saves"))
    cur = api.current(code)
    print("Teraz na serwerze: %s" % (summary(cur["payload"]) if cur else "brak wiersza fermy"))
    if dry:
        print("TYLKO POKAZ - nic nie zmieniono. Uruchom z tylko_pokaz = false, zeby odtworzyc.")
        return 0
    if cur:
        print("OBECNY STAN (do cofniecia):")
        print(json.dumps(cur, ensure_ascii=False))
    now = time.time()
    payload = dict(payload)
    if not catch_up:
        payload["saved_at"] = now
    stamp = max(int(now), int(cur["updated_at"]) + 1 if cur else 0)
    status = api.write(code, payload, stamp, cur is not None)
    print("HTTP %s - ferma %s odtworzona z kopii bazy %s UTC." % (status, code, dump.get("czas_utc", "?")))
    return 0


if __name__ == "__main__":
    sys.exit(main())
