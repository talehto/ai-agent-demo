*** Settings ***
Documentation       DELETE /api/v1/persons/{customer_number}: pysyvä poisto, 404 ja asiakasnumeron ei-uudelleenkäyttö.
...                 Speksit: api-conventions.md 3, 4.4, 5; requirements.md 2.2, 5.5.1.

Resource            resources/api.resource

Suite Setup         Initialize Api Suite
Suite Teardown      Cleanup Api Suite

Test Tags           delete


*** Test Cases ***
Delete Existing Person Returns 204 Without Body
    [Documentation]    api-conventions.md 3, 4.4: onnistunut poisto palauttaa 204 No Content ilman runkoa.
    [Tags]    positive
    ${person}=    Create Person
    ${resp}=    Delete Person Request    ${person}[customer_number]
    Status Should Be    204    ${resp}
    Should Be Empty    ${resp.content}

Deleted Person Is Removed Permanently
    [Documentation]    api-conventions.md 4.4: poisto on pysyvä (ei soft deletea); henkilö ei enää löydy haulla.
    [Tags]    positive
    ${person}=    Create Person    ${TAG}Poistuva    ${TAG}    ${1978}    ${CITY}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${resp}=    Delete Person Request    ${nro}
    Status Should Be    204    ${resp}
    Person Should Not Exist    ${nro}
    ${resp}=    Search Persons    first_name=${TAG}Poistuva
    Search Result Numbers Should Be    ${resp}

Delete Does Not Affect Other Persons
    [Documentation]    api-conventions.md 4.4: poisto koskee vain kohdehenkilöä.
    [Tags]    positive
    ${keep}=    Create Person    ${TAG}Jaava    ${TAG}    ${1978}    ${CITY}
    ${remove}=    Create Person    ${TAG}Jaava    ${TAG}    ${1978}    ${CITY}
    ${resp}=    Delete Person Request    ${remove}[customer_number]
    Status Should Be    204    ${resp}
    ${resp}=    Search Persons    first_name=${TAG}Jaava
    Search Result Numbers Should Be    ${resp}    ${keep}[customer_number]

Delete Person Aged 65 Returns 204
    [Documentation]    requirements.md 5.5.1; api-conventions.md 4.4: poisto toimii 65 vuotta täyttäneellä kuten muillakin
    ...    (raja-arvo, kuluva vuosi - syntymävuosi = 65) -> 204 ilman runkoa, ja henkilö poistuu.
    [Tags]    positive
    ${person}=    Create Person Aged    ${65}    ${TAG}Seniori
    ${nro}=    Set Variable    ${person}[customer_number]
    ${resp}=    Delete Person Request    ${nro}
    Status Should Be    204    ${resp}
    Should Be Empty    ${resp.content}
    Person Should Not Exist    ${nro}

Delete Person Aged Over 65 Returns 204
    [Documentation]    requirements.md 5.5.1; api-conventions.md 4.4: selvästi yli 65-vuotiaan (syntymävuosi 1900) poisto -> 204.
    [Tags]    positive
    ${person}=    Create Person    ${TAG}Vanhin    ${TAG}    ${1900}    ${CITY}
    ${nro}=    Set Variable    ${person}[customer_number]
    ${resp}=    Delete Person Request    ${nro}
    Status Should Be    204    ${resp}
    Person Should Not Exist    ${nro}

Deleted Customer Number Is Not Reused
    [Documentation]    requirements.md 2.2: poistetun henkilön numeroa ei käytetä uudelleen; seuraava numero on suurempi.
    [Tags]    positive
    ${deleted}=    Get Deleted Customer Number
    ${new}=    Create Person
    Should Not Be Equal    ${new}[customer_number]    ${deleted}
    Should Be True    int($new['customer_number']) > int($deleted)
    Person Should Not Exist    ${deleted}

Delete Already Deleted Person Returns 404
    [Documentation]    api-conventions.md 3, 4.4, 5: jo poistettu henkilö -> 404 NOT_FOUND
    ...    "Customer <numero> was not found. It may have been deleted by another user.", fields [].
    [Tags]    negative
    ${nro}=    Get Deleted Customer Number
    ${resp}=    Delete Person Request    ${nro}
    Not Found Error Should Be    ${resp}    ${nro}

Update After Delete Returns 404
    [Documentation]    api-conventions.md 4.3, 4.4: poistetun henkilön päivitys -> 404 NOT_FOUND.
    [Tags]    negative
    ${nro}=    Get Deleted Customer Number
    ${body}=    Person Body
    ${resp}=    Update Person Request    ${nro}    ${body}
    Not Found Error Should Be    ${resp}    ${nro}

Delete With 7 Digit Customer Number Returns 404
    [Documentation]    api-conventions.md 3, 5: asiakasnumero ei ole 8-numeroinen -> 404 NOT_FOUND.
    [Tags]    negative
    ${resp}=    Delete Person Request    1234567
    Not Found Error Should Be    ${resp}    1234567

Delete With 9 Digit Customer Number Returns 404
    [Documentation]    api-conventions.md 3, 5: asiakasnumero ei ole 8-numeroinen -> 404 NOT_FOUND.
    [Tags]    negative
    ${resp}=    Delete Person Request    123456789
    Not Found Error Should Be    ${resp}    123456789

Delete With Non Numeric Customer Number Returns 404
    [Documentation]    api-conventions.md 3, 5: asiakasnumero ei ole 8-numeroinen (kirjaimia) -> 404 NOT_FOUND.
    [Tags]    negative
    ${resp}=    Delete Person Request    abcdefgh
    Not Found Error Should Be    ${resp}    abcdefgh
