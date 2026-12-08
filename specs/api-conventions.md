# Asiakasrekisteri – rajapinta

Versio: 1.0 (hyväksytty 2026-09-24)

UI:n ja backendin välisen REST-rajapinnan käytännöt ja endpointit. Kenttien validointisäännöt ja virheviestit ovat [requirements.md](requirements.md):n luvussa 3.

---

## 1. Yleiset käytännöt

- Tyyli: REST, JSON (`Content-Type: application/json`, UTF-8).
- Perusosoite ja versiointi: `/api/v1`. Taaksepäin yhteensopimaton muutos tehdään uuteen versioon (`/api/v2`).
- JSON-kenttien nimet kirjoitetaan snake_case-muodossa (`first_name`, `customer_number`).
- Resurssit nimetään monikossa (`/persons`).
- Henkilön tunniste URL-polussa on asiakasnumero (`/persons/{customer_number}`).
- Päivitys tehdään aina koko tietueen korvauksena (`PUT`). `PATCH`-metodia ei käytetä.
- Pyynnön rungossa tuntemattomat kentät, myös `customer_number`, jätetään huomiotta.
- Tekstiarvot trimmataan (alun ja lopun välilyönnit poistetaan) ennen validointia, tallennusta ja hakua.
- Rajapinnassa ei ole autentikointia (ks. [requirements.md](requirements.md#6-tietoturva)).
- Henkilötietoja ei kirjoiteta lokeihin.

---

## 2. Henkilöresurssi

```json
{
  "customer_number": "10000001",
  "first_name": "Matti",
  "last_name": "Virtanen",
  "birth_year": 1978,
  "city": "Helsinki"
}
```

| Kenttä | Tyyppi | Huom. |
|---|---|---|
| `customer_number` | string (8 numeroa) | Järjestelmän generoima, vain luku |
| `first_name` | string | 1–30 merkkiä, kirjaimet ja väliviiva |
| `last_name` | string | 1–30 merkkiä, kirjaimet ja väliviiva |
| `birth_year` | integer | 1900–2100 |
| `city` | string | 1–50 merkkiä, vapaa teksti |

---

## 3. Statuskoodit

| Status | Käyttö |
|---|---|
| `200 OK` | Haku ja päivitys onnistuivat |
| `201 Created` | Henkilö lisättiin |
| `204 No Content` | Henkilö poistettiin |
| `400 Bad Request` | Hakuparametri on virheellinen tai pyynnön runko ei ole kelvollista JSONia |
| `403 Forbidden` | Henkilön tietoja ei saa muokata, koska hän on täyttänyt 65 vuotta (luku 4.3) |
| `404 Not Found` | Henkilöä ei löydy (esim. poistettu) tai asiakasnumero ei ole 8-numeroinen |
| `422 Unprocessable Entity` | Kenttävalidointi epäonnistui |
| `500 Internal Server Error` | Odottamaton virhe |

Statuskoodia `409` ei käytetä, koska samanaikaisten muutosten ristiriitoja ei tunnisteta.

---

## 4. Endpointit

### 4.1 Henkilön lisäys

`POST /api/v1/persons`

Pyyntö:
```json
{ "first_name": "Matti", "last_name": "Virtanen", "birth_year": 1978, "city": "Helsinki" }
```

Vastaus `201 Created`: luotu henkilö (ks. luku 2), mukana generoitu `customer_number`.

- Kaikki neljä kenttää ovat pakollisia.
- Tallennetut arvot palautetaan trimmattuina.
- Validointivirhe palauttaa `422`.

### 4.2 Henkilöiden haku

`GET /api/v1/persons?customer_number=&first_name=&last_name=&birth_year=&city=`

- Kaikki parametrit ovat valinnaisia, mutta vähintään yksi ei-tyhjä parametri tarvitaan tuloksiin.
- Parametrien arvot trimmataan. Tyhjä tai pelkistä välilyönneistä koostuva parametri tulkitaan antamattomaksi.
- **Tarkka osuma:** tekstikenttien vertailu ei riipu kirjainkoosta (`virtanen` = `Virtanen`), mutta osittainen osuma ei riitä.
- `birth_year` on tarkka osuma yhteen vuoteen. Välihakua ei tueta.
- `customer_number` on tarkka osuma.
- Useat parametrit yhdistetään ehdolla **JA**.
- **Jos yhtään ei-tyhjää parametria ei ole annettu**, vastaus on `200` ja tyhjä lista `[]`.
- Vastaus palauttaa **kaikki** osumat (enintään 1000). Backend ei sivuta tuloksia. Tulokset järjestetään asiakasnumeron mukaan nousevasti.
- Jos `birth_year` ei ole kokonaisluku, vastaus on `400`. Rivillä on `{"field": "birth_year", "value": "<annettu arvo>", "message": "Birth year must be an integer."}`. Hakuparametrille ei tehdä muuta validointia, joten esim. vuosi 1850 palauttaa tyhjän listan.

Vastaus `200 OK`:
```json
[
  { "customer_number": "10000001", "first_name": "Matti", "last_name": "Virtanen", "birth_year": 1978, "city": "Helsinki" }
]
```

### 4.3 Henkilön päivitys

`PUT /api/v1/persons/{customer_number}`

- Päivitys korvaa koko tietueen. Kaikki neljä kenttää ovat pakollisia, eikä yksikään saa jäädä tyhjäksi. Validointi on sama kuin lisäyksessä.
- Asiakasnumero ei muutu.
- Vastaus `200 OK` sisältää päivitetyn henkilön.
- Jos henkilöä ei löydy, vastaus on `404`. Validointivirhe palauttaa `422`.
- **Henkilön olemassaolo tarkistetaan ennen rungon validointia.** Jos henkilöä ei löydy, vastaus on `404`, vaikka runko olisi samalla virheellinen. Tämä koskee myös asiakasnumeroa, joka ei ole 8-numeroinen, ja runkoa, joka ei ole kelvollista JSON-objektia. Olemassa olevaan henkilöön kohdistuvassa pyynnössä runko, joka ei ole kelvollista JSON-objektia, palauttaa `400` (luku 5).
- **65 vuotta täyttäneen tietoja ei voi muokata** (`requirements.md` 5.5.1). Jos tallennetun henkilön `kuluva vuosi − birth_year ≥ 65` (kuluva vuosi palvelimen kellosta), vastaus on `403` eikä tietoja muuteta.
- **Tarkistusjärjestys:**
  1. Henkilön olemassaolo (`404`).
  2. Ikäsääntö (`403`). Ikäsääntö tarkistetaan ennen rungon jäsennystä ja validointia, joten 65 vuotta täyttäneen päivitys palauttaa `403` rungosta riippumatta.
  3. Runko (`400`).
  4. Kenttävalidointi (`422`).
- Viimeisin tallennus voittaa (ei ristiriitojen tunnistusta).

### 4.4 Henkilön poisto

`DELETE /api/v1/persons/{customer_number}`

- Poistaa henkilön ja kaikki hänen tietonsa pysyvästi (ei soft deletea).
- Onnistunut poisto palauttaa `204 No Content`.
- Jos henkilöä ei löydy, esim. koska hänet on jo poistettu, vastaus on `404`.

---

## 5. Virhevastaukset

Kaikki virheet palautetaan samassa muodossa. Viestit ovat englanniksi.

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Validation failed.",
    "fields": [
      { "field": "first_name", "value": "Matti3", "message": "First name may only contain letters and hyphens." },
      { "field": "birth_year", "value": 1850, "message": "Birth year must be an integer between 1900 and 2100." }
    ]
  }
}
```

- `fields` sisältää **jokaisen** virheellisen kentän tai parametrin, sen **virheellisen arvon** (`value`; `null`, jos arvo puuttui) ja viestin.
- Merkkijonoarvot palautetaan `value`-kentässä **trimmattuina**. Esimerkiksi pelkistä välilyönneistä koostuva arvo palautetaan muodossa `""`. Muun tyyppiset arvot (luku, totuusarvo, `null`) palautetaan sellaisinaan.
- Pyynnön runko on aina JSON-objekti. Runko, joka ei ole kelvollista JSONia tai on muu kuin objekti (esim. taulukko `[]`), palauttaa `400` ja viestin `Invalid request body.`
- Jos virhe ei koske tiettyä kenttää, `fields` on tyhjä lista.
- Kenttien validointiviestit ovat [requirements.md](requirements.md#31-validointivirheiden-viestit-englanniksi):n luvussa 3.1.

| Status | `code` | `message` |
|---|---|---|
| 400 | `BAD_REQUEST` | `Invalid search parameter.` tai `Invalid request body.` |
| 403 | `FORBIDDEN` | `Customer <numero> cannot be edited because the person is 65 years or older.` |
| 404 | `NOT_FOUND` | `Customer <numero> was not found. It may have been deleted by another user.` |
| 422 | `VALIDATION_ERROR` | `Validation failed.` |
| 500 | `INTERNAL_ERROR` | `An unexpected error occurred.` |

FastAPIn oletusmuotoiset virhevastaukset (esim. `{"detail": ...}`) on muunnettava yllä olevaan muotoon.
