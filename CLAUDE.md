# CLAUDE.md

Asiakasrekisteri: selainsovellus henkilötietojen lisäämiseen, hakuun, muokkaukseen ja poistoon.

## Speksit (lue ennen toteutusta)

- `specs/requirements.md`: toiminnalliset vaatimukset, tietomalli, validointi, UI:n toiminta ja rajaukset
- `specs/api-conventions.md`: REST-rajapinta, endpointit, statuskoodit ja virhevastaukset
- `specs/testing-standards.md`: Robot Framework -testaus ja kaikkien UI-elementtien id:t

Speksit ovat hyväksyttyjä ja ne ovat määräävä lähde. Jos toteutus vaatii poikkeamaa tai speksi on epäselvä, kysy ennen kuin teet oletuksen.

## Toteutuksen työnkulku (coder → reviewer)

Koodimuutokset tehdään agenteilla. Pääistunto ohjaa kierrosta, koska agentit eivät voi käynnistää toisiaan:

1. Käynnistä `coder`-agentti tehtävällä.
2. Käynnistä `reviewer`-agentti ja anna sille coderin loppuraportti. Raportin alussa on osio "Katselmoitava laajuus", jonka mukaan reviewer katselmoi vain tämän tehtävän toiminnallisuudet. Välitä se sellaisenaan.
3. Jos tulos on `CHANGES_REQUESTED`, anna reviewerin palaute sellaisenaan coderille korjattavaksi (mieluiten samalle coder-agentille, jotta konteksti säilyy). Palaa sitten kohtaan 2 ja anna reviewerille sekä coderin korjausraportti että edellinen palaute.
4. Kun tulos on `APPROVED`, commitoi tehtävän muutokset heti yhdeksi commitiksi ennen seuraavaa tehtävää. Commitoi vain coderin raportin "Muutetut tiedostot" -listan tiedostot, ja kirjoita commit-viestiin tehtävä ja sen kattamat speksin kohdat. Älä pushaa, ellei käyttäjä pyydä. Näin seuraavan tehtävän commitoimattomat muutokset (`git diff`) sisältävät vain sen tehtävän muutokset.
5. Lopeta kierros, kun tulos on `APPROVED` ja muutokset on commitoitu. Jos hyväksyntää ei tule 3 kierroksessa, tai jos coder ja reviewer ovat eri mieltä speksin tulkinnasta, pysähdy ja kysy käyttäjältä.
6. Raportoi käyttäjälle lopputulos, avoimet kysymykset ja jäljelle jääneet MINOR-löydökset.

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

## Keskeiset säännöt

- UI:n tekstit ovat suomeksi ja virheilmoitukset englanniksi.
- Jokaisella UI-elementillä on `specs/testing-standards.md`:n mukainen id. Uuden elementin id lisätään speksiin.
- Validointi tehdään sekä UI:ssa että backendissä, ja backend on määräävä.
- Kaikki API-virheet palautetaan yhtenäisessä muodossa (`specs/api-conventions.md`, luku 5).
- Henkilötietoja ei kirjoiteta lokeihin.
- Skeeman muutokset tehdään Alembic-migraatioina.
- Unit-testejä ei tarvita.
