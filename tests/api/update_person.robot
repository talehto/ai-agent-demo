*** Settings ***
Documentation       PUT /api/v1/persons/{customer_number}: koko tietueen korvaus, validointi, 404 ja
...                 65 vuotta täyttäneiden muokkauksen esto (403) tarkistusjärjestyksineen.
...                 Speksit: api-conventions.md 1, 3, 4.3, 5; requirements.md 2.2, 3, 3.1, 5.5.1.

Resource            resources/api.resource

Suite Setup         Initialize Api Suite
Suite Teardown      Cleanup Api Suite

Test Tags           update


*** Test Cases ***
# ---------------------------------------------------------------------------
# Onnistuneet päivitykset
# ---------------------------------------------------------------------------
Update Replaces All Fields And Returns 200
    [Documentation]    api-conventions.md 4.3: vastaus 200 sisältää päivitetyn henkilön; asiakasnumero ei muutu.
    [Tags]    positive
    ${person}=    Create Person    ${TAG}    ${TAG}    ${DEFAULT_BIRTH_YEAR}    ${CITY}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${body}=    Person Body    ${TAG}Uusi    ${TAG}-Uusinen    ${1990}    ${CITY} Uusi
    ${resp}=    Update Person Request    ${nro}    ${body}
    Status Should Be    200    ${resp}
    Response Should Be Json    ${resp}
    Person Should Be    ${resp.json()}    ${TAG}Uusi    ${TAG}-Uusinen    ${1990}    ${CITY} Uusi    ${nro}

Update Is Persisted
    [Documentation]    api-conventions.md 4.3: päivitetyt tiedot löytyvät haulla samalla asiakasnumerolla.
    [Tags]    positive
    ${person}=    Create Person
    ${nro}=    Set Variable    ${person}[customer_number]
    ${body}=    Person Body    ${TAG}Pysyva    ${TAG}Pysyvainen    ${2001}    ${CITY}
    ${resp}=    Update Person Request    ${nro}    ${body}
    Status Should Be    200    ${resp}
    ${found}=    Find Person By Number    ${nro}
    Person Should Be    ${found}    ${TAG}Pysyva    ${TAG}Pysyvainen    ${2001}    ${CITY}    ${nro}

Text Values Are Trimmed On Update
    [Documentation]    api-conventions.md 1, 4.3; requirements.md 3: arvot trimmataan ennen tallennusta.
    [Tags]    positive
    ${person}=    Create Person
    ${nro}=    Set Variable    ${person}[customer_number]
    ${body}=    Person Body    ${SPACE * 2}${TAG}Trim${SPACE}    ${SPACE}${TAG}${SPACE * 2}    ${1980}    ${SPACE}${CITY}${SPACE}
    ${resp}=    Update Person Request    ${nro}    ${body}
    Status Should Be    200    ${resp}
    Person Should Be    ${resp.json()}    ${TAG}Trim    ${TAG}    ${1980}    ${CITY}    ${nro}

Customer Number In Body Is Ignored On Update
    [Documentation]    api-conventions.md 1, 4.3; requirements.md 2.2: asiakasnumeroa ei voi muuttaa, rungon customer_number ohitetaan.
    [Tags]    positive
    ${person}=    Create Person
    ${nro}=    Set Variable    ${person}[customer_number]
    ${body}=    Person Body    ${TAG}    ${TAG}    ${1979}    ${CITY}
    Set To Dictionary    ${body}    customer_number=99999999
    ${resp}=    Update Person Request    ${nro}    ${body}
    Status Should Be    200    ${resp}
    Person Should Be    ${resp.json()}    ${TAG}    ${TAG}    ${1979}    ${CITY}    ${nro}
    ${found}=    Find Person By Number    ${nro}
    Person Should Be    ${found}    ${TAG}    ${TAG}    ${1979}    ${CITY}    ${nro}

Unknown Fields Are Ignored On Update
    [Documentation]    api-conventions.md 1: tuntemattomat kentät jätetään huomiotta.
    [Tags]    positive
    ${person}=    Create Person
    ${nro}=    Set Variable    ${person}[customer_number]
    ${body}=    Person Body    ${TAG}    ${TAG}    ${1981}    ${CITY}
    Set To Dictionary    ${body}    nickname=Masa
    ${resp}=    Update Person Request    ${nro}    ${body}
    Status Should Be    200    ${resp}
    Person Should Be    ${resp.json()}    ${TAG}    ${TAG}    ${1981}    ${CITY}    ${nro}

Update With Unchanged Values Returns 200
    [Documentation]    api-conventions.md 4.3: koko tietueen korvaus samoilla arvoilla onnistuu.
    [Tags]    positive
    ${person}=    Create Person    ${TAG}    ${TAG}    ${DEFAULT_BIRTH_YEAR}    ${CITY}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${body}=    Person Body    ${TAG}    ${TAG}    ${DEFAULT_BIRTH_YEAR}    ${CITY}
    ${resp}=    Update Person Request    ${nro}    ${body}
    Status Should Be    200    ${resp}
    Should Be Equal    ${resp.json()}    ${person}

Last Update Wins
    [Documentation]    api-conventions.md 3, 4.3: ristiriitoja ei tunnisteta (ei 409); viimeisin tallennus voittaa.
    [Tags]    positive
    ${person}=    Create Person
    ${nro}=    Set Variable    ${person}[customer_number]
    ${first}=    Person Body    ${TAG}Eka    ${TAG}    ${DEFAULT_BIRTH_YEAR}    ${CITY}
    ${second}=    Person Body    ${TAG}Toka    ${TAG}    ${1979}    ${CITY}
    ${resp}=    Update Person Request    ${nro}    ${first}
    Status Should Be    200    ${resp}
    ${resp}=    Update Person Request    ${nro}    ${second}
    Status Should Be    200    ${resp}
    ${found}=    Find Person By Number    ${nro}
    Person Should Be    ${found}    ${TAG}Toka    ${TAG}    ${1979}    ${CITY}    ${nro}

Update Accepts Boundary Values
    [Documentation]    api-conventions.md 4.3 (validointi sama kuin lisäyksessä); requirements.md 3:
    ...    nimet 30 merkkiä, vuosi 2100, paikkakunta 50 merkkiä hyväksytään.
    [Tags]    positive
    ${person}=    Create Person
    ${nro}=    Set Variable    ${person}[customer_number]
    ${name}=    Name Of Length    30
    ${city}=    City Of Length    50
    ${body}=    Person Body    ${name}    ${name}    ${2100}    ${city}
    ${resp}=    Update Person Request    ${nro}    ${body}
    Status Should Be    200    ${resp}
    Person Should Be    ${resp.json()}    ${name}    ${name}    ${2100}    ${city}    ${nro}

Update Accepts Lower Bound Birth Year
    [Documentation]    requirements.md 3: syntymävuosi 1900 hyväksytään myös päivityksessä. requirements.md 5.5.1,
    ...    api-conventions.md 4.3: ikäsääntö perustuu tallennettuun syntymävuoteen, joten alle 65-vuotiaan
    ...    (oletussyntymävuosi, ikä 48) syntymävuoden saa muuttaa arvoon 1900 (200). Seuraava päivitys estetään (403).
    [Tags]    positive
    ${person}=    Create Person
    ${nro}=    Set Variable    ${person}[customer_number]
    ${body}=    Person Body    ${TAG}    ${TAG}    ${1900}    ${CITY}
    ${resp}=    Update Person Request    ${nro}    ${body}
    Status Should Be    200    ${resp}
    Person Should Be    ${resp.json()}    ${TAG}    ${TAG}    ${1900}    ${CITY}    ${nro}
    ${resp}=    Update Person Request    ${nro}    ${body}
    Forbidden Error Should Be    ${resp}    ${nro}

# ---------------------------------------------------------------------------
# 65 vuotta täyttäneet (403), requirements.md 5.5.1, api-conventions.md 4.3
# Syntymävuodet lasketaan kuluvasta vuodesta (Birth Year For Age), joten testit eivät vanhene.
# ---------------------------------------------------------------------------
Update Person Aged 65 Returns 403 And Does Not Change Person
    [Documentation]    api-conventions.md 3, 4.3, 5; requirements.md 5.5.1: raja-arvo, kuluva vuosi - syntymävuosi = 65 ->
    ...    403 FORBIDDEN "Customer <numero> cannot be edited because the person is 65 years or older.", fields [];
    ...    tietoja ei muuteta.
    [Tags]    negative
    ${person}=    Create Person Aged    ${65}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${young}=    Birth Year For Age    ${30}
    ${body}=    Person Body    ${TAG}Muutettu    ${TAG}Muutettu    ${young}    ${CITY} Muutettu
    ${resp}=    Update Person Request    ${nro}    ${body}
    Forbidden Error Should Be    ${resp}    ${nro}
    Person Should Be Unchanged    ${person}

Update Person Aged Over 65 Returns 403
    [Documentation]    api-conventions.md 4.3, 5; requirements.md 5.5.1: selvästi yli 65-vuotias (syntymävuosi 1900,
    ...    sallitun alueen alaraja) -> 403 FORBIDDEN, myös kun runko on sama kuin tallennetut tiedot.
    [Tags]    negative
    ${person}=    Create Person    ${TAG}    ${TAG}    ${1900}    ${CITY}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${body}=    Person Body    ${TAG}    ${TAG}    ${1900}    ${CITY}
    ${resp}=    Update Person Request    ${nro}    ${body}
    Forbidden Error Should Be    ${resp}    ${nro}
    Person Should Be Unchanged    ${person}

Update Person Aged 64 Returns 200
    [Documentation]    api-conventions.md 4.3; requirements.md 5.5.1: raja toiseen suuntaan, kuluva vuosi - syntymävuosi = 64
    ...    -> päivitys onnistuu (200) ja tallentuu.
    [Tags]    positive
    ${person}=    Create Person Aged    ${64}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${year}=    Birth Year For Age    ${64}
    ${body}=    Person Body    ${TAG}Nelkytnelja    ${TAG}    ${year}    ${CITY} Uusi
    ${resp}=    Update Person Request    ${nro}    ${body}
    Status Should Be    200    ${resp}
    Person Should Be    ${resp.json()}    ${TAG}Nelkytnelja    ${TAG}    ${year}    ${CITY} Uusi    ${nro}
    ${found}=    Find Person By Number    ${nro}
    Person Should Be    ${found}    ${TAG}Nelkytnelja    ${TAG}    ${year}    ${CITY} Uusi    ${nro}

Update Making Person 65 Is Allowed And Next Update Returns 403
    [Documentation]    requirements.md 5.5.1, api-conventions.md 4.3: sääntö perustuu tallennettuun syntymävuoteen.
    ...    Alle 65-vuotiaan syntymävuoden voi muuttaa niin, että hän täyttää 65 (200); sen jälkeen seuraava
    ...    päivitys palauttaa 403 eikä muuta tietoja.
    [Tags]    positive
    ${person}=    Create Person Aged    ${40}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${year}=    Birth Year For Age    ${65}
    ${body}=    Person Body    ${TAG}Seniori    ${TAG}    ${year}    ${CITY}
    ${resp}=    Update Person Request    ${nro}    ${body}
    Status Should Be    200    ${resp}
    Person Should Be    ${resp.json()}    ${TAG}Seniori    ${TAG}    ${year}    ${CITY}    ${nro}
    ${updated}=    Set Variable    ${resp.json()}
    ${young}=    Birth Year For Age    ${40}
    ${body}=    Person Body    ${TAG}Takaisin    ${TAG}    ${young}    ${CITY}
    ${resp}=    Update Person Request    ${nro}    ${body}
    Forbidden Error Should Be    ${resp}    ${nro}
    Person Should Be Unchanged    ${updated}

Update Deleted Person Aged 65 Returns 404
    [Documentation]    api-conventions.md 4.3 (tarkistusjärjestys 1): olemassaolo tarkistetaan ennen ikäsääntöä;
    ...    poistettu 65 vuotta täyttänyt henkilö -> 404 NOT_FOUND (ei 403).
    [Tags]    negative
    ${person}=    Create Person Aged    ${65}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${resp}=    Delete Person Request    ${nro}
    Status Should Be    204    ${resp}
    ${body}=    Person Body
    ${resp}=    Update Person Request    ${nro}    ${body}
    Not Found Error Should Be    ${resp}    ${nro}

Update Person Aged 65 With Invalid Json Returns 403
    [Documentation]    api-conventions.md 4.3 (tarkistusjärjestys 2-3): ikäsääntö tarkistetaan ennen rungon jäsennystä;
    ...    runko {bad ei ole kelvollista JSONia, mutta 65 vuotta täyttäneelle vastaus on 403 (ei 400).
    [Tags]    negative
    ${person}=    Create Person Aged    ${65}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${resp}=    Send Raw Json Body    PUT    ${PERSONS}/${nro}    {bad
    Forbidden Error Should Be    ${resp}    ${nro}
    Person Should Be Unchanged    ${person}

Update Person Aged 65 With Array Body Returns 403
    [Documentation]    api-conventions.md 4.3 (tarkistusjärjestys 2-3): runko [] ei ole JSON-objekti, mutta 65 vuotta
    ...    täyttäneelle vastaus on 403 (ei 400).
    [Tags]    negative
    ${person}=    Create Person Aged    ${65}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${resp}=    Send Raw Json Body    PUT    ${PERSONS}/${nro}    []
    Forbidden Error Should Be    ${resp}    ${nro}
    Person Should Be Unchanged    ${person}

Update Person Aged 65 With Invalid Fields Returns 403
    [Documentation]    api-conventions.md 4.3 (tarkistusjärjestys 2 ja 4): ikäsääntö tarkistetaan ennen kenttävalidointia;
    ...    kaikki kentät virheellisiä -> 403 (ei 422).
    [Tags]    negative
    ${person}=    Create Person Aged    ${65}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${body}=    Person Body    ${SPACE}    O'Brien    abc    ${EMPTY}
    ${resp}=    Update Person Request    ${nro}    ${body}
    Forbidden Error Should Be    ${resp}    ${nro}
    Person Should Be Unchanged    ${person}

Update Person Aged 65 With Empty Object Returns 403
    [Documentation]    api-conventions.md 4.3 (tarkistusjärjestys 2 ja 4): puuttuvat kentät eivät muuta 403-vastausta.
    [Tags]    negative
    ${person}=    Create Person Aged    ${65}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${body}=    Create Dictionary
    ${resp}=    Update Person Request    ${nro}    ${body}
    Forbidden Error Should Be    ${resp}    ${nro}
    Person Should Be Unchanged    ${person}

Update Person Aged 64 With Invalid Json Returns 400
    [Documentation]    api-conventions.md 4.3 (tarkistusjärjestys 3), 5: alle 65-vuotiaalle (raja 64) kelvoton JSON ->
    ...    400 BAD_REQUEST "Invalid request body." kuten ennenkin; tietoja ei muuteta.
    [Tags]    negative
    ${person}=    Create Person Aged    ${64}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${resp}=    Send Raw Json Body    PUT    ${PERSONS}/${nro}    {bad
    Bad Request Body Error Should Be    ${resp}
    Person Should Be Unchanged    ${person}

Update Person Aged 64 With Array Body Returns 400
    [Documentation]    api-conventions.md 4.3 (tarkistusjärjestys 3), 5: alle 65-vuotiaalle (raja 64) runko [] -> 400.
    [Tags]    negative
    ${person}=    Create Person Aged    ${64}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${resp}=    Send Raw Json Body    PUT    ${PERSONS}/${nro}    []
    Bad Request Body Error Should Be    ${resp}
    Person Should Be Unchanged    ${person}

Update Person Aged 64 With Invalid Field Returns 422
    [Documentation]    api-conventions.md 4.3 (tarkistusjärjestys 4), 5: alle 65-vuotiaalle (raja 64) kenttävalidointi
    ...    toimii kuten ennenkin -> 422 VALIDATION_ERROR; tietoja ei muuteta.
    [Tags]    negative
    ${person}=    Create Person Aged    ${64}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${body}=    Body With Field    birth_year    ${2101}
    ${resp}=    Update Person Request    ${nro}    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${2101}    ${MSG_BY_RANGE}
    Person Should Be Unchanged    ${person}

# ---------------------------------------------------------------------------
# 404
# ---------------------------------------------------------------------------
Update Deleted Person Returns 404
    [Documentation]    api-conventions.md 3, 4.3, 5: henkilöä ei löydy -> 404 NOT_FOUND
    ...    "Customer <numero> was not found. It may have been deleted by another user.", fields [].
    [Tags]    negative
    ${nro}=    Get Deleted Customer Number
    ${body}=    Person Body
    ${resp}=    Update Person Request    ${nro}    ${body}
    Not Found Error Should Be    ${resp}    ${nro}
    Person Should Not Exist    ${nro}

Update With 7 Digit Customer Number Returns 404
    [Documentation]    api-conventions.md 3, 5: asiakasnumero ei ole 8-numeroinen -> 404 NOT_FOUND.
    [Tags]    negative
    ${body}=    Person Body
    ${resp}=    Update Person Request    1234567    ${body}
    Not Found Error Should Be    ${resp}    1234567

Update With 9 Digit Customer Number Returns 404
    [Documentation]    api-conventions.md 3, 5: asiakasnumero ei ole 8-numeroinen -> 404 NOT_FOUND.
    [Tags]    negative
    ${body}=    Person Body
    ${resp}=    Update Person Request    123456789    ${body}
    Not Found Error Should Be    ${resp}    123456789

Update With Non Numeric Customer Number Returns 404
    [Documentation]    api-conventions.md 3, 5: asiakasnumero ei ole 8-numeroinen (kirjaimia) -> 404 NOT_FOUND.
    [Tags]    negative
    ${body}=    Person Body
    ${resp}=    Update Person Request    abcdefgh    ${body}
    Not Found Error Should Be    ${resp}    abcdefgh

Update Deleted Person With Invalid Body Returns 404
    [Documentation]    api-conventions.md 4.3: henkilön olemassaolo tarkistetaan ennen rungon validointia, joten
    ...    olemattomaan henkilöön kohdistuva päivitys virheellisellä rungolla palauttaa 404 (ei 422).
    [Tags]    negative
    ${nro}=    Get Deleted Customer Number
    ${body}=    Person Body    Matti3    ${EMPTY}    ${1850}    ${EMPTY}
    ${resp}=    Update Person Request    ${nro}    ${body}
    Not Found Error Should Be    ${resp}    ${nro}

Update Deleted Person With Empty Object Returns 404
    [Documentation]    api-conventions.md 4.3: olemassaolo tarkistetaan ensin; puuttuvat kentät eivät muuta 404-vastausta.
    [Tags]    negative
    ${nro}=    Get Deleted Customer Number
    ${body}=    Create Dictionary
    ${resp}=    Update Person Request    ${nro}    ${body}
    Not Found Error Should Be    ${resp}    ${nro}

Update With 7 Digit Customer Number And Invalid Body Returns 404
    [Documentation]    api-conventions.md 4.3: myös ei-8-numeroinen asiakasnumero palauttaa 404, vaikka runko olisi
    ...    samalla virheellinen.
    [Tags]    negative
    ${body}=    Person Body    ${SPACE}    O'Brien    abc    ${EMPTY}
    ${resp}=    Update Person Request    1234567    ${body}
    Not Found Error Should Be    ${resp}    1234567

Update With Non Numeric Customer Number And Invalid Body Returns 404
    [Documentation]    api-conventions.md 4.3: ei-numeerinen asiakasnumero palauttaa 404 ennen rungon validointia.
    [Tags]    negative
    ${body}=    Body With Field    birth_year    ${2101}
    ${resp}=    Update Person Request    abcdefgh    ${body}
    Not Found Error Should Be    ${resp}    abcdefgh

Update Deleted Person With Invalid Json Returns 404
    [Documentation]    api-conventions.md 4.3, 5: olemassaolo tarkistetaan ennen rungon validointia myös silloin, kun runko
    ...    ei ole kelvollista JSONia; olematon henkilö -> 404 NOT_FOUND (400 vain olemassa olevalle henkilölle).
    [Tags]    negative
    ${nro}=    Get Deleted Customer Number
    ${resp}=    Send Raw Json Body    PUT    ${PERSONS}/${nro}    {bad
    Not Found Error Should Be    ${resp}    ${nro}

Update Deleted Person With Array Body Returns 404
    [Documentation]    api-conventions.md 4.3, 5: runko [] ei ole JSON-objekti, mutta olematon henkilö -> 404 NOT_FOUND.
    [Tags]    negative
    ${nro}=    Get Deleted Customer Number
    ${resp}=    Send Raw Json Body    PUT    ${PERSONS}/${nro}    []
    Not Found Error Should Be    ${resp}    ${nro}

Update Deleted Person With Deeply Nested Json Body Returns 404
    [Documentation]    api-conventions.md 4.3, 5: olemassaolo tarkistetaan ennen rungon käsittelyä; olematon henkilö ->
    ...    404 NOT_FOUND myös, kun runko on syvästi sisäkkäinen (2000 sisäkkäistä taulukkoa).
    [Tags]    negative
    ${nro}=    Get Deleted Customer Number
    ${raw}=    Deeply Nested Json Body    ${2000}
    ${resp}=    Send Raw Json Body    PUT    ${PERSONS}/${nro}    ${raw}
    Not Found Error Should Be    ${resp}    ${nro}

Update With 7 Digit Customer Number And Invalid Json Returns 404
    [Documentation]    api-conventions.md 4.3, 5: ei-8-numeroinen asiakasnumero -> 404 NOT_FOUND, vaikka runko ei ole
    ...    kelvollista JSONia.
    [Tags]    negative
    ${resp}=    Send Raw Json Body    PUT    ${PERSONS}/1234567    {bad
    Not Found Error Should Be    ${resp}    1234567

# ---------------------------------------------------------------------------
# Validointi (422) ja rungon virheet (400)
# ---------------------------------------------------------------------------
Update With Missing Field Returns 422
    [Documentation]    api-conventions.md 4.3, 5; requirements.md 3.1: kaikki neljä kenttää pakollisia (ei osittaista päivitystä);
    ...    puuttuva city -> "City is required.", value null.
    [Tags]    negative
    ${person}=    Create Person
    ${body}=    Body Without Field    city
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    city    ${None}    ${MSG_CITY_REQUIRED}

Update With Missing Birth Year Returns 422
    [Documentation]    api-conventions.md 4.3, 5; requirements.md 3.1: puuttuva birth_year -> "Birth year is required.", value null.
    [Tags]    negative
    ${person}=    Create Person
    ${body}=    Body Without Field    birth_year
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${None}    ${MSG_BY_REQUIRED}

Update With Empty First Name Returns 422
    [Documentation]    api-conventions.md 4.3: yksikään kenttä ei saa jäädä tyhjäksi -> "First name is required.", value "".
    [Tags]    negative
    ${person}=    Create Person
    ${body}=    Body With Field    first_name    ${EMPTY}
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    ${EMPTY}    ${MSG_FN_REQUIRED}

Update With Whitespace Last Name Returns 422
    [Documentation]    api-conventions.md 4.3, 5; requirements.md 3, 3.1: pelkät välilyönnit -> "Last name is required.",
    ...    value trimmattuna "".
    [Tags]    negative
    ${person}=    Create Person
    ${body}=    Body With Field    last_name    ${SPACE * 2}
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    last_name    ${EMPTY}    ${MSG_LN_REQUIRED}

Update Error Value Is Trimmed
    [Documentation]    api-conventions.md 4.3, 5: merkkijonoarvo palautetaan value-kentässä trimmattuna myös päivityksessä.
    [Tags]    negative
    ${person}=    Create Person
    ${body}=    Body With Field    first_name    ${SPACE * 2}Matti3${SPACE}
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    Matti3    ${MSG_FN_CHARS}

Update With Numeric String Birth Year Returns 422
    [Documentation]    api-conventions.md 4.3; requirements.md 3, 3.1: merkkijono "1978" ei kelpaa syntymävuodeksi,
    ...    value on merkkijono "1978".
    [Tags]    negative
    ${person}=    Create Person
    ${body}=    Body With Field    birth_year    1978
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    1978    ${MSG_BY_RANGE}

Update With Integral Float Birth Year Returns 422
    [Documentation]    api-conventions.md 4.3; requirements.md 3, 3.1: desimaaliluku 1978.0 ei kelpaa, value 1978.0.
    [Tags]    negative
    ${person}=    Create Person
    ${body}=    Body With Field    birth_year    ${1978.0}
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${1978.0}    ${MSG_BY_RANGE}

Update With Empty String Birth Year Returns 422
    [Documentation]    api-conventions.md 4.3; requirements.md 3, 3.1: "" tulkitaan puuttuvaksi -> "Birth year is required.".
    [Tags]    negative
    ${person}=    Create Person
    ${body}=    Body With Field    birth_year    ${EMPTY}
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${EMPTY}    ${MSG_BY_REQUIRED}

Update With Whitespace Only Birth Year Returns 422 And Does Not Change Person
    [Documentation]    api-conventions.md 4.3, 5; requirements.md 3, 3.1: pelkistä välilyönneistä koostuva syntymävuosi "   "
    ...    tulkitaan puuttuvaksi -> "Birth year is required.", value trimmattuna "". Validointivirhe ei muuta
    ...    tallennettuja tietoja (runko sisältää myös muutetun etunimen).
    [Tags]    negative
    ${person}=    Create Person    ${TAG}    ${TAG}    ${DEFAULT_BIRTH_YEAR}    ${CITY}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${body}=    Person Body    ${TAG}Muutettu    ${TAG}    ${SPACE * 3}    ${CITY}
    ${resp}=    Update Person Request    ${nro}    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${EMPTY}    ${MSG_BY_REQUIRED}
    ${found}=    Find Person By Number    ${nro}
    Should Be Equal    ${found}    ${person}

Update With Number As First Name Returns 422
    [Documentation]    api-conventions.md 4.3; requirements.md 3, 3.1: nimi ei ole merkkijono -> "First name may only
    ...    contain letters and hyphens.", value 123.
    [Tags]    negative
    ${person}=    Create Person
    ${body}=    Body With Field    first_name    ${123}
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    ${123}    ${MSG_FN_CHARS}

Update With 31 Character First Name Returns 422
    [Documentation]    api-conventions.md 4.3; requirements.md 3.1: "First name must be at most 30 characters.".
    [Tags]    negative
    ${person}=    Create Person
    ${name}=    Name Of Length    31
    ${body}=    Body With Field    first_name    ${name}
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    ${name}    ${MSG_FN_LENGTH}

Update With Invalid Last Name Characters Returns 422
    [Documentation]    api-conventions.md 4.3; requirements.md 3.1: "Last name may only contain letters and hyphens.".
    [Tags]    negative
    ${person}=    Create Person
    ${body}=    Body With Field    last_name    Virtanen 2
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    last_name    Virtanen 2    ${MSG_LN_CHARS}

Update With Birth Year 2101 Returns 422
    [Documentation]    api-conventions.md 4.3; requirements.md 3.1: "Birth year must be an integer between 1900 and 2100.".
    [Tags]    negative
    ${person}=    Create Person
    ${body}=    Body With Field    birth_year    ${2101}
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${2101}    ${MSG_BY_RANGE}

Update With Birth Year 1899 Returns 422
    [Documentation]    api-conventions.md 4.3; requirements.md 3.1: "Birth year must be an integer between 1900 and 2100.".
    [Tags]    negative
    ${person}=    Create Person
    ${body}=    Body With Field    birth_year    ${1899}
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${1899}    ${MSG_BY_RANGE}

Update With 51 Character City Returns 422
    [Documentation]    api-conventions.md 4.3; requirements.md 3.1: "City must be at most 50 characters.".
    [Tags]    negative
    ${person}=    Create Person
    ${city}=    City Of Length    51
    ${body}=    Body With Field    city    ${city}
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    city    ${city}    ${MSG_CITY_LENGTH}

Update With Empty Object Returns All Required Errors
    [Documentation]    api-conventions.md 4.3, 5: kaikki neljä kenttää pakollisia; jokainen puuttuva kenttä listataan, value null.
    [Tags]    negative
    ${person}=    Create Person
    ${body}=    Create Dictionary
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    ${fields}=    Validation Error Should Have Fields    ${resp}    4
    Error Field Should Be    ${fields}    first_name    ${None}    ${MSG_FN_REQUIRED}
    Error Field Should Be    ${fields}    last_name    ${None}    ${MSG_LN_REQUIRED}
    Error Field Should Be    ${fields}    birth_year    ${None}    ${MSG_BY_REQUIRED}
    Error Field Should Be    ${fields}    city    ${None}    ${MSG_CITY_REQUIRED}

Update With All Fields Invalid Returns Every Field Error
    [Documentation]    api-conventions.md 5: fields sisältää jokaisen virheellisen kentän arvoineen
    ...    (merkkijonot trimmattuina, " " -> "").
    [Tags]    negative
    ${person}=    Create Person
    ${body}=    Person Body    ${SPACE}    O'Brien    abc    ${EMPTY}
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    ${fields}=    Validation Error Should Have Fields    ${resp}    4
    Error Field Should Be    ${fields}    first_name    ${EMPTY}    ${MSG_FN_REQUIRED}
    Error Field Should Be    ${fields}    last_name    O'Brien    ${MSG_LN_CHARS}
    Error Field Should Be    ${fields}    birth_year    abc    ${MSG_BY_RANGE}
    Error Field Should Be    ${fields}    city    ${EMPTY}    ${MSG_CITY_REQUIRED}

Failed Update Does Not Change Person
    [Documentation]    api-conventions.md 4.3: validointivirhe (422) ei muuta tallennettuja tietoja.
    [Tags]    negative
    ${person}=    Create Person    ${TAG}    ${TAG}    ${DEFAULT_BIRTH_YEAR}    ${CITY}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${body}=    Person Body    ${TAG}Muutettu    ${TAG}    ${1850}    ${CITY}
    ${resp}=    Update Person Request    ${nro}    ${body}
    Status Should Be    422    ${resp}
    ${found}=    Find Person By Number    ${nro}
    Should Be Equal    ${found}    ${person}

Update With Invalid Json Body Returns 400
    [Documentation]    api-conventions.md 3, 5: runko ei ole kelvollista JSONia -> 400 BAD_REQUEST "Invalid request body.", fields [].
    [Tags]    negative
    ${person}=    Create Person
    ${resp}=    Send Raw Json Body    PUT    ${PERSONS}/${person}[customer_number]    {"first_name": "${TAG}",,}
    Bad Request Body Error Should Be    ${resp}
    ${found}=    Find Person By Number    ${person}[customer_number]
    Should Be Equal    ${found}    ${person}

Update With Array Body Returns 400
    [Documentation]    api-conventions.md 4.3, 5: runko ei ole JSON-objekti (taulukko []) -> 400 BAD_REQUEST
    ...    "Invalid request body.", fields []; tietoja ei muuteta.
    [Tags]    negative
    ${person}=    Create Person
    ${resp}=    Send Raw Json Body    PUT    ${PERSONS}/${person}[customer_number]    []
    Bad Request Body Error Should Be    ${resp}
    ${found}=    Find Person By Number    ${person}[customer_number]
    Should Be Equal    ${found}    ${person}

Update With Deeply Nested Json Body Returns 400
    [Documentation]    api-conventions.md 4.3, 5: olemassa olevalle henkilölle syvästi sisäkkäinen runko (2000 sisäkkäistä
    ...    taulukkoa) -> 400 BAD_REQUEST "Invalid request body.", fields [] (ei 500); tietoja ei muuteta.
    [Tags]    negative
    ${person}=    Create Person
    ${raw}=    Deeply Nested Json Body    ${2000}
    ${resp}=    Send Raw Json Body    PUT    ${PERSONS}/${person}[customer_number]    ${raw}
    Bad Request Body Error Should Be    ${resp}
    ${found}=    Find Person By Number    ${person}[customer_number]
    Should Be Equal    ${found}    ${person}
