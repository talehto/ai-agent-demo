# Arkkitehtuuri

Asiakasrekisteri on selainsovellus, jossa React-käyttöliittymä keskustelee REST/JSON-rajapinnan kautta FastAPI-backendin kanssa, ja backend tallentaa tiedot PostgreSQL:ään. Vaatimukset ovat `specs/`-kansiossa. Tämä dokumentti kertoo, miten ne on toteutettu ja miksi, eikä toista speksiä. Agenttien yhteistyöstä ks. [agenttityonkulku.md](agenttityonkulku.md).

## Komponentit

```mermaid
flowchart LR
    selain["Selain<br/>React + Vite + TypeScript"]
    vite["Viten dev-palvelin<br/>:5173 (testeissä :5174)<br/>proxy /api"]
    api["FastAPI-backend<br/>:8000 (testeissä :8001)"]
    db[("PostgreSQL 17<br/>taulu persons<br/>sekvenssi person_customer_number_seq")]
    selain -->|HTTP| vite
    vite -->|"/api (API_PROXY_TARGET)"| api
    api -->|"SQLAlchemy 2.0 + psycopg 3"| db
    alembic["Alembic<br/>migraatiot"] -.->|skeema| db
    robot["Robot Framework<br/>tests/api, tests/ui"] -.->|"RequestsLibrary"| api
    robot -.->|"Browser (Chromium)"| vite
```

Tuotantoversiossa Vite-palvelin korvautuu `npm run build` -käännöksellä (`frontend/dist/`), mutta sen tarjoilua ei ole toteutettu. Sovellus on tarkoitettu ajettavaksi kehityspalvelimilla suljetussa ympäristössä.

## Pyynnön kulku

Esimerkki: henkilön päivitys (`PUT /api/v1/persons/{customer_number}`).

1. `PersonFormDialog` validoi kentät (`validation.ts`). Virheet näytetään kentän alla eikä pyyntöä lähetetä.
2. `api.ts` lähettää `fetch`-pyynnön. Vite välittää `/api`-polun backendille.
3. `app/main.py`: uvicornin pääsylokin suodatin on asennettu ja `unhandled_error_middleware` ympäröi pyynnön.
4. `routers/persons.py`: riippuvuus `_raw_json_body` lukee rungon JSONina. Reitti hakee henkilön (`_get_person`, 404 jos ei löydy), tarkistaa ikäsäännön (`age_rule.is_aged_65_or_older`, 403 jos henkilö on 65-vuotias tai vanhempi) ja vasta sitten validoi rungon `PersonIn`-skeemalla (`schemas.py`, 422 virheestä). Tarkistusjärjestys on siis 404, 403, 400 (virheellinen runko), 422.
5. Reitti kirjoittaa muutokset SQLAlchemy-istunnolla (`database.get_db`) ja vastaa `PersonOut`-skeemalla. `customer_number` muutetaan merkkijonoksi.
6. Virheet muunnetaan yhtenäiseen muotoon `errors.py`:ssä (`{"error": {"code", "message", "fields"}}`, ks. `specs/api-conventions.md` luku 5).
7. `api.ts` tulkitsee vastauksen: onnistuminen palauttaa henkilön, virhe heitetään `ApiError`-poikkeuksena (400, 403, 404 ja 422 näyttävät backendin viestin, 502-504 ja katkos "service unavailable", muut "unexpected error"). `App.tsx` näyttää kenttävirheet lomakkeessa tai muut virheet globaalissa ilmoituksessa, ja onnistumisen jälkeen ajaa voimassa olevan haun uudelleen.

## Backend (`app/`)

| Moduuli | Vastuu |
|---|---|
| `main.py` | Luo FastAPI-sovelluksen, asentaa lokisuodattimen ja virheenkäsittelijät, rekisteröi reitit ja `/health`-päätepisteen |
| `config.py` | Asetukset (`DATABASE_URL`, `SQL_ECHO`) `.env`-tiedostosta tai ympäristöstä (pydantic-settings) |
| `database.py` | SQLAlchemy-engine (`hide_parameters=True`, `pool_pre_ping`), istuntotehdas, `Base` ja `get_db` |
| `models.py` | `Person`-malli ja asiakasnumeron sekvenssi |
| `schemas.py` | `PersonIn` (kenttävalidointi speksin viesteillä) ja `PersonOut` |
| `errors.py` | `ApiError`, virhemuodon rakentajat, poikkeuskäsittelijät ja odottamattomien virheiden middleware |
| `age_rule.py` | Ikäsääntö: `EDIT_AGE_LIMIT` (65), `is_aged_65_or_older` ja riippuvuus `get_current_year` (palvelimen kello) |
| `log_filters.py` | Poistaa hakuparametrit ja asiakasnumeron uvicornin pääsylokista |
| `routers/persons.py` | Reitit `GET/POST /api/v1/persons`, `PUT/DELETE /api/v1/persons/{customer_number}` |
| `alembic/versions/0001_create_persons.py` | Taulu `persons` ja sekvenssi `person_customer_number_seq` |

## Frontend (`frontend/src/`)

| Moduuli | Vastuu |
|---|---|
| `App.tsx` | Sovelluksen tila (haku, tulokset, suodattimet, lajittelu, sivu, viestit, dialogit) ja toimintojen ohjaus |
| `api.ts` | API-kutsut ja virheiden muunto käyttäjälle näytettäviksi englanninkielisiksi viesteiksi |
| `validation.ts` | Lomakkeen kenttävalidointi (samat säännöt ja viestit kuin backendissä) |
| `table.ts` | Taulukon sarakkeet, suodatus, lajittelu (`localeCompare` `fi`) ja sivutus (20 riviä) |
| `ageRule.ts` | Ikäsääntö selaimessa: `EDIT_AGE_LIMIT`, `isAged65OrOlder`, `isEditable` ja `currentYear` (selaimen kello). Ohjaa rivin himmennystä ja Muokkaa-painikkeen näyttämistä |
| `types.ts` | Yhteiset tyypit |
| `components/SearchForm.tsx` | Hakulomake |
| `components/ResultsTable.tsx` | Tulostaulukko, suodattimet, lajitteluotsikot ja sivutus. Rivillä `data-editable`, ja 65 vuotta täyttäneen rivi saa luokan `not-editable` (himmennys `index.css`:ssä) eikä Muokkaa-painiketta |
| `components/PersonFormDialog.tsx` | Lisäys- ja muokkausdialogi |
| `components/DeleteConfirmDialog.tsx` | Poiston vahvistusdialogi (oma komponentti, ei `window.confirm`) |
| `components/Messages.tsx` | Globaali virheilmoitus ja onnistumis- tai infoviesti |

## Ei-ilmeiset ratkaisut

| Ratkaisu | Syy |
|---|---|
| **POST ja PUT jäsentävät rungon raakana JSONina** (`_raw_json_body`) ja validoivat sen vasta reitin sisällä (`_validate_person_body`). | FastAPI validoisi rungon ennen reittiä, mutta speksi vaatii, että PUT palauttaa 404 ennen validointia (`api-conventions.md` 4.3). Lisäksi `NaN`, `Infinity` ja syvä sisäkkäisyys (`RecursionError`) pitää muuttaa virheeksi 500 sijaan: ne antavat `400 Invalid request body.` yhtenäisessä virhemuodossa. |
| **`PersonIn`-skeema on kirjoitettu käsin `openapi_extra`-asetukseen** (`_PERSON_IN_BODY`). | Koska runko luetaan raakana, FastAPI ei tiedä sen skeemaa. Ilman asetusta `/docs` ei näyttäisi pyynnön rakennetta. |
| **`PersonIn` käyttää `mode="plain"` -validaattoreita ja oletusarvoa `None`**. | Tyyppitarkistukset (esim. `"1978"` tai `1978.0` ei kelpaa) ja virheviestit ovat speksin sanatarkkoja, joten Pydanticin omia tyyppimuunnoksia ja viestejä ei käytetä. |
| **Asiakasnumero tulee PostgreSQL-sekvenssistä** (`person_customer_number_seq`, `cycle=False`). Sekvenssiä ei saa nollata. | Numero ei saa kiertää eikä käytetä uudelleen, vaikka henkilö poistetaan (`requirements.md` 2.2). Sekvenssi takaa tämän myös rinnakkaisissa lisäyksissä. Siksi testit eivät nollaa sekvenssiä eivätkä oleta tiettyä numeroa. API palauttaa numeron merkkijonona, vaikka tietokannassa se on kokonaisluku. |
| **Henkilötiedot suodatetaan lokeista**: `hide_parameters=True` (SQL-parametrit), `RedactAccessLogFilter` (uvicornin pääsyloki) ja virhelokissa vain poikkeuksen tyyppi ja koodipaikat. | Speksi kieltää henkilötiedot lokeissa (`requirements.md` 6). Pääsyloki sisältäisi hakuparametrit ja asiakasnumeron, ja poikkeusviestit voivat sisältää arvoja. Lokisuodatin korvaa polun numeron muodolla `{customer_number}`. |
| **Ikäsääntö on kahdessa paikassa ja kuluva vuosi tulee kellosta**: palvelimella `get_current_year()` (`app/age_rule.py`) ja selaimessa `currentYear()` (`frontend/src/ageRule.ts`). | Backend on määräävä (403), UI piilottaa Muokkaa-painikkeen nopeaa palautetta varten (`requirements.md` 5.5.1). Kuluva vuosi on riippuvuus (`Depends`), jonka voi korvata (`app.dependency_overrides`), mutta testit eivät tee niin: ne laskevat muokattavien henkilöiden syntymävuoden kuluvasta vuodesta. Selaimen ja palvelimen kellot voivat vuodenvaihteessa poiketa toisistaan, jolloin UI voi näyttää Muokkaa-painikkeen mutta backend vastaa 403. UI näyttää tällöin backendin viestin, sulkee dialogin ja päivittää listan. Kun sääntö muuttuu, päivitä molemmat moduulit. |
| **PUT-tarkistusjärjestys on 404, 403, 400, 422** (`replace_person`). | 65 vuotta täyttäneen päivitys antaa 403 rungosta riippumatta, kuten tuntematon henkilö 404 (`api-conventions.md` 4.3). Ikäsääntö tarkistetaan ennen rungon validointia. Ikä lasketaan tallennetusta syntymävuodesta, ei pyynnön rungosta. |
| **Kaikki virheet yhtenäiseen muotoon**, myös FastAPIn omat 404- ja 405-virheet, ja odottamattomat poikkeukset (500) middlewarella. | `specs/api-conventions.md` luku 5. Käsittelijä `validation_error_handler` päättelee 400:n (virheellinen runko tai hakuparametri) ja 422:n (kenttävirhe) virheen sijainnista. |
| **Haun virheellinen asiakasnumero tai syntymävuosi välin ulkopuolella palauttaa tyhjän listan, ei virhettä.** Vain ei-kokonaisluku `birth_year` antaa 400. | Speksin mukaan hakuparametrille ei tehdä muuta validointia (`api-conventions.md` 4.2). |
| **Backend on validoinnissa määräävä, mutta UI validoi samat säännöt ennen lähetystä.** Sääntöjä ylläpidetään kahdessa paikassa (`schemas.py`, `validation.ts`). | Nopea palaute käyttäjälle ja speksin vaatimus (`requirements.md` 3). Kun sääntö muuttuu, päivitä molemmat. |
| **UI estää hakujen kilpatilanteet**: `searchSeq` numeroi hakupyynnöt ja vain viimeisin vastaus päivittää näkymän. `currentSearch` muistaa voimassa olevat ehdot ja `newSearchPending` erottaa uuden haun (sivu 1) päivityksestä (sivu säilyy tai siirtyy viimeiselle). Hae-painike on pois käytöstä haun aikana. | Hidas vanha vastaus ei saa ylikirjoittaa uudempaa tulosta, ja listan päivityksen muutosten jälkeen pitää säilyttää suodattimet ja lajittelu (`requirements.md` 5.3, 5.7). |
| **Globaalit viestit renderöidään dialogin yläpuolelle** (`messages` välitetään dialogille). | Modaalin tausta peittäisi muuten virheilmoituksen, kun tallennus epäonnistuu dialogin ollessa auki. |
| **Kun tietokanta on WSL:ssä, yhteys otetaan osoitteeseen `127.0.0.1`.** (Dockerilla `localhost` toimii.) | `localhost` voi yrittää IPv6-yhteyttä, jota WSL ei välitä Windowsiin. WSL ja sen mukana tietokanta sammuvat, kun niitä ei käytetä. |
| **Testeille on omat portit: backend 8001 ja Vite 5174** (`--strictPort`). Viten proxyn kohde asetetaan muuttujalla `API_PROXY_TARGET` (oletus `http://localhost:8000`, `vite.config.ts`). | UI-testit saavat oman backendin, eivätkä häiritse kehityspalvelimia (8000 ja 5173). |

## Testausarkkitehtuuri

- **Robot Framework**, ei unit-testejä. Testit ovat integraatiotestejä, jotka ajetaan käynnissä olevaa backendiä ja oikeaa tietokantaa vasten (`specs/testing-standards.md` luku 1).
- **API-testit** (`tests/api/`, RequestsLibrary): yksi tiedosto endpointia tai aihetta kohden, yhteiset avainsanat tiedostossa `resources/api.resource`. Backendin osoite on `${BASE_URL}` (oletus `http://127.0.0.1:8001`).
- **UI-testit** (`tests/ui/`, Browser-kirjasto eli Playwright, Chromium headless): elementit paikannetaan vain `id`:llä. Yhteiset avainsanat ovat tiedostossa `resources/ui.resource` ja verkkovirheiden simulointi (reititys) tiedostossa `resources/browser_network.js`. Osoitteet ovat `${UI_URL}` (oletus `http://127.0.0.1:5174`) ja `${API_URL}` (oletus `http://127.0.0.1:8001`).
- **Testidata:** ei erillistä testitietokantaa. Testit luovat ajokohtaisella tunnisteella yksilöityä dataa ja poistavat sen Suite Teardownissa. Tauluja ei tyhjennetä eikä sekvenssiä nollata. Jokainen ajo kuluttaa asiakasnumeroita pysyvästi.
- **Tulokset:** `test-results/{api,ui,combined}/` (`output.xml`, `log.html`, `report.html`, `xunit.xml`, `summary.txt`). Yhdistetty raportti muodostetaan `rebot`illa. Vain uusin ajo säilytetään, eikä kansio ole gitissä.
- **Jäljitettävyys:** jokaisen testin `[Documentation]`-kentässä on speksiviittaus, ja viittauksista muodostuu [jäljitettävyysmatriisi](jaljitettavyys.md).
- **Rajaukset:** HTTP 500 ja lokien sisältö eivät kuulu testeihin (`testing-standards.md` 4.3).
