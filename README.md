# ai-agent-demo
demo for AI agent learning

Asiakasrekisteri: selainsovellus henkilötietojen lisäämiseen, hakuun, muokkaukseen ja poistoon.
Backend: FastAPI + SQLAlchemy 2.0 + PostgreSQL (psycopg 3), migraatiot Alembicilla.
Frontend: React + Vite + TypeScript (`frontend/`).
Vaatimukset ovat kansiossa `specs/`.

## Tietoturvariski

**Sovelluksessa ei ole kirjautumista eikä käyttöoikeuksia.** Kuka tahansa, joka pääsee
sovellukseen verkon kautta, voi lukea, muuttaa ja poistaa kaikki henkilötiedot, eikä
muutoksista jää audit-lokia. Poisto on pysyvä.

Aja sovellusta vain suljetussa ympäristössä (localhost tai sisäverkko). Älä avaa
backendia julkiseen verkkoon (esim. `--host 0.0.0.0` julkisella koneella).

Henkilötietoja ei kirjoiteta sovelluksen lokeihin: pääsylokista poistetaan hakuparametrit
ja asiakasnumero, ja SQL-parametrit piilotetaan lokeista ja virheilmoituksista.

## Rakenne

```
app/
  main.py          FastAPI-sovellus
  config.py        asetukset (.env / ympäristömuuttujat)
  database.py      engine, session, Base, get_db
  models.py        SQLAlchemy-mallit (Person, asiakasnumerosekvenssi)
  schemas.py       Pydantic-skeemat ja kenttävalidointi
  errors.py        yhtenäiset virhevastaukset
  log_filters.py   henkilötietojen poisto pääsylokista
  routers/         API-reitit (/api/v1/persons)
alembic/           tietokantamigraatiot
frontend/          käyttöliittymä (React + Vite + TypeScript)
  src/api.ts         API-kutsut ja virheilmoitukset
  src/validation.ts  kenttävalidointi (samat säännöt ja viestit kuin backendissä)
  src/table.ts       taulukon suodatus, lajittelu ja sivutus
  src/components/    hakulomake, tulostaulukko, viestit ja dialogit
specs/             vaatimukset ja rajapintakuvaus
```

## Käyttöönotto (Windows / PowerShell)

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
copy .env.example .env
```

## Tietokanta

### Vaihtoehto 1: Docker

```powershell
docker compose up -d db
```

`.env.example`:n oletus `DATABASE_URL` sopii Docker-kontille sellaisenaan.

### Vaihtoehto 2: PostgreSQL WSL:ssä (ilman Dockeria)

Asenna PostgreSQL WSL:n Ubuntuun (esim. `sudo apt install postgresql`) ja luo sovellukselle
oma käyttäjä ja tietokanta WSL:n komentorivillä:

```bash
sudo -u postgres psql -c "CREATE ROLE ai_agent_demo LOGIN PASSWORD 'ai_agent_demo';"
sudo -u postgres createdb -O ai_agent_demo ai_agent_demo
```

Aseta `.env`-tiedostoon:

```
DATABASE_URL=postgresql+psycopg://ai_agent_demo:ai_agent_demo@127.0.0.1:5432/ai_agent_demo
```

- Käytä osoitetta `127.0.0.1` eikä `localhost`: `localhost` voi yrittää IPv6-yhteyttä,
  jota WSL ei välitä Windowsiin.
- WSL sammuu, kun sitä ei käytetä, ja tietokanta sammuu sen mukana. Jos yhteys
  aikakatkaistaan, käynnistä WSL PowerShellissä ja yritä uudelleen:

  ```powershell
  wsl -d Ubuntu -- true
  ```

### Migraatiot

```powershell
alembic upgrade head
```

Migraatio luo taulun `persons` ja sekvenssin `person_customer_number_seq`, josta
asiakasnumerot generoidaan (10000000–99999999, poistettuja numeroita ei käytetä uudelleen).

## Backendin käynnistys

```powershell
fastapi dev app/main.py
```

- API: http://localhost:8000/api/v1/persons
- API-dokumentaatio: http://localhost:8000/docs
- Terveystarkistus: http://localhost:8000/health

## Frontendin asennus ja käynnistys

Vaatii Node.js 22:n ja npm:n. Asenna riippuvuudet kerran:

```powershell
cd frontend
npm install
```

Käynnistä kehityspalvelin (backendin on oltava käynnissä portissa 8000):

```powershell
cd frontend
npm run dev
```

- Käyttöliittymä: http://localhost:5173
- Viten dev-palvelin välittää `/api`-pyynnöt osoitteeseen `http://localhost:8000` (proxy,
  `frontend/vite.config.ts`), joten CORS-asetuksia ei tarvita kehityksessä.
- Välityksen kohteen voi vaihtaa ympäristömuuttujalla `API_PROXY_TARGET` (oletus
  `http://localhost:8000`). Esimerkiksi UI-testeissä (`specs/testing-standards.md` 5.5):
  `$env:API_PROXY_TARGET = "http://127.0.0.1:8001"; npx vite --port 5174 --strictPort`
- Tuotantoversion käännös: `npm run build` (tulos kansioon `frontend/dist/`).

## UI-elementtien id:t (testaus)

UI-testit (Robot Framework + Browser-kirjasto) paikantavat elementit `id`-attribuutilla.
Kaikki id:t ja niiden nimeämiskäytäntö on määritelty tiedostossa
[`specs/testing-standards.md`](specs/testing-standards.md):

- Id:t ovat kebab-case-muotoisia ja sivulla uniikkeja, esim. `search-button`.
- Toistuvien elementtien (taulukon rivit, solut ja rivikohtaiset painikkeet) id:hen lisätään
  henkilön asiakasnumero, esim. `person-row-10000001` ja `edit-button-10000001`.
- Kenttäkohtainen virhe-elementti (esim. `form-error-first-name`) on sivulla vain, kun
  kentässä on virhe.
- Id:t ovat pysyviä. Uuden UI-elementin id lisätään `specs/testing-standards.md`:hen samassa
  muutoksessa.


Omat muistiinpanot:
Komentoja power shelliin

aja power shell ikkunoissa: Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
front käyntiin: mene ./frontend/ kansioon ja aja:  npm run dev
bäkkäri käyntiin: fastapi dev app/main.py