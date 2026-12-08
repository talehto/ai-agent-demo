# Käyttöohje

Asiakasrekisterillä lisäät, haet, muokkaat ja poistat henkilöiden tietoja. Sovellus toimii selaimessa yhdellä sivulla. Jokaisella henkilöllä on järjestelmän antama kahdeksannumeroinen **asiakasnumero**, jota ei voi muuttaa.

Huomio: sovelluksessa ei ole kirjautumista. Kaikki käyttäjät voivat lukea, muuttaa ja poistaa kaikkia tietoja.

## Haku

Lista on aluksi tyhjä. Henkilöt näkyvät vasta haun jälkeen.

1. Täytä yksi tai useampi hakukenttä: Asiakasnumero, Etunimi, Sukunimi, Syntymävuosi tai Paikkakunta.
2. Paina **Hae** (tai Enter).

Haun säännöt:

- Haku vaatii **tarkan osuman**: `Virt` ei löydä henkilöä Virtanen. Isoilla ja pienillä kirjaimilla ei ole väliä (`virtanen` löytää henkilön Virtanen).
- Syntymävuosi on yksi vuosi, esimerkiksi 1978. Vuosiväliä ei voi hakea.
- Useat ehdot yhdistetään: henkilön täytyy täyttää kaikki annetut ehdot.
- Alussa ja lopussa olevat välilyönnit ohitetaan.
- Jos kaikki kentät ovat tyhjiä, näkyviin tulee teksti "Anna vähintään yksi hakuehto." eikä hakua tehdä.
- Jos osumia ei ole, näkyviin tulee "Ei hakutuloksia."
- Haku palauttaa enintään 1000 henkilöä.

**Tyhjennä** tyhjentää hakukentät ja tulostaulukon. Näkymässä on aina vain viimeisimmän haun tulokset.

## Tulostaulukko

Taulukossa on sarakkeet Asiakasnumero, Etunimi, Sukunimi, Syntymävuosi ja Paikkakunta sekä painikkeet **Muokkaa** ja **Poista**. Jos henkilö täyttää tai on täyttänyt 65 vuotta, hänen rivinsä on himmennetty eikä rivillä ole **Muokkaa**-painiketta (ks. kohta Muokkaus).

- **Suodatus:** kirjoita sarakkeen otsikon alla olevaan kenttään. Taulukossa näkyvät vain rivit, joissa sarake sisältää kirjoittamasi tekstin (osittainen osuma, kirjainkoolla ei ole väliä). Suodatus koskee kaikkia hakutuloksia, ei vain näkyvää sivua. Usea suodatin toimii yhdessä.
- **Lajittelu:** napsauta sarakkeen otsikkoa. Ensimmäinen napsautus lajittelee nousevaan järjestykseen (▲), seuraava laskevaan (▼). Tekstit lajitellaan suomalaisen aakkosjärjestyksen mukaan ja luvut suuruusjärjestykseen. Alussa lista on asiakasnumeron mukaan nousevasti.
- **Sivutus:** sivulla on 20 riviä. Käytä painikkeita **Edellinen** ja **Seuraava**. Sivu näkyy muodossa "Sivu 1 / 3". Suodatetun tulosjoukon koko näkyy tekstinä "1 tulos" tai "N tulosta".

Suodattimen tai lajittelun muuttaminen palauttaa ensimmäiselle sivulle.

## Henkilön lisäys

1. Paina **Lisää henkilö**.
2. Täytä Etunimi, Sukunimi, Syntymävuosi ja Paikkakunta. Kaikki kentät ovat pakollisia.
3. Paina **Tallenna**. **Peruuta** sulkee lomakkeen tallentamatta.

Onnistuessa lomake sulkeutuu ja näkyviin tulee viesti "Henkilö lisätty. Asiakasnumero: ...". Jos hakusi on voimassa, se ajetaan uudelleen, ja uusi henkilö näkyy listassa vain, jos hän täyttää hakuehdot.

Kenttien säännöt:

| Kenttä | Sääntö |
|---|---|
| Etunimi, Sukunimi | 1-30 merkkiä. Vain kirjaimet ja väliviiva (`-`), välilyönnit, numerot ja heittomerkit eivät kelpaa. |
| Syntymävuosi | Kokonaisluku 1900-2100. |
| Paikkakunta | 1-50 merkkiä, mitä tahansa merkkejä. |

Alussa ja lopussa olevat välilyönnit poistetaan ennen tarkistusta. Samoilla tiedoilla voi olla useita henkilöitä, ja heidät erottaa asiakasnumero.

## Muokkaus

1. Paina rivin **Muokkaa**-painiketta. Lomakkeessa ovat henkilön nykyiset tiedot, ja asiakasnumero näkyy vain luettavana.
2. Muuta tietoja. Samat säännöt ja pakollisuus pätevät kuin lisäyksessä.
3. Paina **Tallenna**. Lista päivittyy, ja suodattimet ja lajittelu säilyvät. Jos henkilö ei enää täytä hakuehtoja, hän poistuu listasta.

Jos kaksi käyttäjää muokkaa samaa henkilöä, viimeisin tallennus jää voimaan.

**65 vuotta täyttäneiden tietoja ei voi muokata.** Henkilö on 65-vuotias, kun kuluva vuosi vähennettynä syntymävuodella on vähintään 65. Tällaisen henkilön rivi on taulukossa himmennetty, eikä rivillä ole Muokkaa-painiketta. Rivin **Poista**-painike toimii normaalisti. Jos henkilö ehtii täyttää 65 vuotta muokkausikkunan ollessa auki, tallennus epäonnistuu virheilmoitukseen (ks. alla), ikkuna sulkeutuu ja haku ajetaan uudelleen. Tiedot eivät muutu. Sääntö perustuu tallennettuun syntymävuoteen, joten jos nuoremman henkilön syntymävuoden muuttaa niin, että hän täyttää 65, hänen tietojaan ei voi tallennuksen jälkeen enää muokata.

## Poisto

1. Paina rivin **Poista**-painiketta.
2. Vahvistusikkuna kysyy "Haluatko varmasti poistaa?" ja näyttää henkilön nimen ja asiakasnumeron.
3. Paina **Poista** vahvistaaksesi tai **Peruuta**.

**Poisto on pysyvä**, eikä sitä voi perua. Poistetun henkilön asiakasnumeroa ei anneta uudelle henkilölle.

## Virheilmoitukset

Virheilmoitukset ovat englanniksi. Lomakkeen kenttävirheet näkyvät kentän alla, muut virheet sivun yläosan ilmoitusalueella. Ilmoitus pysyy näkyvissä, kunnes suljet sen (×) tai seuraava toiminto onnistuu.

| Ilmoitus | Merkitys ja mitä tehdä |
|---|---|
| `<Kenttä> is required.` | Kenttä on tyhjä. Täytä se. |
| `First name may only contain letters and hyphens.` (myös Last name) | Nimessä on sallimattomia merkkejä. Käytä vain kirjaimia ja väliviivaa. |
| `... must be at most 30 characters.` / `City must be at most 50 characters.` | Teksti on liian pitkä. Lyhennä sitä. |
| `Birth year must be an integer between 1900 and 2100.` | Syntymävuosi ei ole kokonaisluku tai on välin ulkopuolella. |
| `Invalid search parameter.` | Hakukentän arvo on virheellinen, esim. syntymävuosi ei ole kokonaisluku. Korjaa hakuehto. |
| `Customer <numero> was not found. It may have been deleted by another user.` | Toinen käyttäjä on poistanut henkilön. Lomake tai vahvistusikkuna sulkeutuu ja haku ajetaan uudelleen. |
| `Customer <numero> cannot be edited because the person is 65 years or older.` | Henkilö on täyttänyt 65 vuotta, joten hänen tietojaan ei voi muokata. Lomake sulkeutuu ja haku ajetaan uudelleen. Tietoja ei muutettu. |
| `No network connection. Check your connection and try again.` | Selaimesi on offline-tilassa. Tarkista verkkoyhteys ja yritä uudelleen. Lomake pysyy auki ja tiedot säilyvät. |
| `The service is currently unavailable. Please try again later.` | Palvelin ei vastaa tai on alhaalla. Yritä myöhemmin uudelleen. Lomake pysyy auki ja tiedot säilyvät. |
| `An unexpected error occurred. Please try again.` | Odottamaton virhe. Yritä uudelleen, ja jos virhe toistuu, ota yhteyttä ylläpitoon. |

Muiden käyttäjien tekemät muutokset eivät päivity listaan itsestään. Paina **Hae** uudelleen, kun haluat nähdä ajantasaiset tiedot.
