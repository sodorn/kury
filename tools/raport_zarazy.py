#!/usr/bin/env python3
"""Raport zarazy z kopii godzinowych (saves_snapshots). Tylko odczyt.

Uzycie: workflow raport-zarazy.yml (KOD albo NAZWA, SERVICE_KEY)."""
import collections
import json
import os
import sys
import urllib.parse
import urllib.request
from datetime import datetime
from zoneinfo import ZoneInfo

WARSAW = ZoneInfo("Europe/Warsaw")


def get(url, key, path):
    req = urllib.request.Request(url + "/rest/v1/" + path,
                                 headers={"apikey": key, "Authorization": "Bearer " + key})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read().decode() or "[]")


def row_report(p):
    adult_vax = adult_unvax = sick = sick_vax = 0
    sick_breeds = collections.Counter()
    unvax_breeds = collections.Counter()
    for b in p.get("chickens") or []:
        if b.get("vax"):
            adult_vax += 1
        else:
            adult_unvax += 1
            unvax_breeds[b.get("breed")] += 1
        if b.get("sick"):
            sick += 1
            sick_breeds[b.get("breed")] += 1
            if b.get("vax"):
                sick_vax += 1
    chicks = p.get("chicks") or []
    chick_sick = sum(1 for c in chicks if c.get("sick"))
    dead = collections.Counter(c.get("cause") for c in p.get("corpses") or [])
    return (adult_vax, adult_unvax, sick, sick_vax, len(chicks), chick_sick,
            p.get("outbreak_on"), p.get("outbreak_breed") or "-", dict(dead),
            dict(unvax_breeds), dict(sick_breeds))


def main():
    key = os.environ.get("SERVICE_KEY", "").strip()
    if not key:
        raise SystemExit("Brak sekretu SUPABASE_SERVICE_KEY")
    cfg = json.load(open("data/backend.json", encoding="utf-8"))
    url = cfg["url"].rstrip("/")
    code = os.environ.get("KOD", "").strip()
    name = os.environ.get("NAZWA", "").strip().lower()
    if not code:
        rows = get(url, key, "%s?select=player_id,payload->>farm_name" % cfg.get("table", "saves"))
        hits = [r["player_id"] for r in rows if name and name in str(r.get("farm_name") or "").lower()]
        if not hits:
            raise SystemExit("Nie ma fermy o nazwie zawierajacej %r" % name)
        code = hits[0]
        print("Nazwa %r -> kod %s" % (name, code))
    q = urllib.parse.urlencode({"player_id": "eq." + code, "order": "taken_at.asc",
                                "select": "taken_at,payload"})
    snaps = get(url, key, "saves_snapshots?" + q)
    print("Kopii fermy %s: %d" % (code, len(snaps)))
    print("%-16s %5s %6s %5s %9s %6s %6s %-5s %-12s %s" % (
        "czas PL", "szcz", "NIEsz", "chore", "chore_sz!", "piskl", "pchore", "ognis", "rasa", "zwloki / nieszczepione wg rasy / chore wg rasy"))
    alarms = []
    for s in snaps:
        p = s.get("payload") or {}
        when = datetime.fromisoformat(s["taken_at"].replace("Z", "+00:00")).astimezone(WARSAW)
        r = row_report(p)
        print("%-16s %5d %6d %5d %9d %6d %6d %-5s %-12s %s | %s | %s" % (
            when.strftime("%m-%d %H:%M"), r[0], r[1], r[2], r[3], r[4], r[5],
            "TAK" if r[6] else "-", r[7], r[8], r[9], r[10]))
        if r[3] > 0 or ((r[2] > 0 or r[5] > 0 or r[6]) and r[1] == 0):
            alarms.append(when.strftime("%m-%d %H:%M"))
    print()
    if alarms:
        print("UWAGA - choroba przy braku nieszczepionych doroslych albo chora szczepiona:", alarms)
    else:
        print("Ani razu: chora szczepiona kura ani zaraza bez nieszczepionych doroslych.")


if __name__ == "__main__":
    sys.exit(main())
