*** Settings ***
Documentation       Lomakkeen kenttävalidointi käyttöliittymässä: säännöt, rajat, trimmaus ja kenttäkohtaiset
...                 englanninkieliset virheet (UI-validointi ja backendin 422-vastaus).
...                 Speksit: requirements.md 3, 3.1, 5.2, 5.5, 5.8, 9 (kohta 2); testing-standards.md 2, 3.4, 5.3.

Resource            resources/ui.resource

Suite Setup         Initialize Ui Suite
Suite Teardown      Cleanup Ui Suite
Test Setup          Reset Ui

Test Tags           validation


*** Test Cases ***
All Fields Empty Show Required Errors
    [Documentation]    requirements.md 3, 3.1, 5.2: kaikki kentät ovat pakollisia; "<Field> is required." kentän alla.
    [Tags]    negative
    Open Add Dialog
    Click    id=form-save-button
    Field Error Should Be    first-name    ${MSG_FN_REQUIRED}
    Field Error Should Be    last-name    ${MSG_LN_REQUIRED}
    Field Error Should Be    birth-year    ${MSG_BY_REQUIRED}
    Field Error Should Be    city    ${MSG_CITY_REQUIRED}
    Person Form Should Stay Open

Whitespace Only Fields Show Required Errors
    [Documentation]    requirements.md 3, 3.1: pelkistä välilyönneistä koostuva arvo on puuttuva arvo.
    [Tags]    negative
    Open Add Dialog
    Fill Person Form    ${SPACE * 3}    ${SPACE * 3}    ${SPACE * 3}    ${SPACE * 3}
    Click    id=form-save-button
    Field Error Should Be    first-name    ${MSG_FN_REQUIRED}
    Field Error Should Be    last-name    ${MSG_LN_REQUIRED}
    Field Error Should Be    birth-year    ${MSG_BY_REQUIRED}
    Field Error Should Be    city    ${MSG_CITY_REQUIRED}
    Person Form Should Stay Open

Single Missing Field Shows Only Its Error And Is Not Saved
    [Documentation]    requirements.md 3.1, 5.2, 9 (kohta 2), testing-standards.md 2: puuttuva kenttä estää tallennuksen,
    ...    ja virhe-elementti renderöidään vain virheelliselle kentälle. requirements.md 3, 3.1: pelkistä välilyönneistä
    ...    koostuva syntymävuosi tulkitaan puuttuvaksi -> "Birth year is required.".
    [Tags]    negative
    [Template]    Invalid Value Should Show Error
    first-name    ${EMPTY}       ${MSG_FN_REQUIRED}
    last-name     ${EMPTY}       ${MSG_LN_REQUIRED}
    birth-year    ${EMPTY}       ${MSG_BY_REQUIRED}
    birth-year    ${SPACE * 3}   ${MSG_BY_REQUIRED}
    city          ${EMPTY}       ${MSG_CITY_REQUIRED}

UI Validates Before Sending
    [Documentation]    requirements.md 5.2: UI validoi kentät ennen lähetystä. Tallennuspyyntöä (POST) ei saa lähteä:
    ...    se todennetaan odottamalla pyynnön vastausta aikarajalla (ei kiinteää viivettä). Varmuuden vuoksi
    ...    lisäyspyyntöön vastattaisiin 503:lla, jolloin lähetetty pyyntö näkyisi myös globaalina virheenä.
    [Tags]    negative
    ${body}=    Error Body    SERVICE_UNAVAILABLE    Unavailable.
    Mock Api Response    POST    503    ${body}
    Open Add Dialog
    Fill Person Form    ${TAG}3    ${TAG}    1978    ${CITY}
    No Save Request Should Be Sent    id=form-save-button
    Only Field Error Should Be    first-name    ${MSG_FN_CHARS}
    Get Element Count    id=error-message    ==    0
    Person Form Should Stay Open

First Name Of 31 Characters Is Rejected
    [Documentation]    requirements.md 3, 3.1: nimi on 1–30 merkkiä; 31 merkkiä -> "First name must be at most 30 characters.".
    [Tags]    negative
    ${name}=    Name Of Length    31
    Invalid Value Should Show Error    first-name    ${name}    ${MSG_FN_LENGTH}

Last Name Of 31 Characters Is Rejected
    [Documentation]    requirements.md 3, 3.1: 31 merkkiä -> "Last name must be at most 30 characters.".
    [Tags]    negative
    ${name}=    Name Of Length    31
    Invalid Value Should Show Error    last-name    ${name}    ${MSG_LN_LENGTH}

Names Of 30 Characters Are Accepted
    [Documentation]    requirements.md 3: 30 merkkiä on sallittu yläraja etu- ja sukunimelle.
    [Tags]    positive
    ${name}=    Name Of Length    30
    ${nro}=    Create Person In Ui    ${name}    ${name}    1978    ${CITY}
    Api Person Should Be    ${nro}    ${name}    ${name}    1978    ${CITY}

Minimum Length Values Are Accepted
    [Documentation]    requirements.md 3: alaraja on 1 merkki trimmauksen jälkeen; yhden kirjaimen etunimi (ä) ja
    ...    yhden merkin paikkakunta (7) hyväksytään. Siivous asiakasnumeron kautta.
    [Tags]    positive
    ${nro}=    Create Person In Ui    ä    ${TAG}    1978    7
    Api Person Should Be    ${nro}    ä    ${TAG}    1978    7

Names Are Trimmed Before Length Check
    [Documentation]    requirements.md 3: trimmaus tehdään ennen validointia; 30 merkkiä + välilyönnit hyväksytään
    ...    ja tallennetaan trimmattuna.
    [Tags]    positive
    ${name}=    Name Of Length    30
    ${nro}=    Create Person In Ui    ${SPACE * 2}${name}${SPACE * 2}    ${SPACE}${name}${SPACE}    1978    ${CITY}
    Api Person Should Be    ${nro}    ${name}    ${name}    1978    ${CITY}

First Name With Invalid Characters Is Rejected
    [Documentation]    requirements.md 3, 3.1: vain kirjaimet ja väliviiva; välilyönti, heittomerkki, numerot ja muut
    ...    erikoismerkit eivät kelpaa, ja arvossa on oltava vähintään yksi kirjain.
    [Tags]    negative
    [Template]    Invalid Value Should Show Error
    first-name    ${TAG}3              ${MSG_FN_CHARS}
    first-name    ${TAG} Ville         ${MSG_FN_CHARS}
    first-name    ${TAG}'a             ${MSG_FN_CHARS}
    first-name    ${TAG}_a             ${MSG_FN_CHARS}
    first-name    ${TAG}!              ${MSG_FN_CHARS}
    first-name    -                    ${MSG_FN_CHARS}
    first-name    ---                  ${MSG_FN_CHARS}

Last Name With Invalid Characters Is Rejected
    [Documentation]    requirements.md 3, 3.1: sukunimen merkkisäännöt ovat samat kuin etunimen.
    [Tags]    negative
    [Template]    Invalid Value Should Show Error
    last-name    ${TAG}3              ${MSG_LN_CHARS}
    last-name    ${TAG} Virta         ${MSG_LN_CHARS}
    last-name    O'${TAG}             ${MSG_LN_CHARS}
    last-name    ${TAG}.              ${MSG_LN_CHARS}
    last-name    -                    ${MSG_LN_CHARS}

Unicode Letters And Hyphens Are Accepted
    [Documentation]    requirements.md 3: Unicode-kirjaimet (ä, ö, å, é, ñ, ø, ü) ja väliviiva kelpaavat nimiin.
    [Tags]    positive
    ${nro}=    Create Person In Ui    ${TAG}-éñøü    ${TAG}äöå-ÄÖÅ    1978    ${CITY}
    Api Person Should Be    ${nro}    ${TAG}-éñøü    ${TAG}äöå-ÄÖÅ    1978    ${CITY}

Birth Year Out Of Range Is Rejected
    [Documentation]    requirements.md 3, 3.1: syntymävuosi 1900–2100; 1899 ja 2101 -> "Birth year must be an integer
    ...    between 1900 and 2100.".
    [Tags]    negative
    [Template]    Invalid Value Should Show Error
    birth-year    1899     ${MSG_BY_RANGE}
    birth-year    2101     ${MSG_BY_RANGE}
    birth-year    0        ${MSG_BY_RANGE}
    birth-year    -1978    ${MSG_BY_RANGE}

Birth Year That Is Not An Integer Is Rejected
    [Documentation]    requirements.md 3, 3.1: desimaaliluku (myös 1978.0), teksti tai totuusarvo on virheellinen.
    [Tags]    negative
    [Template]    Invalid Value Should Show Error
    birth-year    1978.5    ${MSG_BY_RANGE}
    birth-year    1978.0    ${MSG_BY_RANGE}
    birth-year    1978,5    ${MSG_BY_RANGE}
    birth-year    abc       ${MSG_BY_RANGE}
    birth-year    19x8      ${MSG_BY_RANGE}
    birth-year    true      ${MSG_BY_RANGE}

Birth Year Boundaries Are Accepted
    [Documentation]    requirements.md 3: rajat 1900 ja 2100 kuuluvat sallittuun väliin.
    [Tags]    positive
    ${first}=    Create Person In Ui    ${TAG}Raja    ${TAG}Alaraja    1900    ${CITY}
    Api Person Should Be    ${first}    ${TAG}Raja    ${TAG}Alaraja    1900    ${CITY}
    ${second}=    Create Person In Ui    ${TAG}Raja    ${TAG}Ylaraja    2100    ${CITY}
    Api Person Should Be    ${second}    ${TAG}Raja    ${TAG}Ylaraja    2100    ${CITY}

City Of 51 Characters Is Rejected
    [Documentation]    requirements.md 3, 3.1: paikkakunta 1–50 merkkiä; 51 -> "City must be at most 50 characters.".
    [Tags]    negative
    ${city}=    City Of Length    51
    Invalid Value Should Show Error    city    ${city}    ${MSG_CITY_LENGTH}

City Of 50 Characters With Digits And Spaces Is Accepted
    [Documentation]    requirements.md 3: paikkakunta on vapaata tekstiä, 50 merkkiä sallitaan, myös numerot ja välilyönnit.
    [Tags]    positive
    ${city}=    City Of Length    50
    ${nro}=    Create Person In Ui    ${TAG}Kaupunki    ${TAG}Kaupunki    1978    ${city}
    Api Person Should Be    ${nro}    ${TAG}Kaupunki    ${TAG}Kaupunki    1978    ${city}

City Accepts Any Characters
    [Documentation]    requirements.md 3: paikkakunnassa kaikki merkit sallitaan.
    [Tags]    positive
    ${city}=    Set Variable    ${CITY} 00100 St. Mary's & Åäö-é/2
    ${nro}=    Create Person In Ui    ${TAG}Merkit    ${TAG}Merkit    1978    ${city}
    Api Person Should Be    ${nro}    ${TAG}Merkit    ${TAG}Merkit    1978    ${city}

Several Invalid Fields Show All Errors
    [Documentation]    requirements.md 3.1, 5.2: jokainen virheellinen kenttä saa oman virheensä kentän alle.
    [Tags]    negative
    ${long_city}=    City Of Length    51
    ${long_name}=    Name Of Length    31
    Open Add Dialog
    Fill Person Form    ${TAG}3    ${long_name}    2101    ${long_city}
    Click    id=form-save-button
    Field Error Should Be    first-name    ${MSG_FN_CHARS}
    Field Error Should Be    last-name    ${MSG_LN_LENGTH}
    Field Error Should Be    birth-year    ${MSG_BY_RANGE}
    Field Error Should Be    city    ${MSG_CITY_LENGTH}
    Person Form Should Stay Open
    Api Should Find No Persons    first_name=${TAG}3

Backend 422 Errors Are Shown Under Fields On Create
    [Documentation]    requirements.md 5.2, 5.8, 9 (kohta 2): jos backend palauttaa 422, kunkin fields-rivin viesti
    ...    näytetään vastaavan kentän alla. 422-vastaus tuotetaan reitityksellä, koska UI-validointi estää
    ...    virheellisten arvojen lähettämisen oikealle backendille (testing-standards.md 5.3).
    [Tags]    negative
    ${body}=    Validation Error Body For First Name And City
    Mock Api Response    POST    422    ${body}
    Open Add Dialog
    Fill Person Form    ${TAG}Backend    ${TAG}Backend    1978    ${CITY}
    Click    id=form-save-button
    Field Error Should Be    first-name    ${MSG_FN_CHARS}
    Field Error Should Be    city    ${MSG_CITY_LENGTH}
    Field Error Should Not Exist    last-name
    Field Error Should Not Exist    birth-year
    Person Form Should Stay Open

Backend 422 Errors Are Shown Under Fields On Edit
    [Documentation]    requirements.md 5.5, 5.8: muokkauksessa backendin 422-virheet näytetään kuten lisäyksessä.
    [Tags]    negative
    ${p}=    Api Create Person    ${TAG}Muokattava    ${TAG}Muokattava    ${EDITABLE_YEAR}    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    customer_number=${nro}
    ${body}=    Validation Error Body For First Name And City
    Mock Api Response    PUT    422    ${body}
    Open Edit Dialog    ${nro}
    Fill Text    id=form-first-name    ${TAG}Uusinimi
    Click    id=form-save-button
    Field Error Should Be    first-name    ${MSG_FN_CHARS}
    Field Error Should Be    city    ${MSG_CITY_LENGTH}
    Field Error Should Not Exist    last-name
    Field Error Should Not Exist    birth-year
    Person Form Should Stay Open
    Api Person Should Be    ${nro}    ${TAG}Muokattava    ${TAG}Muokattava    ${EDITABLE_YEAR}    ${CITY}


*** Keywords ***
Invalid Value Should Show Error
    [Documentation]    Avaa lisäysdialogin, täyttää muut kentät kelvollisesti ja yhden kentän annetulla arvolla.
    ...    Tarkistaa, että vain kyseisen kentän alla on odotettu virhe, dialogi pysyy auki eikä henkilöä tallenneta.
    [Arguments]    ${field}    ${value}    ${message}
    Reset Ui
    # Yksilöllinen paikkakunta, jolla varmistetaan rajapinnasta, ettei mitään tallennettu.
    ${marker}=    Generate Random String    6    [LOWER]
    &{values}=    Create Dictionary    first-name=${TAG}Validi    last-name=${TAG}Validi    birth-year=1978
    ...    city=${CITY} ${marker}
    Set To Dictionary    ${values}    ${field}=${value}
    Open Add Dialog
    Fill Person Form    ${values}[first-name]    ${values}[last-name]    ${values}[birth-year]    ${values}[city]
    Click    id=form-save-button
    Only Field Error Should Be    ${field}    ${message}
    Person Form Should Stay Open
    Get Element Count    id=created-customer-number    ==    0
    IF    $field == 'city'
        Api Should Find No Persons    last_name=${TAG}Validi    birth_year=1978
    ELSE
        Api Should Find No Persons    city=${CITY} ${marker}
    END

Validation Error Body For First Name And City
    [Documentation]    api-conventions.md 5: 422 VALIDATION_ERROR, jossa kentät first_name ja city.
    ${fn}=    Create Dictionary    field=first_name    value=${TAG}Backend    message=${MSG_FN_CHARS}
    ${city}=    Create Dictionary    field=city    value=${CITY}    message=${MSG_CITY_LENGTH}
    ${body}=    Error Body    VALIDATION_ERROR    Validation failed.    ${fn}    ${city}
    RETURN    ${body}
