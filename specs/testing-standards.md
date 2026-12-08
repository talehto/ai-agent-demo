# Asiakasrekisteri – testauskäytännöt

Versio: 1.5 (päivitetty 2026-12-08: 65 vuotta täyttäneiden rivien muokattavuus luvussa 3.3)

---

## 1. Testausvaatimukset

- Testit tehdään **Robot Framework** -työkalulla:
  - **Rajapintatestit:** RequestsLibrary (luku 4). Testit generoi, ylläpitää ja ajaa `tester`-agentti.
  - **UI-testit:** Browser-kirjasto (Playwright-pohjainen, luku 5). Testit generoi, ylläpitää ja ajaa `tester`-agentti.
- **Unit-testejä ei tarvita.** Rajapinta- ja UI-testit ovat integraatiotestejä, jotka ajetaan käynnissä olevaa backendiä ja oikeaa tietokantaa vasten.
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
| Hakukenttien otsikot (label, tekstit "Asiakasnumero", "Etunimi", "Sukunimi", "Syntymävuosi", "Paikkakunta") | `search-customer-number-label`, `search-first-name-label`, `search-last-name-label`, `search-birth-year-label`, `search-city-label` |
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
| Muokkaa-painike | `edit-button-{nro}`. Ei renderöidä 65 vuotta täyttäneen rivillä (`requirements.md` 5.5.1). |
| Rivin muokattavuus | Rivielementillä `person-row-{nro}` on attribuutti `data-editable="true"` tai `data-editable="false"`. Arvo `"false"` tarkoittaa himmennettyä riviä, jolla ei ole Muokkaa-painiketta. |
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
| Kenttien otsikot (label, tekstit "Asiakasnumero", "Etunimi", "Sukunimi", "Syntymävuosi", "Paikkakunta") | `form-customer-number-label` (vain muokkaus), `form-first-name-label`, `form-last-name-label`, `form-birth-year-label`, `form-city-label` |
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
- UI-testit ovat kansiossa `tests/ui/` (luku 5).

### 4.3 Testien sisältö
- Testit johdetaan speksistä (`api-conventions.md` ja `requirements.md`:n luvut 2–4), ei sovelluskoodista.
- Jokaisessa testissä on `[Documentation]`-kenttä, jossa on speksiviittaus (esim. `api-conventions.md 4.1`), sekä tagit:
  - endpoint: `create`, `search`, `update` tai `delete`
  - tyyppi: `positive` tai `negative`
- Odotetut statuskoodit, vastausten rakenne sekä virheiden `code`, `message` ja `fields` (`field`, `value`, `message`) tarkistetaan speksin mukaan sanatarkasti.
- **HTTP 500 -virhe (`INTERNAL_ERROR`) on rajattu testauksen ulkopuolelle.** Sitä ei testata, eikä sitä raportoida testaamattomana.
- Lokien sisältöä ei voi testata rajapinnan kautta. Se kirjataan testaajan raporttiin testaamattomana.

### 4.4 Testidata
Testit ajetaan kehitystietokantaa vasten, eikä erillistä testitietokantaa ole. Siksi:
- **Testit luovat oman datansa** eivätkä oleta tietokannan olevan tyhjä.
- **Testidata yksilöidään ajokohtaisesti**:
  - Nimiin ja paikkakuntaan lisätään ajokohtainen tunniste (nimissä vain kirjaimia, esim. `Rftest` + satunnaisia kirjaimia).
  - Hakutestit käyttävät aina tätä tunnistetta, jotta tuloksiin ei sekoitu muuta dataa.
- **Testit poistavat luomansa henkilöt** (Suite Teardown), myös silloin, kun testi epäonnistuu.
- Muuhun dataan ei saa koskea. Taulujen tyhjentäminen, asiakasnumerosekvenssin nollaus ja migraatioiden ajaminen alas ovat kiellettyjä.
- Jokainen ajo kuluttaa asiakasnumeroita pysyvästi, koska numeroita ei käytetä uudelleen (`requirements.md` 2.2). Siksi testit eivät oleta tiettyä numeroa (esim. 10000000). Ne tarkistavat muodon (8 numeroa), yksilöllisyyden ja sen, ettei poistettua numeroa käytetä uudelleen.

### 4.5 Ajaminen
- Testejä varten käynnistetään oma backend porttiin 8001, jotta kehityspalvelin portissa 8000 ei häiriinny:
  ```powershell
  .\.venv\Scripts\python.exe -m uvicorn app.main:app --port 8001
  .\.venv\Scripts\robot.exe --outputdir test-results/api --name API --xunit xunit.xml --variable BASE_URL:http://127.0.0.1:8001 tests/api
  ```
- Robot ajetaan Bashissa tai PowerShell 7:ssä. Windows PowerShell 5.1:ssä Robot kaatuu konsolin koodauksen käsittelyyn (RecursionError).
- Tulokset: luku 6.

---

## 5. UI-testit

### 5.1 Työkalut
- Robot Framework 7 ja Browser-kirjasto (`robotframework-browser`, Playwright-pohjainen). Kirjasto on tiedostossa `requirements-dev.txt`.
- Asennuksen jälkeen selaimet alustetaan kerran: `.\.venv\Scripts\rfbrowser.exe init chromium`. Tämä vaatii Node.js:n.
- Selaimena on Chromium, ja testit ajetaan oletuksena **headless**-tilassa. Muuttujalla `${HEADLESS}` (oletus `True`) selaimen saa näkyviin vianetsintää varten.

### 5.2 Sijainti ja rakenne
- Testit ovat kansiossa `tests/ui/`, yksi `.robot`-tiedosto toiminnallisuutta kohden (esim. `search.robot`, `results_table.robot`, `create_person.robot`, `edit_person.robot`, `delete_person.robot`, `validation.robot`, `errors.robot`).
- Yhteiset avainsanat ja muuttujat ovat tiedostossa `tests/ui/resources/ui.resource`.
- Käyttöliittymän osoite annetaan muuttujalla `${UI_URL}` (oletus `http://127.0.0.1:5174`) ja testidatan luonnissa käytettävän backendin osoite muuttujalla `${API_URL}` (oletus `http://127.0.0.1:8001`).

### 5.3 Testien sisältö
- Testit johdetaan speksistä (`requirements.md` luvut 3, 5 ja 9), ei sovelluskoodista.
- **Elementit paikannetaan vain id:llä** luvun 3 mukaisesti (esim. `id=search-button`, `id=person-row-${nro}`). Tekstiin tai CSS-rakenteeseen perustuvia paikantimia ei käytetä. Jos tarvittavalta elementiltä puuttuu id, se on sovellusvirhe tai speksin puute, ja se raportoidaan.
  - **Poikkeus: toistuvat rivit.** Taulukon rivit saa luetella id-prefiksillä `css=[id^="person-row-"]`, kun rivien määrä tai järjestys tarkistetaan. Asiakasnumerot ovat ajokohtaisia, joten rivejä ei voi luetella muuten. Valitsin perustuu pelkkään id-attribuuttiin.
- **Näytetyt arvot verrataan tekstinä.** UI näyttää kaiken tekstinä, joten myös numerot (asiakasnumero, syntymävuosi) verrataan merkkijonoina. Arvon tyyppiä ei tarkisteta, vaan riittää, että näytetty teksti on oikea.
- **Odotukset:** jokainen tarkistus odottaa, kunnes elementti tai arvo on odotetussa tilassa.
  - Käytä Browser-kirjaston odottavia tarkistuksia (esim. `Get Text ... ==`, `Wait For Elements State`, `Wait For Condition`) riittävällä aikakatkaisulla. Oletusaikakatkaisu asetetaan suite-tasolla vähintään 10 sekuntiin.
  - Arvoa ei lueta heti toiminnon jälkeen, jos näkymässä voi vielä olla edellisen toiminnon arvo (esim. edellinen asiakasnumero, vanha hakutulos tai sulkeutumassa oleva dialogi). Odota ensin tilan muutos, kuten dialogin sulkeutuminen, arvon vaihtuminen tai hakupyynnön vastaus.
  - Kiinteitä `Sleep`-viiveitä ei käytetä.
- UI-tekstit (suomeksi) ja virheilmoitukset (englanniksi) tarkistetaan speksin mukaan sanatarkasti.
- Jokaisessa testissä on `[Documentation]`-kenttä, jossa on speksiviittaus (esim. `requirements.md 5.4`), sekä tagit:
  - alue: `search`, `table`, `create`, `edit`, `delete`, `validation` tai `errors`
  - tyyppi: `positive` tai `negative`
- Testattavia asioita ovat ainakin:
  - alkutila (lista tyhjä)
  - tyhjä haku ja "Ei hakutuloksia"
  - haun säännöt
  - taulukon suodatus, lajittelu ja sivutus (20 riviä)
  - lisäys ja asiakasnumeron näyttö
  - muokkaus
  - poisto ja vahvistusdialogi
  - listan päivittyminen muutosten jälkeen
  - kenttäkohtaiset validointivirheet
  - virhetilanteet (luku 5.8)
- Virhetilanteet, joita ei saa aikaan oikealla backendillä (palvelin alhaalla, verkkokatko), tuotetaan Browser-kirjaston keinoin, esim. reitityksellä (`Route URL`) tai offline-tilalla. HTTP 500 on rajattu testauksen ulkopuolelle kuten rajapintatesteissä.

### 5.4 Testidata
- Luvun 4.4 säännöt ovat voimassa sellaisenaan.
- Esivalmisteluun saa käyttää rajapintaa, esim. kun sivutusta varten luodaan 21 tai useampia henkilöitä. Testattava toiminto itse tehdään aina käyttöliittymän kautta.

### 5.5 Ajaminen
- UI-testejä varten käynnistetään oma backend porttiin 8001 ja oma Viten dev-palvelin porttiin 5174. Viten API-välitys ohjataan testibackendiin ympäristömuuttujalla `API_PROXY_TARGET`:
  ```powershell
  .\.venv\Scripts\python.exe -m uvicorn app.main:app --port 8001
  cd frontend; $env:API_PROXY_TARGET = "http://127.0.0.1:8001"; npx vite --port 5174 --strictPort
  .\.venv\Scripts\robot.exe --outputdir test-results/ui --name UI --xunit xunit.xml tests/ui
  ```
- Kehityspalvelimiin (8000 ja 5173) ei kosketa.

---

## 6. Testitulokset ja yhdistetty raportti

- **Vakiotapa ajaa testit** on skripti `scripts/run-tests.sh [api|ui|all]` (Git Bash, projektin juuressa). Se tekee luvuissa 4.5, 5.5 ja 6 kuvatut vaiheet: WSL:n hereillä pito, tietokannan tarkistus, palvelimet porteissa 8001 ja 5174, Robot-ajot, yhdistetty raportti, `summary.txt` (`scripts/test_summary.py`), siivous ja testidatan tarkistus. Paluukoodi on 0 = PASSED, 1 = FAILED ja 2 = ERROR. Skripti ei pysäytä prosesseja, joita se ei itse käynnistänyt. Jos portti on varattu, se päättyy tulokseen ERROR.

- Tulokset tallennetaan kansioon `test-results/`, joka ei ole gitissä:

  | Kansio | Sisältö |
  |---|---|
  | `test-results/api/` | Rajapintatestien uusin ajo |
  | `test-results/ui/` | UI-testien uusin ajo |
  | `test-results/combined/` | Yhdistetty raportti kaikista testeistä |

- Kussakin kansiossa ovat `output.xml`, `log.html`, `report.html`, `xunit.xml` (JUnit-muoto) ja `summary.txt`.
- **Vain uusin ajo säilytetään testityypeittäin.** Ennen ajoa tyhjennetään vain ajettavan testityypin kansio. Jos ajetaan pelkät rajapintatestit, UI-testien edellinen tulos säilyy.
- **Yhdistetty raportti** muodostetaan jokaisen ajon jälkeen `rebot`-komennolla kummankin testityypin uusimmasta `output.xml`:stä:
  ```powershell
  .\.venv\Scripts\rebot.exe --name "Asiakasrekisteri" --outputdir test-results/combined --output output.xml --xunit xunit.xml test-results/api/output.xml test-results/ui/output.xml
  ```
  Jos toisen testityypin tulos puuttuu, raportti muodostetaan siitä, mikä on olemassa, ja puute mainitaan yhteenvedossa.
- `summary.txt` (tekstitiedosto) sisältää:
  - ajon ajan, commitin ja tiedon siitä, oliko työhakemistossa commitoimattomia muutoksia
  - testien määrän, läpi menneet ja hylätyt
  - jokaisen epäonnistuneen testin luokiteltuna (SOVELLUSVIRHE / TESTIVIRHE / YMPÄRISTÖ / SPEKSI EPÄSELVÄ) sekä odotetun ja saadun tuloksen
  
  Yhdistetyn raportin `summary.txt` kertoo lisäksi kummankin testityypin tuloksen ja ajoajan.
