#!/usr/bin/env python3
"""13.8.0 (D4): przywrocenie fermy z kopii godzinowej (saves_snapshots).

Uruchamiane przez .github/workflows/przywroc-ferme.yml. Zmienne srodowiska:
  KOD          kod fermy (6 cyfr)
  KIEDY        czas polski "RRRR-MM-DD GG:MM" - najnowsza kopia nie pozniej
  TYLKO_POKAZ  "true" = tylko wypisz kopie (domyslnie), "false" = przywroc
  NADRABIAJ    "false" = gra nie nadrabia czasu od godziny kopii (domyslnie)
  SERVICE_KEY  klucz service_role Supabase (sekret repo SUPABASE_SERVICE_KEY)
"""
import json
import os
import re
import sys
import time
import urllib.parse
import urllib.request
from datetime import datetime, timezone
from zoneinfo import ZoneInfo

WARSAW = ZoneInfo("Europe/Warsaw")


def parse_when(text: str) -> datetime:
    """Czas polski -> datetime UTC. Przyjmuje "2026-11-29 18:00" i "...T18:00"."""
    text = text.strip().replace("T", " ")
    for fmt in ("%Y-%m-%d %H:%M", "%Y-%m-%d %H:%M:%S", "%Y-%m-%d"):
        try:
            local = datetime.strptime(text, fmt).replace(tzinfo=WARSAW)
            return local.astimezone(timezone.utc)
        except ValueError:
            continue
    raise SystemExit("Nie rozumiem daty '%s' - wpisz np. 2026-11-29 18:00" % text)


def summary(payload: dict) -> str:
    birds = payload.get("chickens", []) or []
    hens = sum(1 for b in birds if not b.get("rooster"))
    cocks = len(birds) - hens
    return "pieniadze %.0f zl, kury %d, koguty %d, pisklęta %d, kurnik poz. %s, pasza %.0f kg" % (
        float(payload.get("money", 0)), hens, cocks, len(payload.get("chicks", []) or []),
        int(payload.get("coop_level", 0)) + 1, float(payload.get("feed", 0)))


class Api:
    def __init__(self, url: str, key: str, table: str = "saves"):
        self.url = url.rstrip("/")
        self.key = key
        self.table = table

    def _call(self, method: str, path: str, body=None, prefer: str = ""):
        headers = {"apikey": self.key, "Authorization": "Bearer " + self.key,
                   "Content-Type": "application/json"}
        if prefer:
            headers["Prefer"] = prefer
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(self.url + "/rest/v1/" + path, data=data, method=method,
                                     headers=headers)
        with urllib.request.urlopen(req, timeout=30) as r:
            raw = r.read().decode() or "null"
            return r.status, json.loads(raw)

    def snapshot(self, code: str, before: datetime):
        q = urllib.parse.urlencode({
            "player_id": "eq." + code,
            "taken_at": "lte." + before.isoformat(),
            "order": "taken_at.desc",
            "limit": "1",
            "select": "taken_at,payload,updated_at",
        })
        return self._call("GET", "saves_snapshots?" + q)[1]

    def latest_snapshots(self, code: str, count: int = 5):
        q = urllib.parse.urlencode({"player_id": "eq." + code, "order": "taken_at.desc",
                                    "limit": str(count), "select": "taken_at"})
        return self._call("GET", "saves_snapshots?" + q)[1]

    def current(self, code: str):
        q = urllib.parse.urlencode({"player_id": "eq." + code, "select": "payload,updated_at"})
        rows = self._call("GET", "%s?%s" % (self.table, q))[1]
        return rows[0] if rows else None

    def write(self, code: str, payload: dict, stamp: int, exists: bool) -> int:
        if exists:
            q = urllib.parse.urlencode({"player_id": "eq." + code})
            return self._call("PATCH", "%s?%s" % (self.table, q),
                              {"payload": payload, "updated_at": stamp}, "return=minimal")[0]
        return self._call("POST", self.table,
                          [{"player_id": code, "payload": payload, "updated_at": stamp}],
                          "return=minimal")[0]


def local_text(iso: str) -> str:
    moment = datetime.fromisoformat(iso.replace("Z", "+00:00"))
    return moment.astimezone(WARSAW).strftime("%Y-%m-%d %H:%M")


def run(env: dict, api: Api, now: float) -> int:
    code = env.get("KOD", "").strip()
    if not re.fullmatch(r"\d{6}", code):
        raise SystemExit("Kod musi miec 6 cyfr")
    when = parse_when(env.get("KIEDY", ""))
    dry = env.get("TYLKO_POKAZ", "true").strip().lower() != "false"
    catch_up = env.get("NADRABIAJ", "false").strip().lower() == "true"

    rows = api.snapshot(code, when)
    if not rows:
        print("Brak kopii fermy %s sprzed %s (czas polski)." % (code, local_text(when.isoformat())))
        recent = api.latest_snapshots(code)
        if recent:
            print("Najnowsze kopie tej fermy:")
            for row in recent:
                print("  " + local_text(row["taken_at"]))
        else:
            print("Ta ferma nie ma zadnej kopii (kopie trzymamy 7 dni).")
        return 1
    snap = rows[0]
    payload = snap["payload"]
    print("Kopia z %s (czas polski): %s" % (local_text(snap["taken_at"]), summary(payload)))
    cur = api.current(code)
    if cur:
        print("Teraz na serwerze: %s" % summary(cur["payload"]))
    else:
        print("Teraz na serwerze: brak wiersza fermy.")
    if dry:
        print("TYLKO POKAZ - nic nie zmieniono. Uruchom z tylko_pokaz = false, zeby przywrocic.")
        return 0
    if cur:
        # Do recznego cofniecia: pelny obecny stan w logu uruchomienia.
        print("OBECNY STAN (kopia w logu):")
        print(json.dumps(cur, ensure_ascii=False))
    payload = dict(payload)
    if not catch_up:
        # Bez nadrabiania: gra liczy czas od teraz, nie od godziny kopii.
        payload["saved_at"] = now
    stamp = max(int(now), int(cur["updated_at"]) + 1 if cur else 0)
    status = api.write(code, payload, stamp, cur is not None)
    print("HTTP %s - ferma %s przywrocona z kopii %s." % (status, code, local_text(snap["taken_at"])))
    return 0


def main() -> int:
    key = os.environ.get("SERVICE_KEY", "").strip()
    if not key:
        raise SystemExit("Brak sekretu SUPABASE_SERVICE_KEY w ustawieniach repo "
                         "(Settings -> Secrets and variables -> Actions).")
    cfg = json.load(open("data/backend.json", encoding="utf-8"))
    api = Api(cfg["url"], key, cfg.get("table", "saves"))
    return run(os.environ, api, time.time())


if __name__ == "__main__":
    sys.exit(main())
