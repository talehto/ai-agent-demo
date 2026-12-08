# Jäljitettävyysmatriisi

Matriisi kertoo, mitkä testit kattavat minkä speksin kohdan ja mikä niiden tila on uusimmassa testiajossa.

**Testiajo, johon tilat perustuvat:** `test-results/{api,ui,combined}/output.xml`, ajettu 2026-12-08 klo 13:17-13:22 (API 13:17:10-13:17:17, UI 13:17:20-13:22:07). Ajon `summary.txt` kirjaa commitiksi `3dbdd13` ja työhakemiston commitoimattomat muutokset: ne ovat tehtävän "65 vuotta täyttäneiden tietoja ei voi muokata" koodi (`app/age_rule.py`, `frontend/src/ageRule.ts` ym.) ja testit, joita ei ollut vielä commitoitu ajon aikaan. Testattu koodi on siis tämän tehtävän commit, ei `3dbdd13` sellaisenaan. Tulos: API 169/169, UI 103/103, yhteensä 272/272 läpi, 0 hylättyä.

**Miten matriisi on muodostettu:** koneellisesti. Skripti luki kaikkien `.robot`-tiedostojen testit (`tests/api/`, `tests/ui/`), poimi kunkin testin `[Documentation]`-kentän speksiviittaukset (esim. `requirements.md 5.4`) ja tagit, ja haki testin tilan `output.xml`:stä. Matriisi on vain niin tarkka kuin testien viittaukset: kohta näkyy katettuna vain, jos jokin testi viittaa siihen nimenomaisesti. Skripti ei ole repossa.

Sarakkeiden arvo `12/14 (tiedosto n, ...)` tarkoittaa läpi menneitä testejä ja kaikkia testejä, sekä niiden jakautumista `.robot`-tiedostoihin. Yksi testi voi viitata useaan kohtaan, joten rivien summa on suurempi kuin testien kokonaismäärä (272).

## Yhteenveto

| | API | UI | Yhteensä |
|---|---|---|---|
| Testejä | 169 | 103 | 272 |
| Läpi | 169 | 103 | 272 |
| Hylätty | 0 | 0 | 0 |

## Tietoisesti testaamatta jätetyt kohdat

| Kohta | Syy |
|---|---|
| HTTP 500 / `INTERNAL_ERROR` (`api-conventions.md` 3 ja 5, `requirements.md` 5.8 "Tuntematon virhe" HTTP 500:n osalta) | Rajattu testauksen ulkopuolelle: `testing-standards.md` 4.3 ja 5.3. Sitä ei testata eikä raportoida testaamattomana. UI:n tuntemattoman virheen viesti testataan reitityksellä tuotetulla muulla odottamattomalla vastauksella (`tests/ui/errors.robot`, testi `Unexpected Response Shows Unknown Error`). |
| Henkilötietojen pitäminen poissa lokeista (`requirements.md` 6, `api-conventions.md` 1) | Lokien sisältöä ei voi testata rajapinnan kautta (`testing-standards.md` 4.3). Toteutus (`hide_parameters`, uvicornin pääsylokin suodatin) on katselmoitu, ei testattu. |
| Ei kirjautumista, ei rooleja, ei audit-lokia, tietoturvariski (`requirements.md` 6) | Ominaisuuden puute, ei testattavaa toimintoa. Riski on kirjattu README:hen. |
| Näkymän rakenne (`requirements.md` 5.1) ja ei-toiminnalliset vaatimukset (`requirements.md` 7) | Ei omia testejä. Rakenne tulee katetuksi epäsuorasti, koska kaikki UI-testit käyttävät näkymän elementtejä. Vite-proxy on käytössä kaikissa UI-testeissä. |
| Elementtien id:t `testing-standards.md` 3.2 ja 3.5, sekä hyväksymiskriteeri 10 | Testikohtaisissa viittauksissa ei ole näitä kohtia, mutta suitejen dokumentaatio viittaa niihin: 3.2 (`create_person.robot`, `errors.robot`, `search.robot`), 3.5 (`delete_person.robot`). Tila: suitetason viittaus, epäsuora kattavuus. Kohta 3.3 (tulostaulukko, mukana `data-editable` ja Muokkaa-painikkeen puuttuminen) on nyt katettu myös testikohtaisesti. Kaikki UI-testit paikantavat elementit pelkällä id:llä (`testing-standards.md` 5.3), joten id:iden puuttuminen epäonnistuisi testeissä. Kattavuus on siis epäsuora. |
| `testing-standards.md` 4.3 | Testien omia sisältösääntöjä (tagit, dokumentaatio), ei sovelluksen toiminnallisuutta. Ei testattava. |
| Samanaikaisten muutosten ristiriidat, reaaliaikainen päivitys, audit-loki, backend-sivutus, osittainen haku, WCAG, monikielisyys (`requirements.md` 8) | Rajattu pois sovelluksesta, joten ei testejä. |

## Matriisi speksin kohdittain

Kohdat on lueteltu vain, jos speksissä on testattava sisältö. Rivin tila `EI TESTEJÄ` tarkoittaa, ettei yksikään testi viittaa kohtaan nimenomaisesti. Selitykset ovat yllä.

### api-conventions.md

| Kohta | Aihe | API-testit (läpi/yht., tiedostot) | UI-testit (läpi/yht., tiedostot) | Tila |
|---|---|---|---|---|
| 1 | Yleiset käytännöt | 7/7 (create_person.robot 3, search_persons.robot 1, update_person.robot 3) | – | PASS |
| 2 | Henkilöresurssi | 3/3 (create_person.robot 2, search_persons.robot 1) | – | PASS |
| 3 | Statuskoodit | 20/20 (create_person.robot 2, delete_person.robot 5, errors.robot 3, search_persons.robot 3, update_person.robot 7) | 1/1 (errors.robot 1) | PASS |
| 4.1 | Henkilön lisäys (POST) | 9/9 (create_person.robot 9) | – | PASS |
| 4.2 | Henkilöiden haku (GET) | 30/30 (create_person.robot 2, errors.robot 1, search_persons.robot 27) | 1/1 (errors.robot 1) | PASS |
| 4.3 | Henkilön päivitys (PUT) | 49/49 (delete_person.robot 1, update_person.robot 48) | 1/1 (errors.robot 1) | PASS |
| 4.4 | Henkilön poisto (DELETE) | 7/7 (delete_person.robot 7) | – | PASS |
| 5 | Virhevastaukset | 61/61 (create_person.robot 26, delete_person.robot 4, errors.robot 7, search_persons.robot 4, update_person.robot 20) | 2/2 (errors.robot 2) | PASS |

### requirements.md

| Kohta | Aihe | API-testit (läpi/yht., tiedostot) | UI-testit (läpi/yht., tiedostot) | Tila |
|---|---|---|---|---|
| 2.1 | Henkilön tietomalli | 1/1 (create_person.robot 1) | – | PASS |
| 2.2 | Asiakasnumero | 4/4 (create_person.robot 2, delete_person.robot 1, update_person.robot 1) | 1/1 (create_person.robot 1) | PASS |
| 2.3 | Kaksoiskappaleet | 1/1 (create_person.robot 1) | 1/1 (create_person.robot 1) | PASS |
| 3 | Kenttien validointi | 50/50 (create_person.robot 41, update_person.robot 9) | 19/19 (create_person.robot 1, edit_person.robot 1, validation.robot 17) | PASS |
| 3.1 | Validointivirheiden viestit | 52/52 (create_person.robot 39, update_person.robot 13) | 13/13 (edit_person.robot 2, validation.robot 11) | PASS |
| 4 | Haun säännöt | 20/20 (search_persons.robot 20) | 9/9 (search.robot 9) | PASS |
| 5 | UI yleisesti | – | 1/1 (search.robot 1) | PASS |
| 5.1 | Näkymän rakenne | – | – | EI TESTEJÄ |
| 5.2 | Henkilön lisäys | – | 14/14 (create_person.robot 7, search.robot 2, validation.robot 5) | PASS |
| 5.3 | Haku (UI) | – | 12/12 (create_person.robot 1, delete_person.robot 1, search.robot 10) | PASS |
| 5.4 | Tulostaulukko | – | 24/24 (delete_person.robot 1, results_table.robot 22, search.robot 1) | PASS |
| 5.5 | Muokkaus | – | 11/11 (create_person.robot 1, edit_person.robot 9, validation.robot 1) | PASS |
| 5.5.1 | 65 vuotta täyttäneiden tietoja ei voi muokata | 8/8 (create_person.robot 1, delete_person.robot 2, update_person.robot 5) | 9/9 (delete_person.robot 1, edit_person.robot 2, errors.robot 1, results_table.robot 5) | PASS |
| 5.6 | Poisto | – | 5/5 (delete_person.robot 5) | PASS |
| 5.7 | Listan päivittyminen | – | 8/8 (create_person.robot 3, delete_person.robot 3, edit_person.robot 2) | PASS |
| 5.8 | Virhetilanteet | – | 17/17 (errors.robot 15, validation.robot 2) | PASS |
| 6 | Tietoturva | – | – | EI TESTEJÄ |
| 7 | Ei-toiminnalliset vaatimukset | – | – | EI TESTEJÄ |

### testing-standards.md

| Kohta | Aihe | API-testit (läpi/yht., tiedostot) | UI-testit (läpi/yht., tiedostot) | Tila |
|---|---|---|---|---|
| 2 | Id-käytännöt | – | 1/1 (validation.robot 1) | PASS |
| 3.1 | Id:t: haku | – | 1/1 (search.robot 1) | PASS |
| 3.2 | Id:t: viestit | – | – | EI TESTEJÄ |
| 3.3 | Id:t: tulostaulukko | – | 3/3 (results_table.robot 3) | PASS |
| 3.4 | Id:t: lisäys- ja muokkausdialogi | – | 2/2 (create_person.robot 1, edit_person.robot 1) | PASS |
| 3.5 | Id:t: poiston vahvistus | – | – | EI TESTEJÄ |
| 4.3 | API-testien sisältö | – | – | EI TESTEJÄ |
| 4.4 | Testidata | 2/2 (create_person.robot 1, search_persons.robot 1) | – | PASS |
| 5.3 | UI-testien sisältö | – | 3/3 (create_person.robot 1, results_table.robot 1, validation.robot 1) | PASS |

### requirements.md luku 9: hyväksymiskriteerit

Kriteerit on luettu testien `[Documentation]`-kentän maininnoista ("kohta N", "kohdat N ja M").

| Kriteeri | Aihe | UI-testejä | Tila |
|---|---|---|---|
| 1 | Lisäys ja 8-numeroinen asiakasnumero | 1 | PASS |
| 2 | Virheellinen kenttä estää tallennuksen, kenttäkohtainen englanninkielinen virhe | 3 | PASS |
| 3 | Tarkka haku, JA-ehto, tyhjä haku, lista alussa tyhjä | 3 | PASS |
| 4 | Sivutus, suodatus ja lajittelu kaikkiin tuloksiin | 2 | PASS |
| 5 | Muokkaus korvaa kaikki neljä kenttää | 3 | PASS |
| 6 | Poiston vahvistus ja pysyvä poisto | 2 | PASS |
| 7 | Lista päivittyy lisäyksen, muokkauksen ja poiston jälkeen | 4 | PASS |
| 8 | Poistetun henkilön muokkaus/poisto antaa 404-viestin | 2 | PASS |
| 9 | Verkkokatko, palvelin alhaalla ja tuntematon virhe omilla viesteillään | 3 | PASS |
| 10 | Kaikilla speksin elementeillä on id | 0 | ei suoraa mainintaa |

## Liite: kaikki testit

### API-testit


**create_person.robot**

| Testi | Speksiviittaukset | Tagit | Tila |
|---|---|---|---|
| Create Valid Person Returns 201 And Created Person | api 2, api 4.1, req 2.1, req 2.2 | create, positive | PASS |
| Created Person Is Persisted | api 4.1, api 4.2 | create, positive | PASS |
| Customer Numbers Are Unique And Sequential | req 2.2, ts 4.4 | create, positive | PASS |
| Duplicate Persons Are Allowed | req 2.3 | create, positive | PASS |
| Text Values Are Trimmed On Create | api 1, api 4.1, req 3 | create, positive | PASS |
| Customer Number In Body Is Ignored On Create | api 1, api 2 | create, positive | PASS |
| Unknown Fields Are Ignored On Create | api 1 | create, positive | PASS |
| Names With 30 Characters Are Accepted | req 3 | create, positive | PASS |
| Names With 1 Character Are Accepted | req 3 | create, positive | PASS |
| Name Length Is Checked After Trimming | req 3 | create, positive | PASS |
| Names With Unicode Letters And Hyphens Are Accepted | req 3 | create, positive | PASS |
| Birth Year Lower Bound 1900 Is Accepted | req 3 | create, positive | PASS |
| Person Aged 65 Can Be Created And Found | api 4.1, api 4.2, req 5.5.1 | create, positive, search | PASS |
| Birth Year Upper Bound 2100 Is Accepted | req 3 | create, positive | PASS |
| City With 50 Characters Is Accepted | req 3 | create, positive | PASS |
| City With 1 Character Is Accepted | req 3 | create, positive | PASS |
| City Allows Any Characters | req 3 | create, positive | PASS |
| First Name Missing Returns 422 | api 4.1, api 5, req 3.1 | create, negative | PASS |
| First Name Null Returns 422 | api 5, req 3.1 | create, negative | PASS |
| First Name Empty Returns 422 | req 3, req 3.1 | create, negative | PASS |
| First Name Whitespace Only Returns 422 | api 5, req 3, req 3.1 | create, negative | PASS |
| First Name Error Value Is Trimmed | api 5 | create, negative | PASS |
| First Name With 31 Characters Returns 422 | req 3, req 3.1 | create, negative | PASS |
| First Name With Digit Returns 422 | api 5, req 3, req 3.1 | create, negative | PASS |
| First Name With Inner Space Returns 422 | req 3, req 3.1 | create, negative | PASS |
| First Name With Apostrophe Returns 422 | req 3, req 3.1 | create, negative | PASS |
| First Name With Special Character Returns 422 | req 3, req 3.1 | create, negative | PASS |
| First Name With Only Hyphens Returns 422 | req 3, req 3.1 | create, negative | PASS |
| First Name As Number Returns 422 | api 5, req 3, req 3.1 | create, negative | PASS |
| Last Name Missing Returns 422 | api 4.1, api 5, req 3.1 | create, negative | PASS |
| Last Name Null Returns 422 | api 5, req 3.1 | create, negative | PASS |
| Last Name Empty Returns 422 | req 3, req 3.1 | create, negative | PASS |
| Last Name Whitespace Only Returns 422 | api 5, req 3, req 3.1 | create, negative | PASS |
| Last Name With 31 Characters Returns 422 | req 3, req 3.1 | create, negative | PASS |
| Last Name With Digit Returns 422 | req 3, req 3.1 | create, negative | PASS |
| Last Name With Inner Space Returns 422 | req 3, req 3.1 | create, negative | PASS |
| Last Name With Special Character Returns 422 | req 3, req 3.1 | create, negative | PASS |
| Last Name As Number Returns 422 | api 5, req 3, req 3.1 | create, negative | PASS |
| Last Name With Apostrophe Returns 422 | req 3, req 3.1 | create, negative | PASS |
| Last Name With Only Hyphen Returns 422 | req 3, req 3.1 | create, negative | PASS |
| Birth Year Missing Returns 422 | api 5, req 3.1 | create, negative | PASS |
| Birth Year Null Returns 422 | api 5, req 3.1 | create, negative | PASS |
| Birth Year 1899 Returns 422 | req 3, req 3.1 | create, negative | PASS |
| Birth Year 2101 Returns 422 | req 3, req 3.1 | create, negative | PASS |
| Birth Year 1850 Returns 422 With Integer Value | api 5 | create, negative | PASS |
| Birth Year Decimal Returns 422 | req 3, req 3.1 | create, negative | PASS |
| Birth Year Text Returns 422 | req 3, req 3.1 | create, negative | PASS |
| Birth Year Numeric String Returns 422 | api 5, req 3, req 3.1 | create, negative | PASS |
| Birth Year Integral Float Returns 422 | api 5, req 3, req 3.1 | create, negative | PASS |
| Birth Year Empty String Returns 422 | req 3, req 3.1 | create, negative | PASS |
| Birth Year Whitespace Only String Returns 422 | api 5, req 3, req 3.1 | create, negative | PASS |
| Birth Year Boolean Returns 422 | req 3, req 3.1 | create, negative | PASS |
| City Missing Returns 422 | api 5, req 3.1 | create, negative | PASS |
| City Null Returns 422 | api 5, req 3.1 | create, negative | PASS |
| City Empty Returns 422 | req 3, req 3.1 | create, negative | PASS |
| City Whitespace Only Returns 422 | api 5, req 3, req 3.1 | create, negative | PASS |
| City Error Value Is Trimmed | api 5, req 3 | create, negative | PASS |
| City With 51 Characters Returns 422 | req 3, req 3.1 | create, negative | PASS |
| All Fields Invalid Returns Every Field Error | api 5 | create, negative | PASS |
| Empty Object Returns All Required Errors | api 4.1, api 5, req 3.1 | create, negative | PASS |
| Validation Error Does Not Create Person | api 4.1 | create, negative | PASS |
| Invalid Json Body Returns 400 | api 3, api 5 | create, negative | PASS |
| Empty Body Returns 400 | api 3, api 5 | create, negative | PASS |
| Array Body Returns 400 | api 5 | create, negative | PASS |
| Deeply Nested Json Body Returns 400 | api 4.1, api 5 | create, negative | PASS |

**delete_person.robot**

| Testi | Speksiviittaukset | Tagit | Tila |
|---|---|---|---|
| Delete Existing Person Returns 204 Without Body | api 3, api 4.4 | delete, positive | PASS |
| Deleted Person Is Removed Permanently | api 4.4 | delete, positive | PASS |
| Delete Does Not Affect Other Persons | api 4.4 | delete, positive | PASS |
| Delete Person Aged 65 Returns 204 | api 4.4, req 5.5.1 | delete, positive | PASS |
| Delete Person Aged Over 65 Returns 204 | api 4.4, req 5.5.1 | delete, positive | PASS |
| Deleted Customer Number Is Not Reused | req 2.2 | delete, positive | PASS |
| Delete Already Deleted Person Returns 404 | api 3, api 4.4, api 5 | delete, negative | PASS |
| Update After Delete Returns 404 | api 4.3, api 4.4 | delete, negative | PASS |
| Delete With 7 Digit Customer Number Returns 404 | api 3, api 5 | delete, negative | PASS |
| Delete With 9 Digit Customer Number Returns 404 | api 3, api 5 | delete, negative | PASS |
| Delete With Non Numeric Customer Number Returns 404 | api 3, api 5 | delete, negative | PASS |

**errors.robot**

| Testi | Speksiviittaukset | Tagit | Tila |
|---|---|---|---|
| Validation Error Uses Unified Format On Create | api 5 | create, negative | PASS |
| Validation Error Uses Unified Format On Update | api 5 | negative, update | PASS |
| Invalid Request Body Uses Unified Format On Create | api 3, api 5 | create, negative | PASS |
| Invalid Request Body Uses Unified Format On Update | api 3, api 5 | negative, update | PASS |
| Invalid Search Parameter Uses Unified Format | api 3, api 4.2, api 5 | negative, search | PASS |
| Not Found Uses Unified Format On Update | api 5 | negative, update | PASS |
| Not Found Uses Unified Format On Delete | api 5 | delete, negative | PASS |

**search_persons.robot**

| Testi | Speksiviittaukset | Tagit | Tila |
|---|---|---|---|
| Search By First Name Returns Exact Matches Sorted By Customer Number | api 4.2, req 4 | positive, search | PASS |
| Search Result Contains Full Person Data | api 2, api 4.2 | positive, search | PASS |
| Search By Customer Number Is Exact Match | api 4.2, req 4 | positive, search | PASS |
| Search By Partial Customer Number Returns Empty List | api 4.2, req 4 | negative, search | PASS |
| Search By Non Numeric Customer Number Returns Empty List | api 4.2 | negative, search | PASS |
| Partial First Name Does Not Match | api 4.2, req 4 | negative, search | PASS |
| Partial Last Name Does Not Match | req 4 | negative, search | PASS |
| Search Is Case Insensitive Lowercase | api 4.2, req 4 | positive, search | PASS |
| Search Is Case Insensitive Uppercase | api 4.2, req 4 | positive, search | PASS |
| Search With Nordic Letters Uppercase | req 4 | positive, search | PASS |
| Search With Nordic Letters Lowercase | req 4 | positive, search | PASS |
| Nordic Letters Are Not Equal To Plain Letters | req 4 | negative, search | PASS |
| Search By City Is Case Insensitive Exact Match | api 4.2, req 4 | positive, search | PASS |
| Partial City Does Not Match | req 4 | negative, search | PASS |
| Search By First Name And Birth Year Uses AND | api 4.2, req 4 | positive, search | PASS |
| Search By Last Name And City Uses AND | api 4.2, req 4 | positive, search | PASS |
| Search With All Parameters | api 4.2 | positive, search | PASS |
| Search With Conflicting Conditions Returns Empty List | api 4.2 | negative, search | PASS |
| Birth Year Range Is Not Supported | api 4.2, req 4 | negative, search | PASS |
| Birth Year Out Of Range Returns Empty List | api 4.2, ts 4.4 | negative, search | PASS |
| Search Parameters Are Trimmed | api 1, api 4.2, req 4 | positive, search | PASS |
| Birth Year Parameter Is Trimmed | api 4.2 | positive, search | PASS |
| Whitespace Only Parameter Is Ignored | api 4.2, req 4 | positive, search | PASS |
| Empty Parameter Is Ignored | api 4.2 | positive, search | PASS |
| Empty Or Whitespace Birth Year Is Ignored | api 4.2 | positive, search | PASS |
| Search Without Parameters Returns Empty List | api 4.2, req 4 | positive, search | PASS |
| Search With Only Empty Parameters Returns Empty List | api 4.2, req 4 | positive, search | PASS |
| Search With Only Whitespace Parameters Returns Empty List | api 4.2, req 4 | positive, search | PASS |
| Non Integer Birth Year Returns 400 | api 3, api 4.2, api 5 | negative, search | PASS |
| Decimal Birth Year Returns 400 | api 3, api 4.2, api 5 | negative, search | PASS |
| Boolean Birth Year Returns 400 | api 3, api 4.2, api 5 | negative, search | PASS |
| Invalid Birth Year Parameter Value Is Trimmed | api 4.2, api 5 | negative, search | PASS |

**update_person.robot**

| Testi | Speksiviittaukset | Tagit | Tila |
|---|---|---|---|
| Update Replaces All Fields And Returns 200 | api 4.3 | positive, update | PASS |
| Update Is Persisted | api 4.3 | positive, update | PASS |
| Text Values Are Trimmed On Update | api 1, api 4.3, req 3 | positive, update | PASS |
| Customer Number In Body Is Ignored On Update | api 1, api 4.3, req 2.2 | positive, update | PASS |
| Unknown Fields Are Ignored On Update | api 1 | positive, update | PASS |
| Update With Unchanged Values Returns 200 | api 4.3 | positive, update | PASS |
| Last Update Wins | api 3, api 4.3 | positive, update | PASS |
| Update Accepts Boundary Values | api 4.3, req 3 | positive, update | PASS |
| Update Accepts Lower Bound Birth Year | api 4.3, req 3, req 5.5.1 | positive, update | PASS |
| Update Person Aged 65 Returns 403 And Does Not Change Person | api 3, api 4.3, api 5, req 5.5.1 | negative, update | PASS |
| Update Person Aged Over 65 Returns 403 | api 4.3, api 5, req 5.5.1 | negative, update | PASS |
| Update Person Aged 64 Returns 200 | api 4.3, req 5.5.1 | positive, update | PASS |
| Update Making Person 65 Is Allowed And Next Update Returns 403 | api 4.3, req 5.5.1 | positive, update | PASS |
| Update Deleted Person Aged 65 Returns 404 | api 4.3 | negative, update | PASS |
| Update Person Aged 65 With Invalid Json Returns 403 | api 4.3 | negative, update | PASS |
| Update Person Aged 65 With Array Body Returns 403 | api 4.3 | negative, update | PASS |
| Update Person Aged 65 With Invalid Fields Returns 403 | api 4.3 | negative, update | PASS |
| Update Person Aged 65 With Empty Object Returns 403 | api 4.3 | negative, update | PASS |
| Update Person Aged 64 With Invalid Json Returns 400 | api 4.3 | negative, update | PASS |
| Update Person Aged 64 With Array Body Returns 400 | api 4.3 | negative, update | PASS |
| Update Person Aged 64 With Invalid Field Returns 422 | api 4.3 | negative, update | PASS |
| Update Deleted Person Returns 404 | api 3, api 4.3, api 5 | negative, update | PASS |
| Update With 7 Digit Customer Number Returns 404 | api 3, api 5 | negative, update | PASS |
| Update With 9 Digit Customer Number Returns 404 | api 3, api 5 | negative, update | PASS |
| Update With Non Numeric Customer Number Returns 404 | api 3, api 5 | negative, update | PASS |
| Update Deleted Person With Invalid Body Returns 404 | api 4.3 | negative, update | PASS |
| Update Deleted Person With Empty Object Returns 404 | api 4.3 | negative, update | PASS |
| Update With 7 Digit Customer Number And Invalid Body Returns 404 | api 4.3 | negative, update | PASS |
| Update With Non Numeric Customer Number And Invalid Body Returns 404 | api 4.3 | negative, update | PASS |
| Update Deleted Person With Invalid Json Returns 404 | api 4.3, api 5 | negative, update | PASS |
| Update Deleted Person With Array Body Returns 404 | api 4.3, api 5 | negative, update | PASS |
| Update Deleted Person With Deeply Nested Json Body Returns 404 | api 4.3, api 5 | negative, update | PASS |
| Update With 7 Digit Customer Number And Invalid Json Returns 404 | api 4.3, api 5 | negative, update | PASS |
| Update With Missing Field Returns 422 | api 4.3, api 5, req 3.1 | negative, update | PASS |
| Update With Missing Birth Year Returns 422 | api 4.3, api 5, req 3.1 | negative, update | PASS |
| Update With Empty First Name Returns 422 | api 4.3 | negative, update | PASS |
| Update With Whitespace Last Name Returns 422 | api 4.3, api 5, req 3, req 3.1 | negative, update | PASS |
| Update Error Value Is Trimmed | api 4.3, api 5 | negative, update | PASS |
| Update With Numeric String Birth Year Returns 422 | api 4.3, req 3, req 3.1 | negative, update | PASS |
| Update With Integral Float Birth Year Returns 422 | api 4.3, req 3, req 3.1 | negative, update | PASS |
| Update With Empty String Birth Year Returns 422 | api 4.3, req 3, req 3.1 | negative, update | PASS |
| Update With Whitespace Only Birth Year Returns 422 And Does Not Change Person | api 4.3, api 5, req 3, req 3.1 | negative, update | PASS |
| Update With Number As First Name Returns 422 | api 4.3, req 3, req 3.1 | negative, update | PASS |
| Update With 31 Character First Name Returns 422 | api 4.3, req 3.1 | negative, update | PASS |
| Update With Invalid Last Name Characters Returns 422 | api 4.3, req 3.1 | negative, update | PASS |
| Update With Birth Year 2101 Returns 422 | api 4.3, req 3.1 | negative, update | PASS |
| Update With Birth Year 1899 Returns 422 | api 4.3, req 3.1 | negative, update | PASS |
| Update With 51 Character City Returns 422 | api 4.3, req 3.1 | negative, update | PASS |
| Update With Empty Object Returns All Required Errors | api 4.3, api 5 | negative, update | PASS |
| Update With All Fields Invalid Returns Every Field Error | api 5 | negative, update | PASS |
| Failed Update Does Not Change Person | api 4.3 | negative, update | PASS |
| Update With Invalid Json Body Returns 400 | api 3, api 5 | negative, update | PASS |
| Update With Array Body Returns 400 | api 4.3, api 5 | negative, update | PASS |
| Update With Deeply Nested Json Body Returns 400 | api 4.3, api 5 | negative, update | PASS |

### UI-testit


**create_person.robot**

| Testi | Speksiviittaukset | Tagit | Tila |
|---|---|---|---|
| Add Dialog Opens With Empty Fields | req 5.2, ts 3.4 | create, positive | PASS |
| Create Person Shows Generated Customer Number | req 5.2, req 9 | create, positive | PASS |
| Created Values Are Trimmed | req 3 | create, positive | PASS |
| Duplicate Persons Get Different Customer Numbers | req 2.2, req 2.3 | create, positive | PASS |
| Cancel Closes Add Dialog Without Saving | req 5.2, req 5.5 | create, negative | PASS |
| Add Dialog Is Empty After Previous Add | req 5.2 | create, positive | PASS |
| Matching New Person Appears In Active Search | req 5.2, req 5.7, req 9 | create, positive | PASS |
| Non Matching New Person Does Not Appear In Active Search | req 5.2, req 5.7, ts 5.3 | create, positive | PASS |
| No List Is Shown After Add Without Active Search | req 5.2, req 5.3 | create, positive | PASS |
| Filters And Sort Are Kept After Add | req 5.7 | create, positive | PASS |

**delete_person.robot**

| Testi | Speksiviittaukset | Tagit | Tila |
|---|---|---|---|
| Delete Button Opens Confirmation Dialog | req 5.6, req 9 | delete, positive | PASS |
| Cancel Keeps Person | req 5.6 | delete, negative | PASS |
| Confirm Deletes Person Permanently And Refreshes List | req 5.6, req 5.7, req 9 | delete, positive | PASS |
| Person Aged 65 Can Be Deleted | req 5.4, req 5.5.1, req 5.6 | delete, positive | PASS |
| Deleting Last Search Result Shows No Results | req 5.3, req 5.6 | delete, positive | PASS |
| Deleting Only Row Of Last Page Moves To Last Existing Page | req 5.7 | delete, positive | PASS |
| Filters And Sort Are Kept After Delete | req 5.7 | delete, positive | PASS |

**edit_person.robot**

| Testi | Speksiviittaukset | Tagit | Tila |
|---|---|---|---|
| Edit Dialog Is Prefilled And Customer Number Is Read Only | req 5.5, ts 3.4 | edit, positive | PASS |
| Person Aged 64 Can Be Edited | req 5.5, req 5.5.1 | edit, positive | PASS |
| Person Edited To Age 65 Is No Longer Editable | req 5.5.1 | edit, positive | PASS |
| Edit Replaces All Four Fields | req 5.5, req 9 | edit, positive | PASS |
| Edited Values Are Trimmed | req 3, req 5.5 | edit, positive | PASS |
| Cancel Closes Edit Dialog Without Saving | req 5.5 | edit, negative | PASS |
| Edit With Empty Fields Is Not Saved | req 3.1, req 5.5, req 9 | edit, negative | PASS |
| Edit With Single Empty Field Is Not Saved | req 5.5, req 9 | edit, negative | PASS |
| Edit With Invalid Values Shows Field Errors | req 3.1, req 5.5 | edit, negative | PASS |
| Edited Person Leaves Search Results When No Longer Matching | req 5.5, req 5.7 | edit, positive | PASS |
| Filters And Sort Are Kept After Edit | req 5.7, req 9 | edit, positive | PASS |

**errors.robot**

| Testi | Speksiviittaukset | Tagit | Tila |
|---|---|---|---|
| Editing Deleted Person Shows Not Found Error | req 5.8, req 9 | errors, negative | PASS |
| Edit Forbidden Shows Backend Message And Refreshes Search | api 4.3, api 5, req 5.5.1, req 5.8 | errors, negative | PASS |
| Deleting Deleted Person Shows Not Found Error | req 5.8, req 9 | errors, negative | PASS |
| Invalid Search Parameter Shows Bad Request Error | api 4.2, api 5, req 5.8 | errors, negative | PASS |
| Network Down Shows No Network Connection Error On Search | req 5.8, req 9 | errors, negative | PASS |
| Backend Not Responding Shows Service Unavailable Error On Search | req 5.8, req 9 | errors, negative | PASS |
| Backend 502 Shows Service Unavailable Error | req 5.8 | errors, negative | PASS |
| Backend 503 Shows Service Unavailable Error | req 5.8 | errors, negative | PASS |
| Backend 504 Shows Service Unavailable Error | req 5.8 | errors, negative | PASS |
| Unexpected Response Shows Unknown Error | api 3, req 5.8, req 9 | errors, negative | PASS |
| Error Message Can Be Closed | req 5.8 | errors, negative | PASS |
| Error Message Disappears After Next Successful Action | req 5.8 | errors, negative | PASS |
| Add Dialog Stays Open With Data When Network Is Down | req 5.8 | errors, negative | PASS |
| Add Dialog Stays Open With Data When Backend Is Down | req 5.8 | errors, negative | PASS |
| Edit Dialog Stays Open With Data When Backend Returns 503 | req 5.8 | errors, negative | PASS |

**results_table.robot**

| Testi | Speksiviittaukset | Tagit | Tila |
|---|---|---|---|
| Table Shows Columns And Row Actions | req 5.4, req 5.5.1 | positive, table | PASS |
| Default Order Is Customer Number Ascending | req 5.4 | positive, table | PASS |
| Pagination Shows 20 Rows Per Page | req 5.4, req 9 | positive, table | PASS |
| Next And Previous Buttons Change Page | req 5.4 | positive, table | PASS |
| Filter Applies To All Results Case Insensitively | req 5.4 | positive, table | PASS |
| Filters Are Combined With And | req 5.4 | positive, table | PASS |
| Filter By Customer Number Last Name Birth Year And City | req 5.4 | positive, table | PASS |
| Filter Without Matches Shows Zero Results | req 5.4 | negative, table | PASS |
| Filter Change Returns To First Page | req 5.4 | positive, table | PASS |
| Sort By Birth Year Ascending And Descending Across All Results | req 5.4, req 9 | positive, table | PASS |
| Sort By First Name And Last Name | req 5.4 | positive, table | PASS |
| First Click On Customer Number Keeps Ascending Order | req 5.4, ts 5.3 | positive, table | PASS |
| Sort By Customer Number After Other Sort | req 5.4 | positive, table | PASS |
| Sort Indicator Shows Active Column And Direction | req 5.4 | positive, table | PASS |
| Sort Change Returns To First Page | req 5.4 | positive, table | PASS |
| Filter Then Sort Then Paginate | req 5.4 | positive, table | PASS |
| First Names Are Sorted In Finnish Alphabetical Order | req 5.4 | positive, table | PASS |
| Cities Are Sorted In Finnish Alphabetical Order | req 5.4 | positive, table | PASS |
| Row Of Person Aged 65 Has No Edit Button | req 5.4, req 5.5.1, ts 3.3 | positive, table | PASS |
| Row Of Person Aged Over 65 Has No Edit Button | req 5.4, req 5.5.1, ts 3.3 | positive, table | PASS |
| Dimmed Rows Do Not Affect Filtering And Sorting | req 5.4, req 5.5.1 | positive, table | PASS |
| Dimmed Rows Do Not Affect Pagination | req 5.4, req 5.5.1, ts 3.3 | positive, table | PASS |

**search.robot**

| Testi | Speksiviittaukset | Tagit | Tila |
|---|---|---|---|
| List Is Empty On Start | req 5.3, req 9 | positive, search | PASS |
| Search Form Texts Are In Finnish | req 5, req 5.2, req 5.3, ts 3.1 | positive, search | PASS |
| Empty Search Shows Info And No Table | req 5.3 | negative, search | PASS |
| Whitespace Only Search Is Treated As Empty | req 4, req 5.3 | negative, search | PASS |
| Empty Search After Results Hides Table | req 5.3 | negative, search | PASS |
| Search Without Matches Shows No Results Message | req 5.3 | negative, search | PASS |
| Search By First Name Shows Matching Persons | req 4, req 5.3 | positive, search | PASS |
| Search Is Case Insensitive | req 4, req 9 | positive, search | PASS |
| Search Handles Scandinavian Letters Case Insensitively | req 4 | positive, search | PASS |
| Partial Match Does Not Find Person | req 4 | negative, search | PASS |
| Multiple Criteria Are Combined With And | req 4, req 9 | positive, search | PASS |
| Search By Birth Year Is Exact | req 4 | positive, search | PASS |
| Search By Customer Number Is Exact | req 4, req 5.4 | positive, search | PASS |
| Search Values Are Trimmed | req 4 | positive, search | PASS |
| Only Latest Search Results Are Shown | req 5.3 | positive, search | PASS |
| Clear Button Empties Fields And Table | req 5.3 | positive, search | PASS |
| Clear Button Removes Active Search | req 5.2, req 5.3 | positive, search | PASS |

**validation.robot**

| Testi | Speksiviittaukset | Tagit | Tila |
|---|---|---|---|
| All Fields Empty Show Required Errors | req 3, req 3.1, req 5.2 | negative, validation | PASS |
| Whitespace Only Fields Show Required Errors | req 3, req 3.1 | negative, validation | PASS |
| Single Missing Field Shows Only Its Error And Is Not Saved | req 3, req 3.1, req 5.2, req 9, ts 2 | negative, validation | PASS |
| UI Validates Before Sending | req 5.2 | negative, validation | PASS |
| First Name Of 31 Characters Is Rejected | req 3, req 3.1 | negative, validation | PASS |
| Last Name Of 31 Characters Is Rejected | req 3, req 3.1 | negative, validation | PASS |
| Names Of 30 Characters Are Accepted | req 3 | positive, validation | PASS |
| Minimum Length Values Are Accepted | req 3 | positive, validation | PASS |
| Names Are Trimmed Before Length Check | req 3 | positive, validation | PASS |
| First Name With Invalid Characters Is Rejected | req 3, req 3.1 | negative, validation | PASS |
| Last Name With Invalid Characters Is Rejected | req 3, req 3.1 | negative, validation | PASS |
| Unicode Letters And Hyphens Are Accepted | req 3 | positive, validation | PASS |
| Birth Year Out Of Range Is Rejected | req 3, req 3.1 | negative, validation | PASS |
| Birth Year That Is Not An Integer Is Rejected | req 3, req 3.1 | negative, validation | PASS |
| Birth Year Boundaries Are Accepted | req 3 | positive, validation | PASS |
| City Of 51 Characters Is Rejected | req 3, req 3.1 | negative, validation | PASS |
| City Of 50 Characters With Digits And Spaces Is Accepted | req 3 | positive, validation | PASS |
| City Accepts Any Characters | req 3 | positive, validation | PASS |
| Several Invalid Fields Show All Errors | req 3.1, req 5.2 | negative, validation | PASS |
| Backend 422 Errors Are Shown Under Fields On Create | req 5.2, req 5.8, req 9, ts 5.3 | negative, validation | PASS |
| Backend 422 Errors Are Shown Under Fields On Edit | req 5.5, req 5.8 | negative, validation | PASS |
