# Zadania dla Tomka

Tu Claude zapisuje wszystko, czego potrzebuje od Ciebie. Robisz, kiedy masz
czas, i odhaczasz (zamień [ ] na [x] albo napisz w czacie „zrobione X”).

## 1. [x] Decyzja: KN1 (29.12, 02:46: TAK - wchodzi w 15.3.4) - więcej miejsc w dużych kurnikach

Po co: dziś duże kurniki mieszczą mało kur jak na swoją wielkość (np. kurnik
12×20 m na poziomie 10 mieści 500 kur, choć zgodnie z normą ekologiczną
zmieściłby ok. 1440). Im większy kurnik, tym luźniej - a powinno być odwrotnie
(lepsza technika = gęściej).

Propozycja (wariant C, który wybrałeś 21.12): poziomy 1-3 bez zmian, wyżej
więcej miejsc, ceny i czasy budowy bez zmian:
- poziom 4: 80 -> 96 kur
- poziom 5: 110 -> 125
- poziom 6: 150 -> 160
- poziom 7: 200 -> 280
- poziom 8: 270 -> 450
- poziom 9: 360 -> 680
- poziom 10: 500 -> 1200

Skutek: gracze z dużymi kurnikami mogą trzymać dużo więcej kur (więcej jaj
i pieniędzy, ale też więcej paszy). Napisz „KN1 tak” albo „KN1 nie”.

(Decyzja o logowaniu podjęta 29.12: własne konta, bez Google - zapisane
w BEZPIECZENSTWO.md.)

## 2. [ ] Odnów token KOPIE_TOKEN przed 22.01.2027 (5 minut)

Token wygasa 22.01.2027 - bez niego przestaną się robić kopie. Przypomnienie
przyjdzie 08.01.2027. Procedura: DOKUMENTACJA_TECHNICZNA.md, rozdział 13
(Regenerate token z ważnością na rok → Update secret w repo kury → uruchom
„Kopia calej bazy”). Tokena nie wklejaj do czatu.

## 3. [ ] Wymazanie starych kopii ferm z historii repo kury (ok. 5 minut)

Po co: folder `kopie/` (codzienne kopie wszystkich ferm) zniknął już z repo
i ze strony z grą, ale nadal jest w HISTORII repo `kury` (publicznego).
Claude przygotował czyszczenie, ale serwer w jego sesji nie pozwala
nadpisać historii na GitHubie - musisz wysłać to Ty.

Na komputerze, w wierszu poleceń, w pustym folderze (potrzebny git i Python):

Bez pip i bez instalowania czegokolwiek - wystarczy git (masz go).
PowerShell, w dowolnym pustym folderze (np. C:\temp):

```
git clone --bare https://github.com/sodorn/kury.git kury-czyszczenie
cd kury-czyszczenie
git branch -D kopie-bazy
git filter-branch --index-filter "git rm -r -q --cached --ignore-unmatch kopie ZGLOSZENIA.md" --prune-empty -- --all
git push origin --delete kopie-bazy
git push --force --all origin
```

(Sprawdzone przez Claude 29.12 na kopii repo: czyszczenie trwa ok. 10 s
plus 10 s ostrzeżenia gita, po nim w historii nie ma ani jednego commita
z kopie/ ani ZGLOSZENIA.md.)

Po kolei: pobranie pełnej kopii repo, skasowanie gałęzi `kopie-bazy`
u siebie, wyrzucenie `kopie/` i `ZGLOSZENIA.md` z całej historii,
skasowanie `kopie-bazy` na GitHubie, wysłanie wyczyszczonej historii.

Potem: skasuj swój stary folder z repo `kury` i sklonuj go od nowa (stara
kopia na dysku nie pasuje już do GitHuba). Napisz Claude'owi „historia
wyczyszczona” - zrobi u siebie to samo i sprawdzi wynik.

## 4. [ ] Skasuj zbędny sekret (1 minuta)

Repo kury → Settings → Secrets and variables → Actions → `SUPBASE_SERVICE_KEY`
(z literówką) → kosz. Nic go nie używa. NIE kasuj `SUPABASE_SERVICE_KEY`
ani `KOPIE_TOKEN`.
