# CLAUDE.md

Asiakasrekisteri: selainsovellus henkilötietojen lisäämiseen, hakuun, muokkaukseen ja poistoon.

## Speksit (lue ennen toteutusta)

- `specs/requirements.md`: toiminnalliset vaatimukset, tietomalli, validointi, UI:n toiminta ja rajaukset
- `specs/api-conventions.md`: REST-rajapinta, endpointit, statuskoodit ja virhevastaukset
- `specs/testing-standards.md`: Robot Framework -testaus (rajapintatestit luvussa 4) ja kaikkien UI-elementtien id:t

Speksit ovat hyväksyttyjä ja ne ovat määräävä lähde. Jos toteutus vaatii poikkeamaa tai speksi on epäselvä, kysy ennen kuin teet oletuksen.

## Toteutuksen työnkulku (coder → tester → reviewer → test-runner → documenter)

Koodimuutokset tehdään agenteilla. Pääistunto ohjaa kierrosta, koska agentit eivät voi käynnistää toisiaan:

1. **Toteutus:** käynnistä `coder`-agentti tehtävällä.
2. **Testien generointi:** jos tehtävä muuttaa rajapintaa tai käyttöliittymää, käynnistä `tester`-agentti tilassa 1 (testien generointi ja päivitys) ja anna sille coderin raportin "Katselmoitava laajuus". Kerro testityyppi:
   - **API**, jos coderin muutetuissa tiedostoissa on `app/`- tai `alembic/`-kansion tiedostoja, tai jos tehtävä muuttaa `api-conventions.md`:tä tai `requirements.md`:n lukuja 2–4.
   - **UI**, jos muutetuissa tiedostoissa on `frontend/`-kansion tiedostoja, tai jos tehtävä muuttaa `requirements.md`:n lukua 5 tai `testing-standards.md`:n id-listaa.
   - Muuten siirry suoraan kohtaan 3.
3. **Katselmointi:** käynnistä `reviewer`-agentti ja anna sille sellaisenaan coderin raportti ja testaajan raportti, jos sellainen on. Raporttien alussa on katselmoitava laajuus (koodi ja testit), jonka mukaan reviewer katselmoi vain tämän tehtävän muutokset.
4. **Korjaukset:** jos tulos on `CHANGES_REQUESTED`, ohjaa löydökset sijainnin mukaan:
   - Löydökset kansiossa `tests/` menevät testaajalle, muut coderille.
   - Anna palaute sellaisenaan, mieluiten samalle agentille, jotta konteksti säilyy.
   - Jos coderin korjaus muuttaa rajapintaa, anna sen raportti myös testaajalle testien päivitystä varten.
   - Palaa kohtaan 3 ja anna reviewerille korjausraportit ja edellinen palaute.
5. **Testien ajo:** kun tulos on `APPROVED` ja tehtävä koski backendiä, frontendiä tai testejä, käynnistä `test-runner`-agentti (haiku). Se ajaa `scripts/run-tests.sh`:n (`all`, tai `api`/`ui`, jos vain toinen puoli muuttui), joka muodostaa myös yhdistetyn raportin (`testing-standards.md` luku 6).
   - `PASSED`: siirry kohtaan 6.
   - `FAILED`: käynnistä `tester`-agentti tilassa 2 (epäonnistumisten luokittelu) ja anna sille test-runnerin raportti. Ohjaa sitten luokituksen mukaan:
     - SOVELLUSVIRHE: coderille.
     - TESTIVIRHE: testaajalle (tila 1).
     - SPEKSI EPÄSELVÄ: pysähdy ja kysy käyttäjältä.
     
     Korjausten jälkeen palaa kohtaan 3.
   - `ERROR` (ympäristö): korjaa ympäristö, esim. käynnistä WSL tai vapauta portti, ja aja uudelleen. Jos korjaus ei onnistu, kysy käyttäjältä.
6. **Dokumentointi:** kun testit ovat menneet läpi, käynnistä `documenter`-agentti tilassa 1 (päivitys tehtävän jälkeen). Anna sille coderin, testaajan ja reviewerin raporttien laajuudet sekä testiajon tulos. Dokumentoija päivittää CHANGELOGin ja jäljitettävyysmatriisin, ja README:n, käyttöohjeen ja arkkitehtuurin tarpeen mukaan.
   - **Dokumentaation tarkistus:** anna dokumentoijan raportti `reviewer`-agentille. Se tarkistaa kevyesti, että dokumentaation komennot, portit, polut ja väitteet vastaavat koodia ja speksiä (reviewer.md, luku "Dokumentaatio"). Löydökset menevät dokumentoijalle. Dokumentaatiolöydökset eivät vaadi uutta testiajoa.
   - Ristiriidat, jotka dokumentoija havaitsee koodin, speksin ja testien välillä, raportoidaan käyttäjälle. Niitä ei korjata dokumentaatiossa.
7. **Commit:** kun reviewer on hyväksynyt koodin ja dokumentaation ja testit ovat menneet läpi, commitoi tehtävän muutokset heti yhdeksi commitiksi ennen seuraavaa tehtävää.
   - Commitoi coderin, testaajan ja dokumentoijan raporttien "Muutetut tiedostot" -listojen tiedostot. `test-results/` ei kuulu gitiin.
   - Kirjoita commit-viestiin tehtävä, sen kattamat speksin kohdat ja testien tulos.
   - Älä pushaa, ellei käyttäjä pyydä.
   - Näin seuraavan tehtävän commitoimattomat muutokset (`git diff`) sisältävät vain sen tehtävän muutokset.
8. **Pysähtyminen:** jos hyväksyntää ja läpi menneitä testejä ei saavuteta 3 kierroksessa, tai jos agentit ovat eri mieltä speksin tulkinnasta, pysähdy ja kysy käyttäjältä.
9. **Raportointi:** kerro käyttäjälle lopputulos, testitulokset, dokumentaatiomuutokset, avoimet kysymykset ja jäljelle jääneet MINOR-löydökset.

**Pelkkä testaus:** kun käyttäjä pyytää vain testausta, käynnistä `test-runner`-agentti. Jos tulos on `FAILED`, voit käynnistää `tester`-agentin luokittelemaan epäonnistumiset. Raportoi tulos, mutta älä käynnistä korjauksia tai commitoi ilman käyttäjän pyyntöä.

**Pelkkä dokumentointi:** kun käyttäjä pyytää dokumentaation päivitystä, käynnistä `documenter`-agentti tilassa 2 (täysi tarkistus) ja sen jälkeen reviewerin dokumentaatiotarkistus. Commitoi vain, jos käyttäjä pyytää.

Agenttien yhteistyö on kuvattu kaavioina tiedostossa `docs/agenttityonkulku.md`.

## Teknologiat

- Backend (`app/`): Python 3.12, FastAPI, SQLAlchemy 2.0, psycopg 3, PostgreSQL 17, Alembic
- Frontend (`frontend/`): React, Vite, TypeScript

## Komennot

Komennot ajetaan projektin juuressa. `.venv`-ohjelmat kutsutaan suoraan, koska execution policy voi estää `Activate.ps1`:n:

```powershell
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
docker compose up -d db                              # PostgreSQL (tai WSL, ks. README)
.\.venv\Scripts\alembic.exe upgrade head             # migraatiot
.\.venv\Scripts\fastapi.exe dev app/main.py          # backend, http://localhost:8000/docs
```

Testit ajetaan yhdellä komennolla Bashissa (Git Bash) projektin juuressa: `scripts/run-tests.sh [api|ui|all]`. Paluukoodi on 0 = PASSED, 1 = FAILED ja 2 = ERROR. Alla ovat skriptin tekemät vaiheet käsin ajettavina, ks. `specs/testing-standards.md` luvut 4–6. Robot ajetaan Bashissa (polut muodossa `.venv/Scripts/robot.exe`) tai PowerShell 7:ssä, ei Windows PowerShell 5.1:ssä. Testibackend ja Vite käynnistetään omiin ikkunoihinsa:

```powershell
.\.venv\Scripts\python.exe -m pip install -r requirements-dev.txt
.\.venv\Scripts\rfbrowser.exe init chromium                         # kerran, UI-testien selain
.\.venv\Scripts\python.exe -m uvicorn app.main:app --port 8001     # testibackend omaan porttiin
cd frontend; $env:API_PROXY_TARGET = "http://127.0.0.1:8001"; npx vite --port 5174 --strictPort   # UI-testien frontend
.\.venv\Scripts\robot.exe --outputdir test-results/api --name API --xunit xunit.xml --variable BASE_URL:http://127.0.0.1:8001 tests/api
.\.venv\Scripts\robot.exe --outputdir test-results/ui --name UI --xunit xunit.xml tests/ui
.\.venv\Scripts\rebot.exe --name "Asiakasrekisteri" --outputdir test-results/combined --output output.xml --xunit xunit.xml test-results/api/output.xml test-results/ui/output.xml
```

## Keskeiset säännöt

- UI:n tekstit ovat suomeksi ja virheilmoitukset englanniksi.
- Jokaisella UI-elementillä on `specs/testing-standards.md`:n mukainen id. Uuden elementin id lisätään speksiin.
- Validointi tehdään sekä UI:ssa että backendissä, ja backend on määräävä.
- Kaikki API-virheet palautetaan yhtenäisessä muodossa (`specs/api-conventions.md`, luku 5).
- Henkilötietoja ei kirjoiteta lokeihin.
- Skeeman muutokset tehdään Alembic-migraatioina.
- Unit-testejä ei tarvita. Rajapintatestit (`tests/api/`) ja UI-testit (`tests/ui/`) johdetaan speksistä, ja niistä vastaa `tester`-agentti. Ajot tekee `test-runner`-agentti skriptillä `scripts/run-tests.sh`. Coder ei kirjoita testejä, eikä testaaja muokkaa sovelluskoodia.
