# Muutosloki

Merkinnät on koottu `git log`:sta ensimmäisellä dokumentoinnin ajolla, uusin ylimpänä. Jokaisessa merkinnässä on commit, päivämäärä, muutokset käyttäjän näkökulmasta, speksin kohdat ja testien tulos. Uusi merkintä lisätään vain hyväksytylle ja testatulle tehtävälle.

## 2026-12-08: 65 vuotta täyttäneiden tietoja ei voi muokata

### Lisätty
- Henkilön tietoja ei voi muokata, jos hän täyttää tai on täyttänyt 65 vuotta (kuluva vuosi - syntymävuosi >= 65). Tulostaulukossa tällaisen henkilön rivi on himmennetty (`data-editable="false"`) eikä rivillä ole Muokkaa-painiketta. Poista-painike toimii normaalisti.
- Rajapinta estää muokkauksen myös itse: `PUT /api/v1/persons/{customer_number}` palauttaa `403` ja virhekoodin `FORBIDDEN` (`Customer <numero> cannot be edited because the person is 65 years or older.`). Tarkistusjärjestys on 404, 403, 400, 422, joten 65 vuotta täyttäneen päivitys antaa 403 rungosta riippumatta.
- Uudet moduulit `app/age_rule.py` (kuluva vuosi palvelimen kellosta) ja `frontend/src/ageRule.ts` (kuluva vuosi selaimen kellosta).

### Muutettu
- Jos käyttöliittymä saa päivityksestä vastauksen 403, se näyttää backendin viestin globaalina virheenä, sulkee dialogin ja ajaa haun uudelleen (kuten 404:ssä).
- API- ja UI-testien muokattavat testihenkilöt lasketaan kuluvasta vuodesta, jotta testit eivät vanhene vuoden vaihtuessa. Mukana uusi sivutustesti himmennetyille riveille.

Speksit: `requirements.md` 5.4, 5.5.1, 5.8; `api-conventions.md` 3, 4.3, 5; `testing-standards.md` 3.3.
Katselmointi: APPROVED 2 kierroksen jälkeen. Testit: PASSED 272/272 (API 169, UI 103).

## 2026-10-07: dokumentaatioagentti ja dokumentointivaihe (`02b7da0`)

### Lisätty
- Documenter-agentti, joka ylläpitää README:tä, käyttöohjetta, muutoslokia, jäljitettävyysmatriisia ja arkkitehtuuridokumenttia.
- Dokumentointivaihe työnkulkuun (`CLAUDE.md`): dokumentit päivitetään testien läpimenon jälkeen ja ne commitoidaan samassa commitissa. Reviewerin tarkistuslista kattaa dokumentaation.
- Dokumenttipohjat `docs/`-kansioon ja `CHANGELOG.md`.

### Muutettu
- Coder ei enää muokkaa dokumentaatiota.

Speksit: ei muutoksia. Testit: ei koodimuutoksia, joten testejä ei ajettu erikseen.

## 2026-10-07: pyynnön rungon käsittelyn yhtenäistys (`87b7ca6`)

### Muutettu
- Syntymävuosi, joka on tyhjä merkkijono `""` tai pelkkiä välilyöntejä, tulkitaan puuttuvaksi arvoksi: virhe on `Birth year is required.`.
- Lisäys (POST) jäsentää rungon samalla tavalla kuin päivitys (PUT): `NaN` ja `Infinity` missä tahansa rungossa antavat `400 Invalid request body.`

### Korjattu
- Syvään sisäkkäinen JSON-runko palautti virheen 500. Nyt POST antaa `400` ja PUT tuntemattomalle henkilölle `404` (olemassaolo tarkistetaan ennen validointia) tai olemassa olevalle `400`.
- OpenAPI-kuvauksessa (`/docs`) POST- ja PUT-rungon skeema näyttää kaikki neljä kenttää pakollisina.

Speksit: `api-conventions.md` 4.1, 4.3, 5; `requirements.md` 3, 3.1.
Katselmointi: APPROVED 2 kierroksen jälkeen. Testit: PASSED 249/249 (API 154, UI 95).

## 2026-10-07: virheiden, lajittelun ja otsikoiden speksipäätökset toteutettu (`ac4a42a`)

### Muutettu
- Virhevastauksen `fields[].value` palautetaan trimmattuna merkkijonona.
- Päivityksessä (PUT) henkilön olemassaolo tarkistetaan ennen rungon validointia: tuntematon henkilö antaa `404` myös virheellisellä tai ei-objektirungolla.
- Hakua tehtäessä virheellinen hakuparametri (400) näyttää käyttöliittymässä vain taustajärjestelmän viestin ilman kenttätietoja.
- Ensimmäinen napsautus oletuslajittelun asiakasnumerosarakkeeseen lajittelee nousevaan järjestykseen. Vasta seuraava napsautus vaihtaa laskevaan.
- Hakukentille ja lomakekentille on lisätty otsikoiden id:t.

### Korjattu
- `NaN` ja `Infinity` pyynnön rungossa antoivat virheen 500. Nyt vastaus on `400`.
- API-testit: trimmatut arvot, 404 ennen 422, syntymävuoden ja nimien tyyppisäännöt, taulukkorunko, haun 400-viesti. UI-testit: otsikot, lajittelu, tulosmäärän sanamuoto ja 400-viesti. UI-testien odotukset uudistettu: 10 s aikakatkaisu, tilan muutoksen odotus, ei kiinteitä viiveitä.

Speksit: `api-conventions.md` 4.2, 4.3, 5; `requirements.md` 3, 3.1, 5.4, 5.8; `testing-standards.md` 3.1, 3.4, 5.3.
Katselmointi: APPROVED 2 kierroksen jälkeen (R16 MINOR avoinna, korjattu seuraavassa). Testit: PASSED 244/244 (API 149, UI 95).

## 2026-10-07: speksipäätökset validoinnista, virheistä, lajittelusta ja UI-testeistä (`2ea4ba0`)

### Muutettu
- Speksit: syntymävuosi annetaan aina JSON-kokonaislukuna (`"1978"` ja `1978.0` virheellisiä), nimet aina merkkijonoina, haun 400-virheen kenttäviesti, PUT tarkistaa olemassaolon ennen validointia, ei-objektirunko antaa 400, ensimmäinen napsautus oletussarakkeeseen lajittelee nousevaan, tulosmäärän sanamuoto "1 tulos" / "N tulosta".
- `testing-standards.md` 1.3: otsikoiden id:t, rivien id-prefiksilla paikannus, näytettyjen arvojen vertailu tekstinä ja odotussäännöt UI-testeille.
- `.gitignore`: `playwright-log.txt`.

Speksit: `api-conventions.md`, `requirements.md`, `testing-standards.md` (versio 1.3). Testit: speksimuutos, testejä ei ajettu.

## 2026-10-07: UI-testit ja Viten proxyn kohde asetettavaksi (`ca7d251`)

### Lisätty
- 94 Robot Framework -UI-testiä (Browser-kirjasto, Chromium headless): haku, tulostaulukko (suodatus, lajittelu, sivutus), lisäys, muokkaus, poisto, validointi ja virhetilanteet. Elementit paikannetaan speksin id:illä.
- Ympäristömuuttuja `API_PROXY_TARGET`: Viten `/api`-välityksen kohde (oletus `http://localhost:8000`), jotta UI-testit voivat käyttää omaa backendiä.

Speksit: `requirements.md` 3, 5, 9; `testing-standards.md` 3, 5, 6.
Katselmointi: APPROVED 2 kierroksen jälkeen (T1, T2, R9-R11 korjattu). Testit: PASSED 217/217 (API 123, UI 94), yhdistetty raportti muodostettu.

## 2026-10-07: UI-testauskäytännöt ja yhdistetty testiraportti (`d2d686e`)

### Lisätty
- `testing-standards.md` 1.2: UI-testit (luku 5), erilliset API- ja UI-tulokset sekä `rebot`-yhdistetty raportti (luku 6). Yhteenveto `summary.txt`:nä, HTTP 500 rajattu testauksen ulkopuolelle.
- Tester-agentti kattaa UI-testit, yhdistetyn raportin ja WSL:n pitämisen hereillä. Reviewer tarkistaa myös UI-testit.
- `requirements-dev.txt`: `robotframework-browser`.

Speksit: `testing-standards.md` 5-6. Testit: ei ajettu (työkalu- ja speksimuutos).

## 2026-10-07: rajapintatestit (`a2cb055`)

### Lisätty
- 123 Robot Framework -rajapintatestiä (RequestsLibrary): lisäys, haku, päivitys, poisto ja yhtenäinen virhemuoto. Testit luovat tunnisteella yksilöityä dataa kehitystietokantaan ja poistavat sen Suite Teardownissa.

Speksit: `api-conventions.md` 1-5; `requirements.md` 2-4; `testing-standards.md` 4.
Katselmointi: APPROVED (R6-R8 MINOR avoinna). Testit: PASSED 123/123.

## 2026-10-07: tester-agentti ja rajapintatestauksen työnkulku (`63e52a1`)

### Lisätty
- Tester-agentti, joka generoi rajapintatestit speksistä, ajaa ne ja säilyttää uusimman tuloksen kansiossa `test-results/` (ei gitissä).
- `testing-standards.md` 1.1: luku 4 rajapintatesteistä (sijainti, testidatan säännöt jaetussa kehitystietokannassa, ajo, tulokset).
- `requirements-dev.txt` Robot Framework -riippuvuuksille.
- Työnkulku: coder, tester (generointi), reviewer, tester (ajo), commit.

Speksit: `testing-standards.md` 4. Testit: ei ajettu.

## 2026-09-24: henkilökohtaiset PowerShell-muistiinpanot README:hen (`4cab28f`)

### Lisätty
- README:n loppuun käyttäjän omat muistiinpanot PowerShell-komennoista.

## 2026-09-24: käyttöliittymä (`65f10e8`)

### Lisätty
- React + Vite + TypeScript -käyttöliittymä: hakulomake, tulostaulukko (suodatus, lajittelu ja sivutus selaimessa, 20 riviä sivulla), lisäys- ja muokkausdialogi kenttäkohtaisine virheineen, poiston vahvistusdialogi, listan päivitys muutosten jälkeen ja virheenkäsittely speksin mukaan.
- Kaikilla elementeillä on `testing-standards.md`:n id. Vite välittää `/api`-pyynnöt backendille.

Speksit: `requirements.md` 3, 5, 7, 9; `testing-standards.md`.
Katselmointi: APPROVED 2 kierroksen jälkeen (R3 MAJOR ja R4 korjattu, R5 MINOR avoinna). Testit: ei vielä testisarjaa.

## 2026-09-24: backend (`735c0cc`)

### Lisätty
- Henkilön lisäys, haku, päivitys ja poisto rajapinnassa `/api/v1/persons`. Haku on tarkka ja kirjainkoosta riippumaton, ehdot yhdistetään JA-ehdolla ja tyhjä haku palauttaa tyhjän listan.
- Asiakasnumero PostgreSQL-sekvenssistä (10000000-99999999), jota ei käytetä uudelleen. Alembic-migraatio `0001_create_persons`.
- Validointi speksin tarkoilla englanninkielisillä viesteillä ja yhtenäinen virhemuoto kaikille virheille.
- Henkilötiedot pidetään poissa lokeista.
- README: tietokannan asennus (myös WSL) ja tietoturvariski.

### Poistettu
- Esimerkkimalli `Item` ja sen reitit.

Speksit: `requirements.md` 2, 3, 4, 6, 7; `api-conventions.md`.
Katselmointi: APPROVED (2 MINOR avoinna). Testit: ei vielä testisarjaa.

## 2026-09-24: työnkulun säännöt (`352aea5`, `31645fa`, `7970262`)

### Lisätty
- Coder-agentti speksiohjattuun toteutukseen (`7970262`).
- Reviewer-agentti, joka katselmoi coderin työn speksejä vasten ja luokittelee löydökset (BLOCKER, MAJOR, MINOR), sekä coder-reviewer-työnkulku (`31645fa`).
- Jokainen hyväksytty tehtävä commitoidaan ennen seuraavaa (`352aea5`).

Testit: ei koodimuutoksia.

## 2026-09-24: projektirunko ja speksit (`07c9379`)

### Lisätty
- FastAPI + SQLAlchemy 2.0 + PostgreSQL (psycopg 3) -runko ja Alembic.
- Docker Compose paikalliselle PostgreSQL:lle, `.env.example` ja README:n käyttöönotto-ohje.
- Speksit `specs/requirements.md`, `specs/api-conventions.md` ja `specs/testing-standards.md` (versio 1.0, hyväksytty 2026-09-24) ja `CLAUDE.md`.

## 2026-09-23: ensimmäinen commit (`1e13754`)

### Lisätty
- Repositorion alustus.
