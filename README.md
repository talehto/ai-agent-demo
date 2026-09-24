# ai-agent-demo
demo for AI agent learning

FastAPI + SQLAlchemy 2.0 + PostgreSQL (psycopg 3), migraatiot Alembicilla.

## Rakenne

```
app/
  main.py        FastAPI-sovellus
  config.py      asetukset (.env / ympäristömuuttujat)
  database.py    engine, session, Base, get_db
  models.py      SQLAlchemy-mallit
  schemas.py     Pydantic-skeemat
  routers/       API-reitit
alembic/         tietokantamigraatiot
```

## Käyttöönotto (Windows / PowerShell)

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
copy .env.example .env
```

Käynnistä PostgreSQL (esim. Dockerilla) ja aja migraatiot:

```powershell
docker compose up -d db
alembic revision --autogenerate -m "init"
alembic upgrade head
```

Käynnistä kehityspalvelin:

```powershell
fastapi dev app/main.py
```

API-dokumentaatio: http://localhost:8000/docs
