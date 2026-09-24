# CLAUDE.md

Asiakasrekisteri: selainsovellus henkilötietojen lisäämiseen, hakuun, muokkaukseen ja poistoon.

## Speksit (lue ennen toteutusta)

- `specs/requirements.md`: toiminnalliset vaatimukset, tietomalli, validointi, UI:n toiminta ja rajaukset
- `specs/api-conventions.md`: REST-rajapinta, endpointit, statuskoodit ja virhevastaukset
- `specs/testing-standards.md`: Robot Framework -testaus ja kaikkien UI-elementtien id:t

Speksit ovat hyväksyttyjä ja ne ovat määräävä lähde. Jos toteutus vaatii poikkeamaa tai speksi on epäselvä, kysy ennen kuin teet oletuksen.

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
