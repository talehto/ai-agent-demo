# ai-agent-demo

Asiakasrekisteri: selainsovellus henkilötietojen lisäämiseen, hakuun, muokkaukseen ja poistoon. Projekti on myös demo tekoälyagenttien yhteistyöstä (coder, tester, reviewer, documenter), ks. [agenttien työnkulku](docs/agenttityonkulku.md).

- Backend (`app/`): Python 3.12, FastAPI, SQLAlchemy 2.0, psycopg 3, PostgreSQL 17, Alembic.
- Frontend (`frontend/`): React, Vite, TypeScript.
- Testit (`tests/`): Robot Framework, rajapintatestit (RequestsLibrary) ja UI-testit (Browser-kirjasto). Uusin ajo: 249/249 läpi (API 154, UI 95).

## Tietoturvariski

**Sovelluksessa ei ole kirjautumista eikä käyttöoikeuksia.** Kuka tahansa, joka pääsee sovellukseen verkon kautta, voi lukea, muuttaa ja poistaa kaikki henkilötiedot, eikä muutoksista jää audit-lokia. Poisto on pysyvä.

Aja sovellusta vain suljetussa ympäristössä (localhost tai sisäverkko). Älä avaa backendia julkiseen verkkoon (esim. `--host 0.0.0.0` julkisella koneella).

Henkilötietoja ei kirjoiteta sovelluksen lokeihin: uvicornin pääsylokista poistetaan hakuparametrit ja asiakasnumero, SQL-parametrit piilotetaan lokeista ja virheilmoituksista, eikä käsittelemättömän virheen lokiin kirjoiteta poikkeuksen viestiä.

## Vaatimukset

- Windows, PowerShell (komennot on kirjoitettu Windows PowerShell 5.1 -yhteensopiviksi)
- Python 3.12
- Node.js 20.19+ tai 22.12+ ja npm (frontend ja UI-testit)
- PostgreSQL 17: joko Docker tai PostgreSQL WSL:ssä
- Testien ajoon Bash tai PowerShell 7 (ks. [Testien ajo](#testien-ajo))

## Käyttöönotto

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
copy .env.example .env
```

Komennot kutsuvat `.venv`-ohjelmia suoraan, joten virtuaaliympäristöä ei tarvitse aktivoida. Jos haluat aktivoida sen (`.\.venv\Scripts\Activate.ps1`), katso [vianetsintä](#vianetsintä).

Varoitus: `copy .env.example .env` kirjoittaa olemassa olevan `.env`-tiedoston yli. Aja se vain ensimmäisellä kerralla.

### Ympäristömuuttujat

| Muuttuja | Käyttö | Oletus |
|---|---|---|
| `DATABASE_URL` | Tietokantayhteys (backend, Alembic). Luetaan `.env`-tiedostosta tai ympäristöstä. | `postgresql+psycopg://postgres:postgres@localhost:5432/ai_agent_demo` |
| `SQL_ECHO` | `true` tulostaa SQL-lauseet lokiin (parametrit piilotettuna). | `false` |
| `API_PROXY_TARGET` | Viten dev-palvelimen `/api`-välityksen kohde (vain frontend). | `http://localhost:8000` |

Backend lukee `.env`:n vain käynnistyessään. Käynnistä se uudelleen aina, kun `.env` muuttuu.

## Tietokanta

### Vaihtoehto 1: Docker

```powershell
docker compose up -d db
```

`.env.example`:n oletus `DATABASE_URL` sopii Docker-kontille sellaisenaan (käyttäjä `postgres`, salasana `postgres`, tietokanta `ai_agent_demo`, portti 5432).

### Vaihtoehto 2: PostgreSQL WSL:ssä (ilman Dockeria)

Asenna PostgreSQL WSL:n Ubuntuun (esim. `sudo apt install postgresql`) ja luo sovellukselle oma käyttäjä ja tietokanta WSL:n komentorivillä:

```bash
sudo -u postgres psql -c "CREATE ROLE ai_agent_demo LOGIN PASSWORD 'ai_agent_demo';"
sudo -u postgres createdb -O ai_agent_demo ai_agent_demo
```

Aseta `.env`-tiedostoon:

```
DATABASE_URL=postgresql+psycopg://ai_agent_demo:ai_agent_demo@127.0.0.1:5432/ai_agent_demo
```

Käytä osoitetta `127.0.0.1` eikä `localhost` (ks. [vianetsintä](#vianetsintä)).

### Migraatiot

Aja projektin juuressa:

```powershell
.\.venv\Scripts\alembic.exe upgrade head
```

Migraatio `0001_create_persons` luo taulun `persons` ja sekvenssin `person_customer_number_seq`, josta asiakasnumerot generoidaan (10000000-99999999, ei kiertoa, joten poistettuja numeroita ei käytetä uudelleen). Älä nollaa sekvenssiä äläkä aja migraatiota alas jaetussa tietokannassa.

## Backendin käynnistys

```powershell
.\.venv\Scripts\fastapi.exe dev app/main.py
```

- API: http://localhost:8000/api/v1/persons
- API-dokumentaatio (OpenAPI): http://localhost:8000/docs
- Terveystarkistus: http://localhost:8000/health

## Frontendin asennus ja käynnistys

Asenna riippuvuudet kerran ja käynnistä kehityspalvelin (backendin on oltava käynnissä portissa 8000):

```powershell
cd frontend
npm install
npm run dev
```

- Käyttöliittymä: http://localhost:5173
- Viten dev-palvelin välittää `/api`-pyynnöt backendille (`frontend/vite.config.ts`), joten CORS-asetuksia ei tarvita kehityksessä. Kohde on oletuksena `http://localhost:8000` ja sen voi vaihtaa muuttujalla `API_PROXY_TARGET`.
- Tuotantokäännös: `npm run build` (tulos kansioon `frontend/dist/`). Lint: `npm run lint`.

Loppukäyttäjän ohje: [docs/kayttoohje.md](docs/kayttoohje.md).

## Testien ajo

Testit ovat Robot Framework -testejä (`tests/api/` ja `tests/ui/`), ja ne ajetaan kehitystietokantaa vasten. Testit luovat ja poistavat oman datansa, mutta jokainen ajo kuluttaa asiakasnumeroita pysyvästi. Testeille käynnistetään omat palvelimet, jotta kehityspalvelimet (8000 ja 5173) eivät häiriinny: backend porttiin 8001 ja frontend porttiin 5174.

**Robot ajetaan Bashissa tai PowerShell 7:ssä.** Windows PowerShell 5.1:ssä Robot kaatuu konsolin koodauksen käsittelyyn (RecursionError). Alla olevat komennot on kirjoitettu PowerShell-muotoon. Bashissa polut ovat muotoa `.venv/Scripts/robot.exe` ja ympäristömuuttuja asetetaan komennolla `API_PROXY_TARGET=http://127.0.0.1:8001 npx vite --port 5174 --strictPort`.

**Testibackend ja Vite jäävät käyntiin ja varaavat ikkunan.** Käynnistä kumpikin omassa terminaaliikkunassaan. Aja `robot` kolmannessa ikkunassa projektin juuressa (`cd frontend` vain Vite-ikkunassa), jotta `.venv`-polut toimivat.

Kertaluonteinen asennus:

```powershell
.\.venv\Scripts\python.exe -m pip install -r requirements-dev.txt
.\.venv\Scripts\rfbrowser.exe init chromium
```

Rajapintatestit:

```powershell
.\.venv\Scripts\python.exe -m uvicorn app.main:app --port 8001
.\.venv\Scripts\robot.exe --outputdir test-results/api --name API --xunit xunit.xml --variable BASE_URL:http://127.0.0.1:8001 tests/api
```

UI-testit (testibackend portissa 8001 ja Vite portissa 5174, `API_PROXY_TARGET` ohjaa Viten proxyn testibackendiin):

```powershell
.\.venv\Scripts\python.exe -m uvicorn app.main:app --port 8001
cd frontend; $env:API_PROXY_TARGET = "http://127.0.0.1:8001"; npx vite --port 5174 --strictPort
.\.venv\Scripts\robot.exe --outputdir test-results/ui --name UI --xunit xunit.xml tests/ui
```

Yhdistetty raportti:

```powershell
.\.venv\Scripts\rebot.exe --name "Asiakasrekisteri" --outputdir test-results/combined --output output.xml --xunit xunit.xml test-results/api/output.xml test-results/ui/output.xml
```

Tulokset ovat kansiossa `test-results/` (ei gitissä). Käytännöt, `${HEADLESS}`-muuttuja ja tulosten rakenne: `specs/testing-standards.md` luvut 4-6. Speksien ja testien vastaavuus: [docs/jaljitettavyys.md](docs/jaljitettavyys.md).

## UI-elementtien id:t (testaus)

UI-testit paikantavat elementit `id`-attribuutilla. Kaikki id:t ja niiden nimeämiskäytäntö on määritelty tiedostossa [`specs/testing-standards.md`](specs/testing-standards.md):

- Id:t ovat kebab-case-muotoisia ja sivulla uniikkeja, esim. `search-button`.
- Toistuvien elementtien (taulukon rivit, solut ja rivikohtaiset painikkeet) id:hen lisätään henkilön asiakasnumero, esim. `person-row-10000001` ja `edit-button-10000001`.
- Kenttäkohtainen virhe-elementti (esim. `form-error-first-name`) on sivulla vain, kun kentässä on virhe.
- Id:t ovat pysyviä. Uuden UI-elementin id lisätään `specs/testing-standards.md`:hen samassa muutoksessa.

## Vianetsintä

| Ongelma | Syy ja ratkaisu |
|---|---|
| Tietokantayhteys aikakatkaistaan tai katkeaa, kun tietokanta on WSL:ssä | WSL sammuu, kun sitä ei käytetä, ja tietokanta sammuu sen mukana. Käynnistä WSL PowerShellissä (`wsl -d Ubuntu -- true`) ja yritä uudelleen. Tarvittaessa käynnistä PostgreSQL WSL:ssä. |
| Yhteys WSL:n tietokantaan ei toimi osoitteella `localhost` | `localhost` voi yrittää IPv6-yhteyttä, jota WSL ei välitä Windowsiin. Käytä `DATABASE_URL`:ssa osoitetta `127.0.0.1`. |
| `.env` katosi tai asetukset nollaantuivat | `copy .env.example .env` kirjoittaa olemassa olevan `.env`:n yli. Aja se vain, jos tiedostoa ei ole. |
| Muutos `.env`:ssä ei vaikuta | Backend lukee `.env`:n käynnistyessään. Käynnistä backend uudelleen. |
| Alembic ei löydä asetuksia tai migraatioita | Aja `alembic` projektin juuressa (siellä on `alembic.ini` ja `.env`). |
| PowerShell estää skriptin ajon (`Activate.ps1`, `npm`) | Execution policy estää skriptit. Salli ne vain tälle PowerShell-ikkunalle: `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass`. Vaihtoehtoisesti kutsu `.venv`-ohjelmia suoraan, esim. `.\.venv\Scripts\fastapi.exe`. |
| Robot kaatuu RecursionError-virheeseen | Robotia ajettiin Windows PowerShell 5.1:ssä. Aja Bashissa tai PowerShell 7:ssä. |
| UI-testit eivät löydä sovellusta tai testidata päätyy väärälle backendille | Tarkista, että testibackend on portissa 8001, Vite portissa 5174 (`--strictPort`) ja `API_PROXY_TARGET` osoittaa osoitteeseen `http://127.0.0.1:8001`. |
| Käyttöliittymä näyttää "The service is currently unavailable. Please try again later." | Backend ei vastaa. Tarkista, että backend ja tietokanta ovat käynnissä. |

## Rakenne

```
app/                 backend
  main.py              FastAPI-sovellus, /health
  config.py            asetukset (.env / ympäristömuuttujat)
  database.py          engine, session, Base, get_db
  models.py            SQLAlchemy-mallit (Person, asiakasnumerosekvenssi)
  schemas.py           Pydantic-skeemat ja kenttävalidointi
  errors.py            yhtenäiset virhevastaukset
  log_filters.py       henkilötietojen poisto pääsylokista
  routers/persons.py   API-reitit (/api/v1/persons)
alembic/             tietokantamigraatiot
frontend/            käyttöliittymä (React + Vite + TypeScript)
  src/api.ts           API-kutsut ja virheilmoitusten tulkinta
  src/validation.ts    kenttävalidointi (samat säännöt ja viestit kuin backendissä)
  src/table.ts         taulukon suodatus, lajittelu ja sivutus
  src/components/      hakulomake, tulostaulukko, viestit ja dialogit
tests/api/           rajapintatestit (Robot Framework)
tests/ui/            UI-testit (Robot Framework)
specs/               vaatimukset, rajapinta ja testauskäytännöt
docs/                käyttöohje, arkkitehtuuri, jäljitettävyys, agenttien työnkulku
```

## Dokumentaatio

- [Käyttöohje](docs/kayttoohje.md) (loppukäyttäjä)
- [Arkkitehtuuri](docs/arkkitehtuuri.md)
- [Jäljitettävyysmatriisi](docs/jaljitettavyys.md): speksin kohdat ja niitä testaavat testit
- [Muutosloki](CHANGELOG.md)
- [Agenttien työnkulku](docs/agenttityonkulku.md)
- Speksit: [vaatimukset](specs/requirements.md), [rajapinta](specs/api-conventions.md), [testauskäytännöt ja id:t](specs/testing-standards.md)


Omat muistiinpanot:
Komentoja power shelliin

aja power shell ikkunoissa: Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
front käyntiin: mene ./frontend/ kansioon ja aja:  npm run dev
bäkkäri käyntiin: fastapi dev app/main.py