*** Settings ***
Documentation       GET /api/v1/persons: haun säännöt (tarkka osuma, kirjainkoko, ä/ö/å, JA-ehto, trimmaus,
...                 tyhjä haku, järjestys) ja virheellinen hakuparametri.
...                 Speksit: api-conventions.md 4.2, 3, 5; requirements.md 4.
...                 Kaikki haut rajataan ajokohtaiseen tunnisteeseen ${TAG} (testing-standards.md 4.4).

Resource            resources/api.resource

Suite Setup         Create Search Test Data
Suite Teardown      Cleanup Api Suite

Test Tags           search


*** Test Cases ***
# ---------------------------------------------------------------------------
# Tarkka osuma ja tulosten rakenne
# ---------------------------------------------------------------------------
Search By First Name Returns Exact Matches Sorted By Customer Number
    [Documentation]    api-conventions.md 4.2; requirements.md 4: tarkka osuma etunimeen, kaikki osumat,
    ...    järjestys asiakasnumeron mukaan nousevasti. ${FN2} (= ${FN} + jatko) ei saa osua.
    [Tags]    positive
    ${resp}=    Search Persons    first_name=${FN}
    Search Result Numbers Should Be    ${resp}    ${P1}    ${P2}    ${P3}

Search Result Contains Full Person Data
    [Documentation]    api-conventions.md 4.2, 2: vastaus on lista henkilöresursseja kaikkine kenttineen.
    [Tags]    positive
    ${resp}=    Search Persons    customer_number=${P3}
    Search Result Numbers Should Be    ${resp}    ${P3}
    Person Should Be    ${resp.json()}[0]    ${FN}    ${LN_NORDIC}    ${1978}    ${CITY_A}    ${P3}

Search By Customer Number Is Exact Match
    [Documentation]    api-conventions.md 4.2; requirements.md 4: asiakasnumero on tarkka osuma.
    [Tags]    positive
    ${resp}=    Search Persons    customer_number=${P2}
    Search Result Numbers Should Be    ${resp}    ${P2}

Search By Partial Customer Number Returns Empty List
    [Documentation]    api-conventions.md 4.2; requirements.md 4: asiakasnumeron osittainen osuma ei riitä.
    [Tags]    negative
    ${partial}=    Evaluate    $P2[:7]
    ${resp}=    Search Persons    customer_number=${partial}
    Search Result Numbers Should Be    ${resp}

Search By Non Numeric Customer Number Returns Empty List
    [Documentation]    api-conventions.md 4.2: hakuparametreille ei tehdä muuta validointia kuin birth_year-kokonaislukutarkistus,
    ...    joten ei-numeerinen asiakasnumero palauttaa 200 ja tyhjän listan.
    [Tags]    negative
    ${resp}=    Search Persons    customer_number=abc
    Search Result Numbers Should Be    ${resp}

Partial First Name Does Not Match
    [Documentation]    api-conventions.md 4.2; requirements.md 4: osittainen osuma ei riitä (alkuosa ei löydä).
    [Tags]    negative
    ${partial}=    Evaluate    $FN[:-2]
    ${resp}=    Search Persons    first_name=${partial}
    Search Result Numbers Should Be    ${resp}

Partial Last Name Does Not Match
    [Documentation]    requirements.md 4: "Virt" ei löydä Virtasta.
    [Tags]    negative
    ${resp}=    Search Persons    last_name=${TAG}Virt
    Search Result Numbers Should Be    ${resp}

# ---------------------------------------------------------------------------
# Kirjainkoko ja ä/ö/å
# ---------------------------------------------------------------------------
Search Is Case Insensitive Lowercase
    [Documentation]    api-conventions.md 4.2; requirements.md 4: virtanen = Virtanen.
    [Tags]    positive
    ${value}=    Convert To Lower Case    ${LN_VIRTANEN}
    ${resp}=    Search Persons    last_name=${value}
    Search Result Numbers Should Be    ${resp}    ${P1}    ${P2}    ${P4}

Search Is Case Insensitive Uppercase
    [Documentation]    api-conventions.md 4.2; requirements.md 4: kirjainkoko ei vaikuta.
    [Tags]    positive
    ${value}=    Convert To Upper Case    ${FN}
    ${resp}=    Search Persons    first_name=${value}
    Search Result Numbers Should Be    ${resp}    ${P1}    ${P2}    ${P3}

Search With Nordic Letters Uppercase
    [Documentation]    requirements.md 4: kirjainkoosta riippumaton tarkka osuma myös ä/ö/å-kirjaimilla (ÅSTRÖM-ÄHTÄRI).
    [Tags]    positive
    ${value}=    Convert To Upper Case    ${LN_NORDIC}
    ${resp}=    Search Persons    last_name=${value}
    Search Result Numbers Should Be    ${resp}    ${P3}

Search With Nordic Letters Lowercase
    [Documentation]    requirements.md 4: kirjainkoosta riippumaton tarkka osuma myös ä/ö/å-kirjaimilla (åström-ähtäri).
    [Tags]    positive
    ${value}=    Convert To Lower Case    ${LN_NORDIC}
    ${resp}=    Search Persons    last_name=${value}
    Search Result Numbers Should Be    ${resp}    ${P3}

Nordic Letters Are Not Equal To Plain Letters
    [Documentation]    requirements.md 4: tarkka osuma; a/o eivät vastaa kirjaimia ä/ö/å.
    [Tags]    negative
    ${resp}=    Search Persons    last_name=${TAG}-Astrom-Ahtari
    Search Result Numbers Should Be    ${resp}

Search By City Is Case Insensitive Exact Match
    [Documentation]    api-conventions.md 4.2; requirements.md 4: paikkakunta tarkka, kirjainkoosta riippumaton osuma.
    [Tags]    positive
    ${value}=    Convert To Upper Case    ${CITY_A}
    ${resp}=    Search Persons    city=${value}
    Search Result Numbers Should Be    ${resp}    ${P1}    ${P3}    ${P4}

Partial City Does Not Match
    [Documentation]    requirements.md 4: osittainen osuma ei riitä paikkakunnassa.
    [Tags]    negative
    ${resp}=    Search Persons    city=${TAG}
    Search Result Numbers Should Be    ${resp}

# ---------------------------------------------------------------------------
# JA-ehto ja syntymävuosi
# ---------------------------------------------------------------------------
Search By First Name And Birth Year Uses AND
    [Documentation]    api-conventions.md 4.2; requirements.md 4: birth_year tarkka osuma, ehdot yhdistetään JA-ehdolla.
    [Tags]    positive
    ${resp}=    Search Persons    first_name=${FN}    birth_year=1978
    Search Result Numbers Should Be    ${resp}    ${P1}    ${P3}

Search By Last Name And City Uses AND
    [Documentation]    api-conventions.md 4.2; requirements.md 4: useat ehdot JA-ehdolla.
    [Tags]    positive
    ${resp}=    Search Persons    last_name=${LN_VIRTANEN}    city=${CITY_A}
    Search Result Numbers Should Be    ${resp}    ${P1}    ${P4}

Search With All Parameters
    [Documentation]    api-conventions.md 4.2: kaikki viisi parametria yhdistetään JA-ehdolla.
    [Tags]    positive
    ${resp}=    Search Persons    customer_number=${P2}    first_name=${FN}    last_name=${LN_VIRTANEN}
    ...    birth_year=1990    city=${CITY_B}
    Search Result Numbers Should Be    ${resp}    ${P2}

Search With Conflicting Conditions Returns Empty List
    [Documentation]    api-conventions.md 4.2: JA-ehto; asiakasnumero osuu, mutta etunimi ei -> ei tuloksia.
    [Tags]    negative
    ${resp}=    Search Persons    customer_number=${P4}    first_name=${FN}
    Search Result Numbers Should Be    ${resp}

Birth Year Range Is Not Supported
    [Documentation]    api-conventions.md 4.2; requirements.md 4: syntymävuosi on tarkka osuma; 1979 ei löydä vuoden 1978 henkilöitä.
    [Tags]    negative
    ${resp}=    Search Persons    first_name=${FN}    birth_year=1979
    Search Result Numbers Should Be    ${resp}

Birth Year Out Of Range Returns Empty List
    [Documentation]    api-conventions.md 4.2: hakuparametria ei validoida muuten, joten vuosi 1850 palauttaa 200 ja tyhjän listan.
    ...    Haku rajataan ajokohtaiseen tunnisteeseen (testing-standards.md 4.4).
    [Tags]    negative
    ${resp}=    Search Persons    first_name=${FN}    birth_year=1850
    Search Result Numbers Should Be    ${resp}

# ---------------------------------------------------------------------------
# Trimmaus ja tyhjä haku
# ---------------------------------------------------------------------------
Search Parameters Are Trimmed
    [Documentation]    api-conventions.md 1, 4.2; requirements.md 4: hakuarvot trimmataan.
    [Tags]    positive
    ${resp}=    Search Persons    first_name=${SPACE * 2}${FN}${SPACE * 2}    city=${SPACE}${CITY_B}${SPACE}
    Search Result Numbers Should Be    ${resp}    ${P2}

Birth Year Parameter Is Trimmed
    [Documentation]    api-conventions.md 4.2: parametrien arvot trimmataan; " 1990 " on kelvollinen kokonaisluku.
    [Tags]    positive
    ${resp}=    Search Persons    first_name=${FN}    birth_year=${SPACE}1990${SPACE}
    Search Result Numbers Should Be    ${resp}    ${P2}

Whitespace Only Parameter Is Ignored
    [Documentation]    api-conventions.md 4.2; requirements.md 4: pelkistä välilyönneistä koostuva parametri tulkitaan antamattomaksi.
    [Tags]    positive
    ${resp}=    Search Persons    first_name=${FN}    last_name=${SPACE * 3}    city=${SPACE}
    Search Result Numbers Should Be    ${resp}    ${P1}    ${P2}    ${P3}

Empty Parameter Is Ignored
    [Documentation]    api-conventions.md 4.2: tyhjä parametri tulkitaan antamattomaksi.
    [Tags]    positive
    ${resp}=    Search Persons    first_name=${FN}    last_name=${EMPTY}    customer_number=${EMPTY}
    Search Result Numbers Should Be    ${resp}    ${P1}    ${P2}    ${P3}

Empty Or Whitespace Birth Year Is Ignored
    [Documentation]    api-conventions.md 4.2: tyhjä tai välilyönneistä koostuva birth_year on antamaton, ei virheellinen (ei 400).
    [Tags]    positive
    ${resp}=    Search Persons    first_name=${FN}    birth_year=${EMPTY}
    Search Result Numbers Should Be    ${resp}    ${P1}    ${P2}    ${P3}
    ${resp}=    Search Persons    first_name=${FN}    birth_year=${SPACE * 2}
    Search Result Numbers Should Be    ${resp}    ${P1}    ${P2}    ${P3}

Search Without Parameters Returns Empty List
    [Documentation]    api-conventions.md 4.2; requirements.md 4: ilman parametreja vastaus on 200 ja [].
    [Tags]    positive
    ${resp}=    Search Persons
    Search Result Numbers Should Be    ${resp}

Search With Only Empty Parameters Returns Empty List
    [Documentation]    api-conventions.md 4.2; requirements.md 4: kaikki parametrit tyhjiä -> 200 ja [].
    [Tags]    positive
    ${resp}=    Search Persons    customer_number=${EMPTY}    first_name=${EMPTY}    last_name=${EMPTY}
    ...    birth_year=${EMPTY}    city=${EMPTY}
    Search Result Numbers Should Be    ${resp}

Search With Only Whitespace Parameters Returns Empty List
    [Documentation]    api-conventions.md 4.2; requirements.md 4: kaikki parametrit pelkkiä välilyöntejä -> 200 ja [].
    [Tags]    positive
    ${resp}=    Search Persons    customer_number=${SPACE}    first_name=${SPACE * 2}    last_name=${SPACE * 3}
    ...    birth_year=${SPACE}    city=${SPACE * 2}
    Search Result Numbers Should Be    ${resp}

# ---------------------------------------------------------------------------
# Virheellinen hakuparametri (400)
# ---------------------------------------------------------------------------
Non Integer Birth Year Returns 400
    [Documentation]    api-conventions.md 3, 4.2, 5: birth_year ei ole kokonaisluku -> 400 BAD_REQUEST
    ...    "Invalid search parameter.", fields sisältää rivin {"field": "birth_year", "value": "abc",
    ...    "message": "Birth year must be an integer."}.
    [Tags]    negative
    ${resp}=    Search Persons    first_name=${FN}    birth_year=abc
    Invalid Birth Year Search Should Be Rejected    ${resp}    abc

Decimal Birth Year Returns 400
    [Documentation]    api-conventions.md 3, 4.2, 5: desimaaliluku ei ole kokonaisluku -> 400 "Invalid search parameter.".
    [Tags]    negative
    ${resp}=    Search Persons    first_name=${FN}    birth_year=1978.5
    Invalid Birth Year Search Should Be Rejected    ${resp}    1978.5

Boolean Birth Year Returns 400
    [Documentation]    api-conventions.md 3, 4.2, 5: "true" ei ole kokonaisluku -> 400 "Invalid search parameter.".
    [Tags]    negative
    ${resp}=    Search Persons    first_name=${FN}    birth_year=true
    Invalid Birth Year Search Should Be Rejected    ${resp}    true

Invalid Birth Year Parameter Value Is Trimmed
    [Documentation]    api-conventions.md 4.2, 5: parametrit trimmataan, ja merkkijonoarvo palautetaan value-kentässä
    ...    trimmattuna: " abc " -> value "abc".
    [Tags]    negative
    ${resp}=    Search Persons    first_name=${FN}    birth_year=${SPACE * 2}abc${SPACE}
    Invalid Birth Year Search Should Be Rejected    ${resp}    abc


*** Keywords ***
Create Search Test Data
    [Documentation]    Luo hakutestien henkilöt ajokohtaisella tunnisteella.
    ...    P1: FN / LN_VIRTANEN / 1978 / CITY_A
    ...    P2: FN / LN_VIRTANEN / 1990 / CITY_B
    ...    P3: FN / LN_NORDIC / 1978 / CITY_A
    ...    P4: FN2 / LN_VIRTANEN / 1978 / CITY_A
    Initialize Api Suite
    Set Suite Variable    ${FN}    ${TAG}
    Set Suite Variable    ${FN2}    ${TAG}Liisa
    Set Suite Variable    ${LN_VIRTANEN}    ${TAG}Virtanen
    Set Suite Variable    ${LN_NORDIC}    ${TAG}-Åström-Ähtäri
    Set Suite Variable    ${CITY_A}    ${TAG} Helsinki
    Set Suite Variable    ${CITY_B}    ${TAG} Espoo
    ${p}=    Create Person    ${FN}    ${LN_VIRTANEN}    ${1978}    ${CITY_A}
    Set Suite Variable    ${P1}    ${p}[customer_number]
    ${p}=    Create Person    ${FN}    ${LN_VIRTANEN}    ${1990}    ${CITY_B}
    Set Suite Variable    ${P2}    ${p}[customer_number]
    ${p}=    Create Person    ${FN}    ${LN_NORDIC}    ${1978}    ${CITY_A}
    Set Suite Variable    ${P3}    ${p}[customer_number]
    ${p}=    Create Person    ${FN2}    ${LN_VIRTANEN}    ${1978}    ${CITY_A}
    Set Suite Variable    ${P4}    ${p}[customer_number]

Invalid Birth Year Search Should Be Rejected
    [Documentation]    api-conventions.md 4.2, 5: 400 BAD_REQUEST "Invalid search parameter.", täsmälleen yksi rivi
    ...    {"field": "birth_year", "value": <annettu arvo>, "message": "Birth year must be an integer."}.
    [Arguments]    ${resp}    ${value}
    ${fields}=    Error Response Should Be    ${resp}    400    BAD_REQUEST    ${MSG_BAD_SEARCH}
    Length Should Be    ${fields}    1
    Error Field Should Be    ${fields}    birth_year    ${value}    ${MSG_BY_SEARCH}
