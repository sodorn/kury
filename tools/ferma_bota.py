#!/usr/bin/env python3
"""15.3.1 (DR1): zaklada ferme testowa (bota) 111111 z PIN-em 0000.
Uruchamia go workflow "Ferma bota". Nic nie robi, gdy ferma juz istnieje.
Stan startowy: tools/ferma_bota_111111.json (zwykla nowa ferma z gry).
"""
import hashlib
import json
import os
import secrets
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from przywroc_ferme import Api  # noqa: E402

KOD = "111111"
PIN = "0000"


def main() -> int:
    cfg = json.load(open("data/backend.json", encoding="utf-8"))
    api = Api(cfg["url"], os.environ["SERVICE_KEY"], cfg.get("table", "saves"))
    if api.current(KOD):
        print("Ferma %s juz istnieje - nic nie zmieniam." % KOD)
        return 0
    payload = json.load(open("tools/ferma_bota_111111.json", encoding="utf-8"))
    now = time.time()
    payload["saved_at"] = now
    print("Ferma: HTTP", api.write(KOD, payload, int(now), False))
    salt = secrets.token_hex(8)
    pin = {"hash": hashlib.sha256((salt + ":" + PIN).encode()).hexdigest(), "salt": salt,
           "fox_at": now, "by": "000000"}
    pin_row = api.current("pin_" + KOD)
    print("PIN: HTTP", api.write("pin_" + KOD, pin, int(now), pin_row is not None))
    print("Gotowe: ferma %s (\"Ferma Bota\"), PIN %s." % (KOD, PIN))
    return 0


if __name__ == "__main__":
    sys.exit(main())
