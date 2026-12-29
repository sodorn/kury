# Zadania dla Tomka

Tu Claude zapisuje wszystko, czego potrzebuje od Ciebie. Robisz, kiedy masz
czas, i odhaczasz (zamień [ ] na [x] albo napisz w czacie „zrobione X”).

## 1. [ ] Odnów token KOPIE_TOKEN przed 22.01.2027 (5 minut)

Po co: automaty kopii logują się do prywatnego repo kury-backups tokenem
KOPIE_TOKEN. Token wygasa 22.01.2027 - potem kopie przestaną się robić.
Przypomnienie (mail + telefon) przyjdzie 08.01.2027. Zrobić można wcześniej.

Krok po kroku (na komputerze, w przeglądarce):
1. github.com -> Twoje zdjęcie w prawym górnym rogu -> Settings.
2. Na samym dole lewego menu: Developer settings.
3. Personal access tokens -> Fine-grained tokens.
4. Kliknij nazwę tokena, który zrobiłeś 23.12 do kopii (dostęp do repo
   kury-backups).
5. Przycisk "Regenerate token" -> wybierz ważność (np. 1 rok) ->
   potwierdź. GitHub pokaże nowy token "github_pat_..." TYLKO RAZ -
   kliknij ikonkę kopiowania obok niego. Stary token od razu przestaje
   działać.
6. Repo kury (github.com/sodorn/kury) -> Settings (zakładka u góry repo)
   -> w lewym menu Secrets and variables -> Actions.
7. Przy KOPIE_TOKEN kliknij ołówek -> w pole Value wklej nowy token ->
   "Update secret".
8. Sprawdzenie: repo kury -> Actions -> po lewej "Kopia calej bazy" ->
   "Run workflow" -> zielony przycisk "Run workflow". Po ok. minucie zielony
   ptaszek = działa. (Kopia godzinowa sama złapie nowy token przy
   następnej pełnej godzinie.)
9. Nowego tokena nie wklejaj do czatu ani na zrzuty ekranu. Daj znać
   Claude'owi "token odnowiony" - przestawi przypomnienie.

(Ta sama procedura: DOKUMENTACJA_TECHNICZNA.md, rozdział 13, część
"Sekrety repozytorium i ich wymiana". Twoja kopia pliku na dysku jest
stara - po wyczyszczeniu historii sklonuj repo od nowa.)

## Zrobione
- [x] KN1 - więcej miejsc w kurnikach: TAK (29.12), weszło w 15.3.4.
- [x] Logowanie: własne konta, bez Google (29.12) - BEZPIECZENSTWO.md pkt 6.
- [x] Wymazanie kopii ferm z historii repo kury (29.12, ok. 20:00) -
  sprawdzone przez Claude: 0 commitów z kopie/ i ZGLOSZENIA.md, gałęzi
  kopie-bazy nie ma.
- [x] Skasowany zbędny sekret SUPBASE_SERVICE_KEY (29.12).

Zostało: sklonuj repo kury na dysku od nowa (stary folder D:\GIT\kury
ma starą historię - skasuj go albo zmień mu nazwę i zrób git clone).
