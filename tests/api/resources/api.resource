*** Settings ***
Documentation       Yhteiset avainsanat ja muuttujat asiakasrekisterin rajapintatesteille.
...                 Speksit: specs/api-conventions.md, specs/requirements.md luvut 2-4,
...                 specs/testing-standards.md luku 4.
...
...                 Testidata yksilöidään ajokohtaisella tunnisteella ${TAG} (Rftest + 8 kirjainta),
...                 ja jokainen luotu henkilö kirjataan listaan ${CREATED_PERSONS}, josta
...                 Suite Teardown poistaa ne (testing-standards.md 4.4).

Library             Collections
Library             String
Library             RequestsLibrary


*** Variables ***
${BASE_URL}             http://127.0.0.1:8001
${SESSION}              api
${PERSONS}              /api/v1/persons
${MSG_VALIDATION}       Validation failed.
${MSG_BAD_SEARCH}       Invalid search parameter.
${MSG_BAD_BODY}         Invalid request body.
${MSG_FN_REQUIRED}      First name is required.
${MSG_LN_REQUIRED}      Last name is required.
${MSG_BY_REQUIRED}      Birth year is required.
${MSG_CITY_REQUIRED}    City is required.
${MSG_FN_LENGTH}        First name must be at most 30 characters.
${MSG_LN_LENGTH}        Last name must be at most 30 characters.
${MSG_FN_CHARS}         First name may only contain letters and hyphens.
${MSG_LN_CHARS}         Last name may only contain letters and hyphens.
${MSG_BY_RANGE}         Birth year must be an integer between 1900 and 2100.
${MSG_CITY_LENGTH}      City must be at most 50 characters.
${MSG_BY_SEARCH}        Birth year must be an integer.
${CUSTOMER_NUMBER_RE}   ^[1-9][0-9]{7}$


*** Keywords ***
# ---------------------------------------------------------------------------
# Suite setup ja teardown
# ---------------------------------------------------------------------------
Initialize Api Suite
    [Documentation]    Luo HTTP-session ja ajokohtaisen tunnisteen (testing-standards.md 4.4).
    Create Session    ${SESSION}    ${BASE_URL}    disable_warnings=1
    ${letters}=    Generate Random String    8    [LOWER]
    Set Suite Variable    ${TAG}    Rftest${letters}
    ${upper}=    Convert To Upper Case    ${TAG}
    ${lower}=    Convert To Lower Case    ${TAG}
    Set Suite Variable    ${TAG_UPPER}    ${upper}
    Set Suite Variable    ${TAG_LOWER}    ${lower}
    Set Suite Variable    ${CITY}    ${TAG} City
    ${created}=    Create List
    Set Suite Variable    ${CREATED_PERSONS}    ${created}
    # Ikäsäännön syntymävuodet lasketaan kuluvasta vuodesta, jotta testit eivät vanhene (requirements.md 5.5.1).
    Set Suite Variable    ${CURRENT_YEAR}    ${{datetime.date.today().year}}
    # Oletussyntymävuosi (ikä 48, vuonna 2026 = 1978): muokattavat henkilöt pysyvät alle 65-vuotiaina.
    Set Suite Variable    ${DEFAULT_BIRTH_YEAR}    ${{int($CURRENT_YEAR) - 48}}

Cleanup Api Suite
    [Documentation]    Poistaa kaikki tämän suiten luomat henkilöt, myös jos testit epäonnistuivat.
    ...    Varmistuksena haetaan vielä ajokohtaisella tunnisteella ja poistetaan osumat.
    FOR    ${nro}    IN    @{CREATED_PERSONS}
        Run Keyword And Ignore Error    DELETE On Session    ${SESSION}    ${PERSONS}/${nro}    expected_status=any
    END
    Run Keyword And Ignore Error    Delete Persons Found By    first_name    ${TAG}
    Run Keyword And Ignore Error    Delete Persons Found By    last_name    ${TAG}
    Run Keyword And Ignore Error    Delete Persons Found By    city    ${CITY}
    Delete All Sessions

Delete Persons Found By
    [Documentation]    Poistaa henkilöt, jotka löytyvät tarkalla haulla ajokohtaisesta tunnisteesta.
    [Arguments]    ${param}    ${value}
    &{params}=    Create Dictionary    ${param}=${value}
    ${resp}=    GET On Session    ${SESSION}    ${PERSONS}    params=${params}    expected_status=any
    IF    ${resp.status_code} != 200    RETURN
    FOR    ${person}    IN    @{resp.json()}
        IF    $TAG in $person['first_name'] or $TAG in $person['last_name'] or $TAG in $person['city']
            DELETE On Session    ${SESSION}    ${PERSONS}/${person}[customer_number]    expected_status=any
        END
    END

Register Created Person
    [Documentation]    Kirjaa luodun henkilön poistettavaksi Suite Teardownissa.
    [Arguments]    ${resp}
    IF    ${resp.status_code} == 201
        ${body}=    Set Variable    ${resp.json()}
        IF    isinstance($body, dict) and 'customer_number' in $body
            Append To List    ${CREATED_PERSONS}    ${body}[customer_number]
        END
    END

# ---------------------------------------------------------------------------
# Pyynnöt
# ---------------------------------------------------------------------------
Person Body
    [Documentation]    Palauttaa henkilön pyyntörungon. Oletuksena kelvollinen henkilö ajokohtaisella tunnisteella.
    [Arguments]    ${first_name}=${TAG}    ${last_name}=${TAG}    ${birth_year}=${DEFAULT_BIRTH_YEAR}    ${city}=${CITY}
    &{body}=    Create Dictionary
    ...    first_name=${first_name}
    ...    last_name=${last_name}
    ...    birth_year=${birth_year}
    ...    city=${city}
    RETURN    ${body}

Body Without Field
    [Documentation]    Palauttaa kelvollisen pyyntörungon, josta annettu kenttä puuttuu.
    [Arguments]    ${field}
    ${body}=    Person Body
    Remove From Dictionary    ${body}    ${field}
    RETURN    ${body}

Body With Field
    [Documentation]    Palauttaa kelvollisen pyyntörungon, jossa yhden kentän arvo on korvattu.
    [Arguments]    ${field}    ${value}
    ${body}=    Person Body
    Set To Dictionary    ${body}    ${field}=${value}
    RETURN    ${body}

Create Person Request
    [Documentation]    POST /api/v1/persons. Ei tarkista statusta. Onnistunut luonti kirjataan siivottavaksi.
    [Arguments]    ${body}
    ${resp}=    POST On Session    ${SESSION}    ${PERSONS}    json=${body}    expected_status=any
    Register Created Person    ${resp}
    RETURN    ${resp}

Create Person
    [Documentation]    Luo henkilön, odottaa 201 ja palauttaa vastausrungon.
    [Arguments]    ${first_name}=${TAG}    ${last_name}=${TAG}    ${birth_year}=${DEFAULT_BIRTH_YEAR}    ${city}=${CITY}
    ${body}=    Person Body    ${first_name}    ${last_name}    ${birth_year}    ${city}
    ${resp}=    Create Person Request    ${body}
    Status Should Be    201    ${resp}
    RETURN    ${resp.json()}

Search Persons
    [Documentation]    GET /api/v1/persons annetuilla hakuparametreilla. Ei tarkista statusta.
    [Arguments]    &{params}
    ${resp}=    GET On Session    ${SESSION}    ${PERSONS}    params=${params}    expected_status=any
    RETURN    ${resp}

Update Person Request
    [Documentation]    PUT /api/v1/persons/{customer_number}. Ei tarkista statusta.
    [Arguments]    ${nro}    ${body}
    ${resp}=    PUT On Session    ${SESSION}    ${PERSONS}/${nro}    json=${body}    expected_status=any
    RETURN    ${resp}

Delete Person Request
    [Documentation]    DELETE /api/v1/persons/{customer_number}. Ei tarkista statusta.
    [Arguments]    ${nro}
    ${resp}=    DELETE On Session    ${SESSION}    ${PERSONS}/${nro}    expected_status=any
    RETURN    ${resp}

Send Raw Json Body
    [Documentation]    Lähettää raakarungon (esim. rikkinäisen JSONin tai taulukon ``[]``)
    ...    Content-Type: application/json -otsakkeella.
    [Arguments]    ${method}    ${path}    ${raw}
    &{headers}=    Create Dictionary    Content-Type=application/json
    ${resp}=    Run Keyword    ${method} On Session    ${SESSION}    ${path}
    ...    data=${raw}    headers=${headers}    expected_status=any
    Register Created Person    ${resp}
    RETURN    ${resp}

Get Deleted Customer Number
    [Documentation]    Luo henkilön ja poistaa sen. Palauttaa asiakasnumeron, jota ei varmasti ole olemassa.
    ${person}=    Create Person
    ${resp}=    Delete Person Request    ${person}[customer_number]
    Status Should Be    204    ${resp}
    RETURN    ${person}[customer_number]

Birth Year For Age
    [Documentation]    requirements.md 5.5.1: palauttaa syntymävuoden, jolla ``kuluva vuosi - syntymävuosi = ${age}``.
    [Arguments]    ${age}
    RETURN    ${{int($CURRENT_YEAR) - int($age)}}

Create Person Aged
    [Documentation]    Luo henkilön, jonka ikä ikäsäännön laskutavalla on ${age} (requirements.md 5.5.1),
    ...    odottaa 201 ja palauttaa vastausrungon.
    [Arguments]    ${age}    ${first_name}=${TAG}    ${last_name}=${TAG}    ${city}=${CITY}
    ${year}=    Birth Year For Age    ${age}
    ${person}=    Create Person    ${first_name}    ${last_name}    ${year}    ${city}
    RETURN    ${person}

# ---------------------------------------------------------------------------
# Tarkistukset: henkilöresurssi
# ---------------------------------------------------------------------------
Response Should Be Json
    [Arguments]    ${resp}
    Dictionary Should Contain Key    ${resp.headers}    Content-Type
    Should Start With    ${resp.headers}[Content-Type]    application/json

Value Should Be Exactly
    [Documentation]    Vertaa arvoa ja tyyppiä (esim. 1850 ei ole "1850", 1978.0 ei ole 1978 eikä True ole 1).
    ...    api-conventions.md 5: value palautetaan alkuperäisenä tyyppinä, merkkijonot trimmattuina.
    [Arguments]    ${actual}    ${expected}    ${what}=value
    Should Be True    type($actual) is type($expected) and $actual == $expected
    ...    msg=${what}: expected ${expected} (${{type($expected).__name__}}), got ${actual} (${{type($actual).__name__}})

Person Structure Should Be Valid
    [Documentation]    api-conventions.md 2, requirements.md 2.2: täsmälleen viisi kenttää, asiakasnumero
    ...    8-numeroinen merkkijono ilman etunollia, birth_year kokonaisluku.
    [Arguments]    ${person}
    Should Be True    isinstance($person, dict)    msg=Person is not a JSON object: ${person}
    ${keys}=    Evaluate    sorted($person.keys())
    ${expected}=    Evaluate    sorted(['customer_number', 'first_name', 'last_name', 'birth_year', 'city'])
    Lists Should Be Equal    ${keys}    ${expected}
    Should Be True    isinstance($person['customer_number'], str)    msg=customer_number is not a string
    Should Match Regexp    ${person}[customer_number]    ${CUSTOMER_NUMBER_RE}
    Should Be True    isinstance($person['first_name'], str)    msg=first_name is not a string
    Should Be True    isinstance($person['last_name'], str)    msg=last_name is not a string
    Should Be True    isinstance($person['city'], str)    msg=city is not a string
    Should Be True    isinstance($person['birth_year'], int) and not isinstance($person['birth_year'], bool)
    ...    msg=birth_year is not an integer

Person Should Be
    [Documentation]    Tarkistaa rakenteen ja kenttien arvot sanatarkasti.
    [Arguments]    ${person}    ${first_name}    ${last_name}    ${birth_year}    ${city}    ${customer_number}=${None}
    Person Structure Should Be Valid    ${person}
    Value Should Be Exactly    ${person}[first_name]    ${first_name}    first_name
    Value Should Be Exactly    ${person}[last_name]    ${last_name}    last_name
    Value Should Be Exactly    ${person}[birth_year]    ${birth_year}    birth_year
    Value Should Be Exactly    ${person}[city]    ${city}    city
    IF    $customer_number is not None
        Value Should Be Exactly    ${person}[customer_number]    ${customer_number}    customer_number
    END

Find Person By Number
    [Documentation]    Hakee henkilön asiakasnumerolla ja palauttaa sen. Odottaa täsmälleen yhden osuman.
    [Arguments]    ${nro}
    ${resp}=    Search Persons    customer_number=${nro}
    Status Should Be    200    ${resp}
    ${list}=    Set Variable    ${resp.json()}
    Length Should Be    ${list}    1
    RETURN    ${list}[0]

Person Should Not Exist
    [Documentation]    Asiakasnumerohaku palauttaa tyhjän listan.
    [Arguments]    ${nro}
    ${resp}=    Search Persons    customer_number=${nro}
    Status Should Be    200    ${resp}
    Should Be Empty    ${resp.json()}

Search Result Numbers Should Be
    [Documentation]    Tarkistaa, että hakuvastaus on 200 ja sisältää täsmälleen annetut asiakasnumerot
    ...    nousevassa järjestyksessä (api-conventions.md 4.2).
    [Arguments]    ${resp}    @{expected_numbers}
    Status Should Be    200    ${resp}
    Response Should Be Json    ${resp}
    ${list}=    Set Variable    ${resp.json()}
    Should Be True    isinstance($list, list)    msg=Search response is not a JSON array: ${list}
    ${actual}=    Create List
    FOR    ${person}    IN    @{list}
        Person Structure Should Be Valid    ${person}
        Append To List    ${actual}    ${person}[customer_number]
    END
    ${expected}=    Evaluate    sorted($expected_numbers, key=int)
    Lists Should Be Equal    ${actual}    ${expected}

# ---------------------------------------------------------------------------
# Tarkistukset: virhevastaukset (api-conventions.md 5)
# ---------------------------------------------------------------------------
Error Response Should Be
    [Documentation]    Tarkistaa yhtenäisen virhemuodon: {"error": {"code", "message", "fields"}}.
    ...    Palauttaa fields-listan.
    [Arguments]    ${resp}    ${status}    ${code}    ${message}
    Status Should Be    ${status}    ${resp}
    Response Should Be Json    ${resp}
    ${body}=    Set Variable    ${resp.json()}
    Should Be True    isinstance($body, dict)    msg=Error body is not a JSON object: ${body}
    ${top_keys}=    Evaluate    sorted($body.keys())
    ${expected_top}=    Create List    error
    Lists Should Be Equal    ${top_keys}    ${expected_top}
    ${error}=    Set Variable    ${body}[error]
    ${keys}=    Evaluate    sorted($error.keys())
    ${expected_keys}=    Evaluate    sorted(['code', 'message', 'fields'])
    Lists Should Be Equal    ${keys}    ${expected_keys}
    Value Should Be Exactly    ${error}[code]    ${code}    code
    Value Should Be Exactly    ${error}[message]    ${message}    message
    Should Be True    isinstance($error['fields'], list)    msg=fields is not a list
    FOR    ${entry}    IN    @{error}[fields]
        ${entry_keys}=    Evaluate    sorted($entry.keys())
        ${expected_entry_keys}=    Evaluate    sorted(['field', 'value', 'message'])
        Lists Should Be Equal    ${entry_keys}    ${expected_entry_keys}
    END
    RETURN    ${error}[fields]

Validation Error Should Have Fields
    [Documentation]    422 VALIDATION_ERROR, jossa on täsmälleen ${count} fields-riviä. Palauttaa fields-listan.
    [Arguments]    ${resp}    ${count}
    ${fields}=    Error Response Should Be    ${resp}    422    VALIDATION_ERROR    ${MSG_VALIDATION}
    Length Should Be    ${fields}    ${count}
    RETURN    ${fields}

Get Error Field
    [Arguments]    ${fields}    ${field}
    ${matches}=    Create List
    FOR    ${entry}    IN    @{fields}
        IF    $entry.get('field') == $field    Append To List    ${matches}    ${entry}
    END
    Length Should Be    ${matches}    1    msg=Expected exactly one error entry for '${field}' in ${fields}
    RETURN    ${matches}[0]

Error Field Should Be
    [Documentation]    fields-listassa on rivi kentälle ${field}, jonka value ja message ovat sanatarkasti odotetut.
    [Arguments]    ${fields}    ${field}    ${value}    ${message}
    ${entry}=    Get Error Field    ${fields}    ${field}
    Value Should Be Exactly    ${entry}[message]    ${message}    message of ${field}
    Value Should Be Exactly    ${entry}[value]    ${value}    value of ${field}

Single Field Validation Error Should Be
    [Documentation]    422, jossa on täsmälleen yksi virheellinen kenttä odotetulla arvolla ja viestillä.
    [Arguments]    ${resp}    ${field}    ${value}    ${message}
    ${fields}=    Validation Error Should Have Fields    ${resp}    1
    Error Field Should Be    ${fields}    ${field}    ${value}    ${message}

Not Found Error Should Be
    [Documentation]    404 NOT_FOUND, viesti sanatarkasti asiakasnumerolla, fields tyhjä (api-conventions.md 5).
    [Arguments]    ${resp}    ${nro}
    ${fields}=    Error Response Should Be    ${resp}    404    NOT_FOUND
    ...    Customer ${nro} was not found. It may have been deleted by another user.
    Should Be Empty    ${fields}

Forbidden Error Should Be
    [Documentation]    403 FORBIDDEN, viesti sanatarkasti asiakasnumerolla, fields tyhjä (api-conventions.md 4.3, 5).
    [Arguments]    ${resp}    ${nro}
    ${fields}=    Error Response Should Be    ${resp}    403    FORBIDDEN
    ...    Customer ${nro} cannot be edited because the person is 65 years or older.
    Should Be Empty    ${fields}

Person Should Be Unchanged
    [Documentation]    Asiakasnumerohaku palauttaa henkilön täsmälleen alkuperäisin tiedoin.
    [Arguments]    ${person}
    ${found}=    Find Person By Number    ${person}[customer_number]
    Should Be Equal    ${found}    ${person}

Bad Request Body Error Should Be
    [Documentation]    400 BAD_REQUEST "Invalid request body.", fields tyhjä.
    [Arguments]    ${resp}
    ${fields}=    Error Response Should Be    ${resp}    400    BAD_REQUEST    ${MSG_BAD_BODY}
    Should Be Empty    ${fields}

# ---------------------------------------------------------------------------
# Testidatan apuavainsanat
# ---------------------------------------------------------------------------
Name Of Length
    [Documentation]    Palauttaa ajokohtaisella tunnisteella alkavan, pelkistä kirjaimista koostuvan nimen.
    [Arguments]    ${length}
    ${name}=    Evaluate    ($TAG + 'a' * 100)[:int($length)]
    Should Be Equal As Integers    ${{len($name)}}    ${length}
    RETURN    ${name}

City Of Length
    [Documentation]    Palauttaa ajokohtaisella tunnisteella alkavan paikkakunnan, jonka pituus on ${length}.
    [Arguments]    ${length}
    ${city}=    Evaluate    ($CITY + ' ' + 'x' * 100)[:int($length)]
    Should Be Equal As Integers    ${{len($city)}}    ${length}
    RETURN    ${city}

Deeply Nested Json Body
    [Documentation]    Palauttaa raakarungon, jossa first_name-kentän arvona on ${depth} sisäkkäistä taulukkoa,
    ...    esim. {"first_name": [[...]]}. Syntaktisesti kelvollista JSONia, mutta syvä sisäkkäisyys (R17).
    [Arguments]    ${depth}=${2000}
    ${raw}=    Evaluate    '{"first_name": ' + '[' * int($depth) + ']' * int($depth) + '}'
    RETURN    ${raw}
