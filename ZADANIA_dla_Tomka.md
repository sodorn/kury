# Zadania dla Tomka

Tu Claude zapisuje wszystko, czego potrzebuje od Ciebie. Robisz, kiedy masz
czas, i odhaczasz (zamień [ ] na [x] albo napisz w czacie „zrobione X”).

## 1. [ ] Wygeneruj KOPIE_TOKEN JESZCZE RAZ (2 minuty) - pilne

29.12, 20:15 token został odnowiony (ważny do 29.12.2027), ale zrzut ekranu
z nowym tokenem trafił do czatu - token jest na nim cały i czytelny.
Zrób to samo jeszcze raz: Fine-grained tokens -> KOPIE_TOKEN ->
"Regenerate token" (1 rok) -> skopiuj -> repo kury -> Settings ->
Secrets and variables -> Actions -> KOPIE_TOKEN -> ołówek -> wklej ->
"Update secret". Tym razem bez zrzutu ekranu. Napisz "token odnowiony" -
Claude sprawdzi, że kopie dalej się robią.
Przypomnienie o następnym odnowieniu: 29.11.2027 (mail + telefon).

## 2. [ ] Skasuj gałąź "testowa" w kury-backups (1 minuta)

Claude przez pomyłkę założył ją 29.12 przy teście (jest w niej tylko
README) i nie ma uprawnień, żeby ją skasować. github.com/sodorn/kury-backups
-> nad listą plików "branches" (albo przełącznik gałęzi -> "View all
branches") -> przy "testowa" ikonka kosza.

## Zrobione
- [x] KN1 - więcej miejsc w kurnikach: TAK (29.12), weszło w 15.3.4.
- [x] Logowanie: własne konta, bez Google (29.12) - BEZPIECZENSTWO.md pkt 6.
- [x] Wymazanie kopii ferm z historii repo kury (29.12, ok. 20:00) -
  sprawdzone przez Claude: 0 commitów z kopie/ i ZGLOSZENIA.md, gałęzi
  kopie-bazy nie ma.
- [x] Skasowany zbędny sekret SUPBASE_SERVICE_KEY (29.12).

Zostało: sklonuj repo kury na dysku od nowa (stary folder D:\GIT\kury
ma starą historię - skasuj go albo zmień mu nazwę i zrób git clone).
