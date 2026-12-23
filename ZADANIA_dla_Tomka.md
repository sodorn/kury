# Zadania dla Tomka

Tu Claude zapisuje wszystko, czego potrzebuje od Ciebie. Robisz, kiedy masz
czas, i odhaczasz (zamień [ ] na [x] albo napisz w czacie „zrobione X”).

## 1. [ ] Wymazanie starych kopii ferm z historii repo kury (ok. 5 minut)

Po co: folder `kopie/` (codzienne kopie wszystkich ferm) zniknął już z repo
i ze strony z grą, ale nadal jest w HISTORII repo `kury` (publicznego).
Claude przygotował czyszczenie, ale serwer w jego sesji nie pozwala
nadpisać historii na GitHubie - musisz wysłać to Ty.

Na komputerze, w wierszu poleceń, w pustym folderze (potrzebny git i Python):

```
pip install git-filter-repo
git clone --mirror https://github.com/sodorn/kury.git kury-mirror
cd kury-mirror
git filter-repo --path kopie --path ZGLOSZENIA.md --invert-paths
git remote add origin https://github.com/sodorn/kury.git
git push origin --delete kopie-bazy
git push --force --all origin
```

Po kolei: instalacja narzędzia, pobranie pełnej kopii repo, wyrzucenie
`kopie/` i `ZGLOSZENIA.md` z całej historii, podpięcie adresu GitHuba,
skasowanie gałęzi `kopie-bazy`, wysłanie wyczyszczonej historii.

Potem: skasuj swój stary folder z repo `kury` i sklonuj go od nowa (stara
kopia na dysku nie pasuje już do GitHuba). Napisz Claude'owi „historia
wyczyszczona” - zrobi u siebie to samo i sprawdzi wynik.

## 2. [ ] Skasuj zbędny sekret (1 minuta)

Repo kury → Settings → Secrets and variables → Actions → `SUPBASE_SERVICE_KEY`
(z literówką) → kosz. Nic go nie używa. NIE kasuj `SUPABASE_SERVICE_KEY`
ani `KOPIE_TOKEN`.

## 3. [ ] Odnów token KOPIE_TOKEN przed 22.01.2027 (5 minut)

Token wygasa 22.01.2027 - bez niego przestaną się robić kopie. Przypomnienie
przyjdzie 08.01.2027. Procedura: DOKUMENTACJA_TECHNICZNA.md, rozdział 13
(Regenerate token z ważnością na rok → Update secret w repo kury → uruchom
„Kopia calej bazy”). Tokena nie wklejaj do czatu.

## 4. [ ] Decyzje (kiedy będziesz miał głowę)

- KN1: większe kurniki (wariant C w ZADANIA.md) - tak / nie?
- Konta graczy: logowanie przez Google jako główne - tak / nie?
  (opis: BEZPIECZENSTWO.md, punkt 6)
