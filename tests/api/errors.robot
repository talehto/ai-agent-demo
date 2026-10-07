*** Settings ***
Documentation       Yhtenäinen virhemuoto kaikille virhetyypeille (400, 404, 422).
...                 Tarkistaa, että FastAPIn oletusmuoto ({"detail": ...}) on muunnettu muotoon
...                 {"error": {"code", "message", "fields"}} ja että fields-rivien rakenne on {field, value, message}.
...                 Speksit: api-conventions.md 1, 3, 5.

Resource            resources/api.resource

Suite Setup         Initialize Api Suite
Suite Teardown      Cleanup Api Suite


*** Test Cases ***
Validation Error Uses Unified Format On Create
    [Documentation]    api-conventions.md 5: 422 VALIDATION_ERROR "Validation failed.", fields-rivillä field, value ja message;
    ...    ei FastAPIn detail-kenttää. Esimerkki speksistä: first_name "Matti3" ja birth_year 1850.
    [Tags]    create    negative
    ${body}=    Person Body    Matti3    ${TAG}    ${1850}    ${CITY}
    ${resp}=    Create Person Request    ${body}
    ${fields}=    Validation Error Should Have Fields    ${resp}    2
    Error Field Should Be    ${fields}    first_name    Matti3    ${MSG_FN_CHARS}
    Error Field Should Be    ${fields}    birth_year    ${1850}    ${MSG_BY_RANGE}
    Dictionary Should Not Contain Key    ${resp.json()}    detail

Validation Error Uses Unified Format On Update
    [Documentation]    api-conventions.md 5: 422-muoto on sama myös päivityksessä.
    [Tags]    update    negative
    ${person}=    Create Person
    ${body}=    Person Body    ${TAG}    ${TAG}    ${1850}    ${CITY}
    ${resp}=    Update Person Request    ${person}[customer_number]    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${1850}    ${MSG_BY_RANGE}
    Dictionary Should Not Contain Key    ${resp.json()}    detail

Invalid Request Body Uses Unified Format On Create
    [Documentation]    api-conventions.md 3, 5: rikkinäinen JSON -> 400 BAD_REQUEST "Invalid request body.", fields [] (virhe ei koske kenttää).
    [Tags]    create    negative
    ${resp}=    Send Raw Json Body    POST    ${PERSONS}    not json at all
    Bad Request Body Error Should Be    ${resp}
    Dictionary Should Not Contain Key    ${resp.json()}    detail

Invalid Request Body Uses Unified Format On Update
    [Documentation]    api-conventions.md 3, 5: rikkinäinen JSON päivityksessä -> 400 BAD_REQUEST "Invalid request body.", fields [].
    [Tags]    update    negative
    ${person}=    Create Person
    ${resp}=    Send Raw Json Body    PUT    ${PERSONS}/${person}[customer_number]    {"first_name":
    Bad Request Body Error Should Be    ${resp}
    Dictionary Should Not Contain Key    ${resp.json()}    detail

Invalid Search Parameter Uses Unified Format
    [Documentation]    api-conventions.md 3, 4.2, 5: 400 BAD_REQUEST "Invalid search parameter.", fields-rivissä
    ...    field birth_year ja virheellinen arvo; ei FastAPIn detail-kenttää.
    [Tags]    search    negative
    ${resp}=    Search Persons    first_name=${TAG}    birth_year=19x8
    ${fields}=    Error Response Should Be    ${resp}    400    BAD_REQUEST    ${MSG_BAD_SEARCH}
    Length Should Be    ${fields}    1
    ${entry}=    Get Error Field    ${fields}    birth_year
    Value Should Be Exactly    ${entry}[value]    19x8    value of birth_year
    Dictionary Should Not Contain Key    ${resp.json()}    detail

Not Found Uses Unified Format On Update
    [Documentation]    api-conventions.md 5: 404 NOT_FOUND, viesti asiakasnumerolla, fields [] (virhe ei koske kenttää).
    [Tags]    update    negative
    ${nro}=    Get Deleted Customer Number
    ${body}=    Person Body
    ${resp}=    Update Person Request    ${nro}    ${body}
    Not Found Error Should Be    ${resp}    ${nro}
    Dictionary Should Not Contain Key    ${resp.json()}    detail

Not Found Uses Unified Format On Delete
    [Documentation]    api-conventions.md 5: 404 NOT_FOUND, viesti asiakasnumerolla, fields [].
    [Tags]    delete    negative
    ${nro}=    Get Deleted Customer Number
    ${resp}=    Delete Person Request    ${nro}
    Not Found Error Should Be    ${resp}    ${nro}
    Dictionary Should Not Contain Key    ${resp.json()}    detail
