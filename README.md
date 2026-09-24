# ai-agent-demo
demo for AI agent learning

Asiakasrekisteri: selainsovellus henkilötietojen lisäämiseen, hakuun, muokkaukseen ja poistoon.
Backend: FastAPI + SQLAlchemy 2.0 + PostgreSQL (psycopg 3), migraatiot Alembicilla.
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
