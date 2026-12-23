#!/usr/bin/env bash
# 15.3.2: zapisuje zaszyfrowany plik kopii w PRYWATNYM repo sodorn/kury-backups.
#   tools/kopia_do_repo.sh PLIK.enc GALAZ ILE_TRZYMAC
# Galaz ma JEDEN commit z ILE_TRZYMAC najnowszymi plikami (bez historii, zeby
# repo nie puchlo). Wymaga zmiennej KOPIE_TOKEN (sekret repo kury).
set -euo pipefail
PLIK="$1"; GALAZ="$2"; ILE="$3"
[ -n "${KOPIE_TOKEN:-}" ] || { echo "BLAD: brak sekretu KOPIE_TOKEN" >&2; exit 1; }
REPO="https://x-access-token:${KOPIE_TOKEN}@github.com/sodorn/kury-backups.git"
TMP=$(mktemp -d)
git init -q "$TMP/r"
cd "$TMP/r"
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git remote add origin "$REPO"
if git ls-remote --exit-code --heads origin "$GALAZ" >/dev/null 2>&1; then
  git fetch -q --depth 1 origin "$GALAZ"
  git checkout -q FETCH_HEAD -- . 2>/dev/null || true
fi
git checkout -q --orphan nowa
cp "$PLIK" .
ls kopia-*.enc | sort | head -n -"$ILE" | xargs -r rm -f
printf '%s\n' "# Zaszyfrowane kopie bazy gry (AES-256), $ILE najnowszych." \
  "Haslo: klucz serwisowy Supabase (sekret SUPABASE_SERVICE_KEY w repo kury)." \
  "Odtwarzanie jednej fermy: repo kury -> Actions -> Odtworz z kopii bazy." > README.md
git add -A
git commit -qm "Kopie ($GALAZ) do $(basename "$PLIK")"
git push -qf origin nowa:"$GALAZ"
echo "Zapisano $(basename "$PLIK") w kury-backups/$GALAZ ($(ls kopia-*.enc | wc -l) plikow)."
rm -rf "$TMP"
