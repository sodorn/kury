#!/usr/bin/env bash
# 15.3.2: zapisuje plik kopii w PRYWATNYM repo sodorn/kury-backups i sprzata.
#   tools/kopia_do_repo.sh PLIK|- GALAZ MAX_DNI MAX_MB [MAX_PLIKOW]
# Galaz ma JEDEN commit (bez historii) - usuniete pliki naprawde znikaja
# (repo nie puchnie). Zostaja pliki nie starsze niz MAX_DNI (wiek z daty
# RRRR-MM-DD w nazwie pliku), najwyzej MAX_PLIKOW najnowszych i razem
# najwyzej MAX_MB - przy przekroczeniu znikaja najstarsze. PLIK "-" = samo
# sprzatanie. Wymaga zmiennej KOPIE_TOKEN (sekret repo kury).
set -euo pipefail
PLIK="$1"; GALAZ="$2"; MAX_DNI="$3"; MAX_MB="$4"; MAX_PLIKOW="${5:-100000}"
[ -n "${KOPIE_TOKEN:-}" ] || { echo "BLAD: brak sekretu KOPIE_TOKEN" >&2; exit 1; }
REPO="https://x-access-token:${KOPIE_TOKEN}@github.com/sodorn/kury-backups.git"
TMP=$(mktemp -d)
git init -q "$TMP/r"
cd "$TMP/r"
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git remote add origin "$REPO"
# 15.3.4: blad polaczenia / zly token NIE moze wygladac jak "brak galezi"
# (inaczej zapisalibysmy galaz z jednym plikiem i stare kopie by zniknely).
set +e
git ls-remote --exit-code --heads origin "$GALAZ" >/dev/null 2>&1
RC=$?
set -e
if [ "$RC" -eq 0 ]; then
  git fetch -q --depth 1 origin "$GALAZ"
  git archive FETCH_HEAD | tar -x
elif [ "$RC" -eq 2 ]; then
  echo "Galaz $GALAZ jeszcze nie istnieje - zakladam nowa."
else
  echo "BLAD: nie moge polaczyc sie z kury-backups (zly albo wygasly KOPIE_TOKEN?) - nic nie zmieniam." >&2
  exit 1
fi
[ "$PLIK" = "-" ] || cp "$PLIK" .
python3 - "$MAX_DNI" "$MAX_MB" "$MAX_PLIKOW" <<'PY'
import datetime, os, re, sys
max_dni, max_mb, max_n = float(sys.argv[1]), float(sys.argv[2]), int(sys.argv[3])
pliki = []
for f in os.listdir("."):
    m = re.search(r"(\d{4}-\d{2}-\d{2})", f)
    if f == "README.md" or not m or not os.path.isfile(f):
        continue
    pliki.append((f, datetime.date.fromisoformat(m.group(1))))
pliki.sort(key=lambda x: x[0], reverse=True)          # najnowsze najpierw
dzis = datetime.datetime.now(datetime.UTC).date()
zostaw, suma = [], 0
for f, d in pliki:
    rozm = os.path.getsize(f)
    if (dzis - d).days > max_dni or len(zostaw) >= max_n or (zostaw and suma + rozm > max_mb * 1e6):
        os.remove(f)
        print("Usuwam:", f)
        continue
    zostaw.append(f)
    suma += rozm
print("Zostaje %d plikow, razem %.1f MB (limit %g dni, %g MB)." % (len(zostaw), suma / 1e6, max_dni, max_mb))
PY
printf '%s\n' "# Kopie gry (galaz $GALAZ): najwyzej $MAX_DNI dni i $MAX_MB MB." \
  "Pliki .enc zaszyfrowane (AES-256), haslo: klucz serwisowy Supabase (sekret SUPABASE_SERVICE_KEY w repo kury)." \
  "Odtwarzanie jednej fermy: repo kury -> Actions -> Odtworz z kopii bazy." > README.md
git checkout -q --orphan nowa
git add -A
git commit -qm "Kopie ($GALAZ) $(date -u +%Y-%m-%d\ %H:%M) UTC"
git push -qf origin nowa:"$GALAZ"
echo "Zapisano galaz kury-backups/$GALAZ."
rm -rf "$TMP"
