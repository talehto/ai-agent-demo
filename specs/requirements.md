# Asiakasrekisteri – toiminnalliset vaatimukset

Versio: 1.0 (hyväksytty 2026-09-24)

Tämä dokumentti kuvaa asiakasrekisterisovelluksen hyväksytyt vaatimukset toteuttajalle (koodariagentille) ja testaajille. Kaikki kohdat ovat velvoittavia, ellei toisin mainita.

Liittyvät dokumentit:
- [api-conventions.md](api-conventions.md): REST-rajapinta, endpointit ja virhevastaukset
- [testing-standards.md](testing-standards.md): UI-testaus ja elementtien id:t

---

## 1. Yleiskuvaus

Selainpohjainen sovellus, jolla henkilötietoja lisätään, haetaan, muokataan ja poistetaan. Sovellus koostuu:

- **Backendistä:** REST/JSON-rajapinta, Python 3.12, FastAPI, SQLAlchemy 2.0, PostgreSQL 17, Alembic-migraatiot. Pohjana on repositorion nykyinen FastAPI-projekti (`app/`). Esimerkkimalli `Item` ja sen reitit poistetaan.
- **Frontendistä:** React + Vite + TypeScript kansiossa `frontend/`.

---

## 2. Tietomalli

### 2.1 Henkilö (`Person`)

| Kenttä | JSON-nimi | Tyyppi | Pakollinen | Muokattavissa | Kuvaus |
|---|---|---|---|---|---|
| Asiakasnumero | `customer_number` | merkkijono, 8 numeroa | – | Ei | Järjestelmän generoima, yksilöivä tunniste |
| Etunimi | `first_name` | merkkijono | Kyllä | Kyllä | |
| Sukunimi | `last_name` | merkkijono | Kyllä | Kyllä | |
| Syntymävuosi | `birth_year` | kokonaisluku | Kyllä | Kyllä | |
| Asuinpaikkakunta | `city` | merkkijono | Kyllä | Kyllä | |

### 2.2 Asiakasnumero

- Järjestelmä generoi sen luonnin yhteydessä juoksevana numerona väliltä **10000000–99999999**, esimerkiksi PostgreSQL-sekvenssillä, jonka aloitusarvo on 10000000.
- Numero on aina tasan 8 numeroa pitkä, eikä siinä ole etunollia.
- Numero on yksilöivä (unique). **Poistetun henkilön numeroa ei käytetä uudelleen.**
- Numeroa ei voi muuttaa.
- Asiakasnumero on henkilön tunniste rajapinnassa (URL-polussa).
- Rajapinta palauttaa numeron JSONissa merkkijonona, esim. `"10000001"`.

### 2.3 Kaksoiskappaleet

Samoilla tiedoilla (etunimi, sukunimi, syntymävuosi, paikkakunta) voi olla useita henkilöitä. Heidät erottaa asiakasnumero.

---

## 3. Kenttien validointi

Samat säännöt tarkistetaan sekä UI:ssa (ennen lähetystä) että backendissä. **Backendin validointi on määräävä.**

Kaikille tekstikentille:
1. Alun ja lopun välilyönnit poistetaan (trim) ennen validointia ja tallennusta.
2. Tyhjä arvo tai pelkistä välilyönneistä koostuva arvo on virheellinen (kenttä puuttuu).

| Kenttä | Säännöt |
|---|---|
| Etunimi, sukunimi | Annetaan aina merkkijonona. 1–30 merkkiä trimmauksen jälkeen. Sallittuja merkkejä ovat vain kirjaimet (Unicode, esim. a–z, ä, ö, å, é, ñ, ø, ü) ja väliviiva `-`. Arvossa on oltava vähintään yksi kirjain. Välilyönti, heittomerkki, numerot ja muut erikoismerkit eivät kelpaa. Muu kuin merkkijono (esim. luku `123`) on virheellinen. |
| Syntymävuosi | Annetaan aina JSON-kokonaislukuna väliltä 1900–2100 (rajat mukaan lukien). Merkkijono (myös `"1978"`), desimaaliluku (myös `1978.0`) ja totuusarvo ovat virheellisiä. Tyhjä merkkijono `""` ja pelkistä välilyönneistä koostuva merkkijono tulkitaan puuttuvaksi arvoksi. |
| Paikkakunta | Vapaa teksti, 1–50 merkkiä trimmauksen jälkeen. Kaikki merkit sallitaan, myös numerot ja välilyönnit. |

### 3.1 Validointivirheiden viestit (englanniksi)

`<Field>` = `First name`, `Last name`, `Birth year` tai `City`.

| Tilanne | Viesti |
|---|---|
| Arvo puuttuu, on `null`, on tyhjä tai koostuu pelkistä välilyönneistä (myös syntymävuosi `""` tai `"   "`) | `<Field> is required.` |
| Nimi on yli 30 merkkiä | `<Field> must be at most 30 characters.` |
| Nimessä on kiellettyjä merkkejä, ei yhtään kirjainta tai nimi ei ole merkkijono | `<Field> may only contain letters and hyphens.` |
| Syntymävuosi ei ole kokonaisluku (myös `"1978"` ja `1978.0`) tai on välin ulkopuolella | `Birth year must be an integer between 1900 and 2100.` |
| Paikkakunta on yli 50 merkkiä | `City must be at most 50 characters.` |

---

## 4. Haun säännöt

Haku tehdään backendissä (endpoint: [api-conventions.md](api-conventions.md#42-henkilöiden-haku)).

- Hakukentät ovat asiakasnumero, etunimi, sukunimi, syntymävuosi ja paikkakunta.
- Hakuarvot trimmataan. Tyhjä tai pelkistä välilyönneistä koostuva hakuarvo tulkitaan antamattomaksi.
- **Tarkka osuma:** tekstikenttien vertailu ei riipu kirjainkoosta (`virtanen` = `Virtanen`), mutta osittainen osuma ei riitä (`Virt` ei löydä Virtasta).
- Syntymävuosi on tarkka osuma yhteen vuoteen (esim. 1978). Välihakua (1978–1990) ei tueta.
- Asiakasnumero on tarkka osuma.
- Useat hakuehdot yhdistetään ehdolla **JA**.
- **Tyhjä haku ei palauta tuloksia.**
- Haku palauttaa kaikki osumat (enintään 1000). Sivutus tehdään UI:ssa (ks. 5.4).

---

## 5. Käyttöliittymä

- UI:n tekstit (otsikot, kenttien nimet, painikkeet ja ohjeet) ovat **suomeksi**.
- **Virheilmoitukset ovat englanniksi.** Tämä koskee sekä backendin että UI:n omia virheilmoituksia.
- Onnistumis- ja infoviestit ovat suomeksi.
- Sovellus on yhden sivun näkymä.
- Jokaisella UI-komponentilla on id [testing-standards.md](testing-standards.md):n mukaisesti.

### 5.1 Näkymän rakenne

1. Hakulomake
2. "Lisää henkilö" -painike
3. Globaali virheilmoitusalue ja viestialue
4. Tulostaulukko, jossa on suodatus, lajittelu ja sivutus
5. Lisäys- ja muokkausdialogi (modaali)
6. Poiston vahvistusdialogi (modaali)

### 5.2 Henkilön lisäys

- "Lisää henkilö" avaa lomakedialogin, jossa on kentät Etunimi, Sukunimi, Syntymävuosi ja Paikkakunta. Kaikki ovat pakollisia.
- UI validoi kentät ennen lähetystä luvun 3 säännöillä ja näyttää virheet kenttäkohtaisesti kentän alla.
- Jos backend palauttaa `422`, kunkin `fields`-rivin viesti näytetään vastaavan kentän alla.
- Onnistuneen lisäyksen jälkeen dialogi suljetaan, ja viestialueella näytetään generoitu asiakasnumero: **"Henkilö lisätty. Asiakasnumero: 10000001"**.
- Jos voimassa oleva haku on käynnissä, se ajetaan uudelleen. Uusi henkilö näkyy listalla vain, jos hän vastaa hakuehtoja.

### 5.3 Haku

- Hakukentät ovat Asiakasnumero, Etunimi, Sukunimi, Syntymävuosi ja Paikkakunta, sekä painikkeet **Hae** ja **Tyhjennä**.
- Haku noudattaa luvun 4 sääntöjä.
- **Lista on alussa tyhjä.**
- Jos Hae-painiketta painetaan niin, että kaikki kentät ovat tyhjiä tai sisältävät vain välilyöntejä, taulukkoa ei näytetä ja näytetään info **"Anna vähintään yksi hakuehto."** Backendiä ei tarvitse kutsua.
- Jos hakutuloksia ei ole, näytetään **"Ei hakutuloksia."**
- Tyhjennä-painike tyhjentää hakukentät, tulostaulukon ja voimassa olevan haun.
- Näkymässä näytetään vain viimeisimmän haun tulokset.

### 5.4 Tulostaulukko

- Sarakkeet: Asiakasnumero, Etunimi, Sukunimi, Syntymävuosi, Paikkakunta ja toiminnot (**Muokkaa**, **Poista**).
- **65 vuotta täyttäneet** (ks. 5.5.1) näytetään himmennettyinä, eikä heidän rivillään ole Muokkaa-painiketta. Poista-painike on käytössä normaalisti. Himmennys ei vaikuta suodatukseen, lajitteluun eikä sivutukseen.
- **Suodatus:** jokaisen sarakkeen otsikon alla on suodatinkenttä. Suodatus tehdään selaimessa kaikkiin hakutuloksiin, ei vain näkyvään sivuun. Se on kirjainkoosta riippumaton osittainen osuma ("sisältää"), ja useat suodattimet yhdistetään JA-ehdolla.
- **Lajittelu:** sarakkeen otsikkoa klikkaamalla lajitellaan nousevaan järjestykseen, uusi klikkaus vaihtaa laskevaan. Aktiivinen sarake ja suunta näytetään (esim. ▲/▼). Tekstit lajitellaan suomalaisen aakkosjärjestyksen mukaan (`localeCompare(..., "fi")`), ja syntymävuosi ja asiakasnumero numeerisesti. Oletusjärjestys on asiakasnumero nousevasti.
  - Oletusjärjestys ei ole käyttäjän valitsema lajittelu. **Ensimmäinen klikkaus asiakasnumerosarakkeeseen lajittelee nousevaan järjestykseen**, joten järjestys pysyy nousevana. Vasta seuraava klikkaus vaihtaa laskevaan.
- **Sivutus:** 20 riviä sivulla. Käytössä ovat painikkeet "Edellinen" ja "Seuraava" sekä sivuilmaisin "Sivu X / Y". Näkyvillä on myös tulosten määrä suodatuksen jälkeen: "1 tulos", muuten "N tulosta" (esim. "0 tulosta", "12 tulosta").
- Järjestys: ensin suodatus, sitten lajittelu, lopuksi sivutus. Suodattimen tai lajittelun muutos palauttaa ensimmäiselle sivulle.

### 5.5 Muokkaus

- Muokkaa-painike avaa lomakedialogin, jossa henkilön nykyiset tiedot on esitäytetty. Asiakasnumero näytetään vain luku -tietona.
- Kaikki kentät ovat pakollisia, ja validointi ja virheiden näyttö toimivat kuten lisäyksessä.
- Tallennuksen jälkeen dialogi suljetaan ja voimassa oleva haku ajetaan uudelleen.
- Peruuta sulkee dialogin tallentamatta.
- Samanaikaisten muutosten ristiriitoja ei tunnisteta: viimeisin tallennus voittaa.

#### 5.5.1 65 vuotta täyttäneiden tietoja ei voi muokata

- Henkilö on **65 vuotta täyttänyt**, kun `kuluva vuosi − syntymävuosi ≥ 65`. Kuluva vuosi otetaan järjestelmän kellosta: backendissä palvelimen ja UI:ssa selaimen. Esimerkiksi vuonna 2026 sääntö koskee henkilöitä, joiden syntymävuosi on 1961 tai aiempi.
- Sääntö perustuu **tallennettuun** syntymävuoteen. Nuoremman henkilön syntymävuoden voi siis muuttaa niin, että hän täyttää ehdon, mutta 65 vuotta täyttäneen tietoja ei voi muuttaa lainkaan.
- **UI:** rivi himmennetään, eikä rivillä ole Muokkaa-painiketta. Muokkausdialogia ei voi avata tällaiselle henkilölle.
- **Rajapinta:** muokkaus estetään myös backendissä (`api-conventions.md` 4.3). Jos UI saa päivityksestä vastauksen `403`, se näyttää backendin viestin globaalina virheenä (luku 5.8).
- Poisto, haku ja lisäys toimivat 65 vuotta täyttäneillä kuten muillakin.

### 5.6 Poisto

- Poista-painike avaa vahvistusdialogin, jossa on teksti **"Haluatko varmasti poistaa?"** sekä poistettavan henkilön nimi ja asiakasnumero.
- Painikkeet ovat **Poista** (vahvista) ja **Peruuta**. Dialogi toteutetaan sovelluksen omana komponenttina, ei selaimen `window.confirm`-ikkunana, jotta Robot Framework voi käsitellä sitä id:llä.
- Poisto poistaa henkilön kaikkine tietoineen pysyvästi.
- Onnistuneen poiston jälkeen voimassa oleva haku ajetaan uudelleen.

### 5.7 Listan päivittyminen

Lista päivitetään aina, kun käyttäjä itse lisää, muokkaa tai poistaa henkilön: voimassa oleva haku ajetaan uudelleen samoilla ehdoilla. Taulukon suodattimet ja lajittelu säilyvät. Jos nykyinen sivu ei enää ole olemassa, siirrytään viimeiselle sivulle.

Muiden käyttäjien tekemät muutokset eivät päivity reaaliaikaisesti.

### 5.8 Virhetilanteet

Kaikki virheilmoitukset ovat englanniksi.

| Tilanne | Tunnistus | Näyttö |
|---|---|---|
| Kenttävalidointi (UI tai backendin `422`) | – | Kenttäkohtaisesti kentän alla (luvun 3.1 viestit) |
| Henkilö poistettu (`404` muokkauksessa tai poistossa) | HTTP 404 | Globaali virhe: backendin `message`. Dialogi suljetaan ja haku ajetaan uudelleen. |
| Muokkaus estetty (`403`, henkilö täyttänyt 65, ks. 5.5.1) | HTTP 403 | Globaali virhe: backendin `message`. Dialogi suljetaan ja haku ajetaan uudelleen. |
| Virheellinen haku (`400`) | HTTP 400 | Globaali virhe: pelkkä backendin `message` (esim. `Invalid search parameter.`) ilman kenttätietoja |
| Verkkoyhteys katki | `fetch` epäonnistuu ja `navigator.onLine === false` | `No network connection. Check your connection and try again.` |
| Backend ei vastaa tai on alhaalla | `fetch` epäonnistuu verkon ollessa päällä, tai HTTP 502/503/504 | `The service is currently unavailable. Please try again later.` |
| Tuntematon virhe | HTTP 500 tai muu odottamaton vastaus | `An unexpected error occurred. Please try again.` |

- Globaali virheilmoitus näkyy, kunnes käyttäjä sulkee sen tai seuraava toiminto onnistuu.
- Kun lomakedialogin tallennus epäonnistuu verkko- tai palvelinvirheeseen, dialogi pysyy auki ja syötetyt tiedot säilyvät.

---

## 6. Tietoturva

- Sovelluksessa ei ole kirjautumista eikä rooleja: kaikki käyttäjät voivat tehdä kaikkea.
- Audit-lokia ei kirjata.
- Poisto on pysyvä.
- **Tiedossa oleva riski:** kuka tahansa, joka pääsee sovellukseen verkon kautta, voi lukea ja poistaa kaikki henkilötiedot. Sovellusta saa ajaa vain suljetussa ympäristössä (localhost tai sisäverkko). Riski kirjataan README:hen.
- Henkilötietoja ei kirjoiteta sovelluslokeihin.

---

## 7. Ei-toiminnalliset vaatimukset

| Aihe | Vaatimus |
|---|---|
| UI-teknologia | React (Vite, TypeScript) |
| Kielet | UI suomeksi, virheilmoitukset englanniksi |
| Saavutettavuus | WCAG-vaatimuksia ei ole |
| Tietomäärä | Enintään 1000 henkilöä |
| Suorituskyky | Ei kriittisiä vaatimuksia |
| Testaus | Ks. [testing-standards.md](testing-standards.md) |
| Kehitysympäristö | Viten dev-palvelin välittää `/api`-pyynnöt backendille (proxy), joten CORS-asetuksia ei tarvita kehityksessä |
| Tietokanta | Skeema luodaan Alembic-migraatiolla |
| Dokumentaatio | README: käynnistysohjeet (backend, frontend, tietokanta), id-nimeämiskäytäntö ja tietoturvariski |

---

## 8. Rajattu pois

- Kirjautuminen, käyttäjähallinta ja roolit
- Audit-loki
- Samanaikaisten muutosten ristiriitojen tunnistus (viimeisin tallennus voittaa)
- Reaaliaikainen päivitys muiden käyttäjien muutoksista
- Osittainen osuma ja välihaku backend-haussa
- Backend-sivutus
- WCAG-saavutettavuus
- Unit-testit
- Monikielisyys (kielivalinta)

---

## 9. Hyväksymiskriteerit (tiivistelmä)

1. Henkilön lisäys onnistuu kelvollisilla tiedoilla, ja UI näyttää generoidun 8-numeroisen asiakasnumeron.
2. Virheellinen tai puuttuva kenttä estää tallennuksen, ja kenttäkohtainen englanninkielinen virhe näytetään sekä UI-validoinnissa että backendin 422-vastauksessa. Backendin virhevastaus kertoo kentän ja virheellisen arvon.
3. Haku tekee tarkan, kirjainkoosta riippumattoman osuman ja yhdistää ehdot JA-ehdolla. Tyhjä haku ei näytä tuloksia, ja lista on alussa tyhjä.
4. Taulukossa on sivutus (20 riviä sivulla), sarakekohtainen suodatus ja lajittelu, ja ne toimivat kaikkiin hakutuloksiin.
5. Muokkaus korvaa kaikki neljä kenttää, eikä yksikään saa jäädä tyhjäksi.
6. Poisto kysyy "Haluatko varmasti poistaa?" ja poistaa henkilön pysyvästi.
7. Lista päivittyy jokaisen lisäyksen, muokkauksen ja poiston jälkeen.
8. Jo poistetun henkilön muokkaus tai poisto antaa selkeän 404-viestin, ei yleistä virhettä.
9. Verkkokatko, palvelin alhaalla ja tuntematon virhe näytetään omilla englanninkielisillä viesteillään.
10. Kaikilla [testing-standards.md](testing-standards.md):ssä luetelluilla elementeillä on määritelty id.
