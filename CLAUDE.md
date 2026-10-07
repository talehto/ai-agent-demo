# CLAUDE.md

Asiakasrekisteri: selainsovellus henkilötietojen lisäämiseen, hakuun, muokkaukseen ja poistoon.

## Speksit (lue ennen toteutusta)

- `specs/requirements.md`: toiminnalliset vaatimukset, tietomalli, validointi, UI:n toiminta ja rajaukset
- `specs/api-conventions.md`: REST-rajapinta, endpointit, statuskoodit ja virhevastaukset
- `specs/testing-standards.md`: Robot Framework -testaus (rajapintatestit luvussa 4) ja kaikkien UI-elementtien id:t

Speksit ovat hyväksyttyjä ja ne ovat määräävä lähde. Jos toteutus vaatii poikkeamaa tai speksi on epäselvä, kysy ennen kuin teet oletuksen.

## Toteutuksen työnkulku (coder → tester → reviewer → tester)

Koodimuutokset tehdään agenteilla. Pääistunto ohjaa kierrosta, koska agentit eivät voi käynnistää toisiaan:

1. **Toteutus:** käynnistä `coder`-agentti tehtävällä.
2. **Testien generointi:** jos tehtävä muuttaa rajapintaa, käynnistä `tester`-agentti tilassa 1 (testien generointi ja päivitys) ja anna sille coderin raportin "Katselmoitava laajuus". Rajapinta muuttuu, jos coderin muutetuissa tiedostoissa on `app/`- tai `alembic/`-kansion tiedostoja, tai jos tehtävä muuttaa `api-conventions.md`:tä tai `requirements.md`:n lukuja 2–4. Muuten siirry suoraan kohtaan 3.
3. **Katselmointi:** käynnistä `reviewer`-agentti ja anna sille sellaisenaan coderin raportti ja testaajan raportti, jos sellainen on. Raporttien alussa on katselmoitava laajuus (koodi ja testit), jonka mukaan reviewer katselmoi vain tämän tehtävän muutokset.
4. **Korjaukset:** jos tulos on `CHANGES_REQUESTED`, ohjaa löydökset sijainnin mukaan:
   - Löydökset kansiossa `tests/` menevät testaajalle, muut coderille.
   - Anna palaute sellaisenaan, mieluiten samalle agentille, jotta konteksti säilyy.
   - Jos coderin korjaus muuttaa rajapintaa, anna sen raportti myös testaajalle testien päivitystä varten.
   - Palaa kohtaan 3 ja anna reviewerille korjausraportit ja edellinen palaute.
5. **Testien ajo:** kun tulos on `APPROVED` ja tehtävä koski backendiä tai testejä, käynnistä `tester`-agentti tilassa 2 (testien ajaminen). Testaaja ajaa koko rajapintatestisarjan.
   - `PASSED`: siirry kohtaan 6.
   - `FAILED`: ohjaa epäonnistumiset luokituksen mukaan:
     - SOVELLUSVIRHE: coderille.
     - TESTIVIRHE: testaajalle.
     - SPEKSI EPÄSELVÄ: pysähdy ja kysy käyttäjältä.
     
     Korjausten jälkeen palaa kohtaan 3.
   - `ERROR` (ympäristö): korjaa ympäristö, esim. käynnistä WSL, ja aja uudelleen. Jos korjaus ei onnistu, kysy käyttäjältä.
6. **Commit:** kun reviewerin tulos on `APPROVED` ja testit ovat menneet läpi, commitoi tehtävän muutokset heti yhdeksi commitiksi ennen seuraavaa tehtävää.
   - Commitoi coderin ja testaajan raporttien "Muutetut tiedostot" -listojen tiedostot. `test-results/` ei kuulu gitiin.
   - Kirjoita commit-viestiin tehtävä, sen kattamat speksin kohdat ja testien tulos.
   - Älä pushaa, ellei käyttäjä pyydä.
   - Näin seuraavan tehtävän commitoimattomat muutokset (`git diff`) sisältävät vain sen tehtävän muutokset.
7. **Pysähtyminen:** jos hyväksyntää ja läpi menneitä testejä ei saavuteta 3 kierroksessa, tai jos agentit ovat eri mieltä speksin tulkinnasta, pysähdy ja kysy käyttäjältä.
8. **Raportointi:** kerro käyttäjälle lopputulos, testitulokset, avoimet kysymykset ja jäljelle jääneet MINOR-löydökset.

**Pelkkä testaus:** kun käyttäjä pyytää vain testausta, käynnistä `tester`-agentti suoraan tilassa 2. Raportoi tulos, mutta älä käynnistä korjauksia tai commitoi ilman käyttäjän pyyntöä.

## Teknologiat

- Backend (`app/`): Python 3.12, FastAPI, SQLAlchemy 2.0, psycopg 3, PostgreSQL 17, Alembic
- Frontend (`frontend/`): React, Vite, TypeScript

## Komennot

```powershell
.\.venv\Scripts\Activate.ps1          # virtuaaliympäristö
pip install -r requirements.txt
docker compose up -d db               # PostgreSQL
alembic upgrade head                  # migraatiot
fastapi dev app/main.py               # backend, http://localhost:8000/docs
```

Rajapintatestit (Robot Framework, ks. `specs/testing-standards.md` luku 4):

```powershell
.\.venv\Scripts\python.exe -m pip install -r requirements-dev.txt
.\.venv\Scripts\python.exe -m uvicorn app.main:app --port 8001     # testibackend omaan porttiin
.\.venv\Scripts\robot.exe --outputdir test-results --xunit xunit.xml --variable BASE_URL:http://127.0.0.1:8001 tests/api
```

## Keskeiset säännöt

- UI:n tekstit ovat suomeksi ja virheilmoitukset englanniksi.
- Jokaisella UI-elementillä on `specs/testing-standards.md`:n mukainen id. Uuden elementin id lisätään speksiin.
- Validointi tehdään sekä UI:ssa että backendissä, ja backend on määräävä.
- Kaikki API-virheet palautetaan yhtenäisessä muodossa (`specs/api-conventions.md`, luku 5).
- Henkilötietoja ei kirjoiteta lokeihin.
- Skeeman muutokset tehdään Alembic-migraatioina.
- Unit-testejä ei tarvita. Rajapintatestit (`tests/api/`) johdetaan speksistä, ja niistä vastaa `tester`-agentti. Coder ei kirjoita testejä, eikä testaaja muokkaa sovelluskoodia.
