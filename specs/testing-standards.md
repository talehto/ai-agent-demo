# Asiakasrekisteri – testauskäytännöt

Versio: 1.0 (hyväksytty 2026-09-24)

---

## 1. Testausvaatimukset

- UI-testit tehdään **Robot Framework** -työkalulla ja **Browser**-kirjastolla (Playwright-pohjainen).
- **Unit-testejä ei tarvita.**
- Testit paikantavat elementit `id`-attribuutin perusteella (esim. `id=search-button`). Tekstiin tai CSS-rakenteeseen perustuvia paikantimia ei tarvita.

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
