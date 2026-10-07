# Asiakasrekisteri – testauskäytännöt

Versio: 1.1 (päivitetty 2026-10-07: rajapintatestit, luku 4)

---

## 1. Testausvaatimukset

- Testit tehdään **Robot Framework** -työkalulla:
  - **Rajapintatestit:** RequestsLibrary (luku 4). Testit generoi, ylläpitää ja ajaa `tester`-agentti.
  - **UI-testit:** Browser-kirjasto (Playwright-pohjainen). Ne lisätään myöhemmin.
- **Unit-testejä ei tarvita.** Rajapintatestit ovat integraatiotestejä, jotka ajetaan käynnissä olevaa backendiä ja oikeaa tietokantaa vasten.
- UI-testit paikantavat elementit `id`-attribuutin perusteella (esim. `id=search-button`). Tekstiin tai CSS-rakenteeseen perustuvia paikantimia ei tarvita.

---

## 2. Id-käytännöt

- Jokaisella UI-komponentilla, jota testi käyttää tai lukee, on `id`.
- Id:t kirjoitetaan **kebab-case**-muodossa, ja ne ovat sivulla **uniikkeja**.
- Toistuvien elementtien (taulukon rivit, solut ja rivikohtaiset painikkeet) id:hen lisätään henkilön asiakasnumero: `{nro}`, esim. `edit-button-10000001`.
- Id:t ovat pysyviä: niitä ei muuteta ilman, että tätä dokumenttia päivitetään.
- Kenttäkohtainen virhe-elementti renderöidään vain, kun kentässä on virhe.
- Poiston vahvistus toteutetaan sovelluksen omana dialogina, ei selaimen `window.confirm`-ikkunana.
- Uusi UI-komponentti lisätään tämän dokumentin id-listaan samassa muutoksessa.

---

## 3. Elementtien id:t

### 3.1 Haku
| Elementti | id |
|---|---|
| Asiakasnumero-hakukenttä | `search-customer-number` |
| Etunimi-hakukenttä | `search-first-name` |
| Sukunimi-hakukenttä | `search-last-name` |
| Syntymävuosi-hakukenttä | `search-birth-year` |
| Paikkakunta-hakukenttä | `search-city` |
| Hae-painike | `search-button` |
| Tyhjennä-painike | `search-clear-button` |

### 3.2 Viestit
| Elementti | id |
|---|---|
| Globaali virheilmoitus | `error-message` |
| Virheilmoituksen sulkupainike | `error-message-close` |
| Onnistumis- ja infoviesti | `info-message` |
| Lisätyn henkilön asiakasnumero viestissä | `created-customer-number` |

### 3.3 Tulostaulukko
| Elementti | id |
|---|---|
| Taulukko | `results-table` |
| Tulosten määrä | `results-count` |
| "Ei hakutuloksia" -teksti | `no-results-message` |
| Sarakkeen suodatin | `filter-customer-number`, `filter-first-name`, `filter-last-name`, `filter-birth-year`, `filter-city` |
| Sarakkeen lajitteluotsikko | `sort-customer-number`, `sort-first-name`, `sort-last-name`, `sort-birth-year`, `sort-city` |
| Rivi | `person-row-{nro}` |
| Solut | `cell-customer-number-{nro}`, `cell-first-name-{nro}`, `cell-last-name-{nro}`, `cell-birth-year-{nro}`, `cell-city-{nro}` |
| Muokkaa-painike | `edit-button-{nro}` |
| Poista-painike | `delete-button-{nro}` |
| Edellinen sivu | `page-prev-button` |
| Seuraava sivu | `page-next-button` |
| Sivuilmaisin | `page-info` |

### 3.4 Lisäys- ja muokkausdialogi
| Elementti | id |
|---|---|
| Lisää henkilö -painike | `add-person-button` |
| Dialogi | `person-form-dialog` |
| Dialogin otsikko | `person-form-title` |
| Asiakasnumero (vain muokkaus, vain luku) | `form-customer-number` |
| Kentät | `form-first-name`, `form-last-name`, `form-birth-year`, `form-city` |
| Kenttäkohtaiset virheet | `form-error-first-name`, `form-error-last-name`, `form-error-birth-year`, `form-error-city` |
| Tallenna | `form-save-button` |
| Peruuta | `form-cancel-button` |

### 3.5 Poiston vahvistus
| Elementti | id |
|---|---|
| Dialogi | `delete-confirm-dialog` |
| Vahvistusteksti | `delete-confirm-text` |
| Poista (vahvista) | `delete-confirm-button` |
| Peruuta | `delete-cancel-button` |

---

## 4. Rajapintatestit

### 4.1 Työkalut
- Robot Framework 7 ja RequestsLibrary.
- Riippuvuudet ovat tiedostossa `requirements-dev.txt`, ja ne asennetaan samaan virtuaaliympäristöön: `.\.venv\Scripts\python.exe -m pip install -r requirements-dev.txt`.

### 4.2 Sijainti ja rakenne
- Testit ovat kansiossa `tests/api/`, yksi `.robot`-tiedosto endpointia tai aihetta kohden (esim. `create_person.robot`, `search_persons.robot`, `update_person.robot`, `delete_person.robot`, `errors.robot`).
- Yhteiset avainsanat ja muuttujat ovat tiedostossa `tests/api/resources/api.resource`.
- Backendin osoite annetaan muuttujalla `${BASE_URL}`. Oletusarvo on `http://127.0.0.1:8001`.
- Myöhemmin tulevat UI-testit sijoitetaan kansioon `tests/ui/`.

### 4.3 Testien sisältö
- Testit johdetaan speksistä (`api-conventions.md` ja `requirements.md`:n luvut 2–4), ei sovelluskoodista.
- Jokaisessa testissä on `[Documentation]`-kenttä, jossa on speksiviittaus (esim. `api-conventions.md 4.1`), sekä tagit:
  - endpoint: `create`, `search`, `update` tai `delete`
  - tyyppi: `positive` tai `negative`
- Odotetut statuskoodit, vastausten rakenne sekä virheiden `code`, `message` ja `fields` (`field`, `value`, `message`) tarkistetaan speksin mukaan sanatarkasti.
- Rajapinnan kautta ei voi testata esim. aitoa HTTP 500 -virhettä eikä lokien sisältöä. Ne kirjataan testaajan raporttiin testaamattomina.

### 4.4 Testidata
Testit ajetaan kehitystietokantaa vasten, eikä erillistä testitietokantaa ole. Siksi:
- **Testit luovat oman datansa** eivätkä oleta tietokannan olevan tyhjä.
- **Testidata yksilöidään ajokohtaisesti**:
  - Nimiin ja paikkakuntaan lisätään ajokohtainen tunniste (nimissä vain kirjaimia, esim. `Rftest` + satunnaisia kirjaimia).
  - Hakutestit käyttävät aina tätä tunnistetta, jotta tuloksiin ei sekoitu muuta dataa.
- **Testit poistavat luomansa henkilöt** (Suite Teardown), myös silloin, kun testi epäonnistuu.
- Muuhun dataan ei saa koskea. Taulujen tyhjentäminen, asiakasnumerosekvenssin nollaus ja migraatioiden ajaminen alas ovat kiellettyjä.
- Jokainen ajo kuluttaa asiakasnumeroita pysyvästi, koska numeroita ei käytetä uudelleen (`requirements.md` 2.2). Siksi testit eivät oleta tiettyä numeroa (esim. 10000000). Ne tarkistavat muodon (8 numeroa), yksilöllisyyden ja sen, ettei poistettua numeroa käytetä uudelleen.

### 4.5 Ajaminen ja tulokset
- Testejä varten käynnistetään oma backend porttiin 8001, jotta kehityspalvelin portissa 8000 ei häiriinny:
  ```powershell
  .\.venv\Scripts\python.exe -m uvicorn app.main:app --port 8001
  .\.venv\Scripts\robot.exe --outputdir test-results --xunit xunit.xml --variable BASE_URL:http://127.0.0.1:8001 tests/api
  ```
- Tulokset tallennetaan kansioon `test-results/`. Siellä säilytetään **vain uusimman ajon tulokset**: kansio tyhjennetään ennen ajoa.
- `test-results/` ei ole gitissä.
- Kansion sisältö:
  - `output.xml`, `log.html` ja `report.html` (Robot Framework)
  - `xunit.xml` (JUnit-muoto)
  - `summary.md`: ajon aika, commit, ja oliko työhakemistossa commitoimattomia muutoksia; testien määrä, läpi menneet ja hylätyt; jokainen epäonnistunut testi luokiteltuna (SOVELLUSVIRHE / TESTIVIRHE / YMPÄRISTÖ / SPEKSI EPÄSELVÄ), odotettu ja saatu tulos
