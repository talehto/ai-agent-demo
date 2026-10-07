*** Settings ***
Documentation       Tulostaulukko: sarakkeet, suodatus, lajittelu (suomalainen aakkosjärjestys) ja sivutus (20 riviä).
...                 Speksit: requirements.md 5.4, 9 (kohta 4); testing-standards.md 3.3.
...
...                 Esivalmistelu (testing-standards.md 5.4): Suite Setup luo rajapinnan kautta 25 henkilöä
...                 paikkakunnalle ${CITY} (sivutus, suodatus, lajittelu) ja 6 henkilöä sukunimellä
...                 ${TAG}Lajittelu (suomalainen aakkosjärjestys: a, o, z, å, ä, ö).

Resource            resources/ui.resource

Suite Setup         Initialize Table Suite
Suite Teardown      Cleanup Ui Suite
Test Setup          Reset Ui

Test Tags           table


*** Test Cases ***
Table Shows Columns And Row Actions
    [Documentation]    requirements.md 5.4: sarakkeet Asiakasnumero, Etunimi, Sukunimi, Syntymävuosi, Paikkakunta
    ...    ja toiminnot Muokkaa ja Poista.
    [Tags]    positive
    Search Paged Persons
    ${p}=    Set Variable    ${PAGED}[0]
    Row Should Show Person    ${p}[customer_number]    ${p}[first_name]    ${p}[last_name]    ${p}[birth_year]    ${p}[city]
    Get Text    id=sort-customer-number    *=    Asiakasnumero
    Get Text    id=sort-first-name    *=    Etunimi
    Get Text    id=sort-last-name    *=    Sukunimi
    Get Text    id=sort-birth-year    *=    Syntymävuosi
    Get Text    id=sort-city    *=    Paikkakunta
    Get Text    id=edit-button-${p}[customer_number]    ==    Muokkaa
    Get Text    id=delete-button-${p}[customer_number]    ==    Poista
    FOR    ${column}    IN    customer-number    first-name    last-name    birth-year    city
        Get Element States    id=filter-${column}    contains    visible    editable
    END

Default Order Is Customer Number Ascending
    [Documentation]    requirements.md 5.4: oletusjärjestys on asiakasnumero nousevasti.
    [Tags]    positive
    Search Paged Persons
    ${first_page}=    Get Slice From List    ${PAGED_NUMBERS}    0    20
    Displayed Rows Should Be    @{first_page}

Pagination Shows 20 Rows Per Page
    [Documentation]    requirements.md 5.4, 9 (kohta 4): 20 riviä sivulla, sivuilmaisin "Sivu X / Y" ja
    ...    tulosten määrä ("25 tulosta").
    [Tags]    positive
    Search Paged Persons
    ${first_page}=    Get Slice From List    ${PAGED_NUMBERS}    0    20
    Displayed Rows Should Be    @{first_page}
    Results Count Should Be    25
    Page Info Should Be    1    2

Next And Previous Buttons Change Page
    [Documentation]    requirements.md 5.4: painikkeet "Edellinen" ja "Seuraava" sekä sivuilmaisin.
    [Tags]    positive
    Search Paged Persons
    Get Text    id=page-prev-button    ==    Edellinen
    Get Text    id=page-next-button    ==    Seuraava
    ${first_page}=    Get Slice From List    ${PAGED_NUMBERS}    0    20
    ${second_page}=    Get Slice From List    ${PAGED_NUMBERS}    20
    Click    id=page-next-button
    Displayed Rows Should Be    @{second_page}
    Page Info Should Be    2    2
    Results Count Should Be    25
    Click    id=page-prev-button
    Displayed Rows Should Be    @{first_page}
    Page Info Should Be    1    2

Filter Applies To All Results Case Insensitively
    [Documentation]    requirements.md 5.4: suodatus kohdistuu kaikkiin hakutuloksiin (myös sivulle 2), on
    ...    kirjainkoosta riippumaton osittainen osuma, ja tulosten määrä näytetään suodatuksen jälkeen.
    [Tags]    positive
    Search Paged Persons
    Set Filter    first-name    ${TAG_UPPER}SUODATIN
    Displayed Rows Should Be    ${PAGED}[20][customer_number]    ${PAGED}[21][customer_number]
    Results Count Should Be    2
    Page Info Should Be    1    1

Filters Are Combined With And
    [Documentation]    requirements.md 5.4: useat suodattimet yhdistetään JA-ehdolla.
    [Tags]    positive
    Search Paged Persons
    Set Filter    first-name    ${TAG_LOWER}suodatin
    Displayed Rows Should Be    ${PAGED}[20][customer_number]    ${PAGED}[21][customer_number]
    Set Filter    birth-year    1932
    Displayed Rows Should Be    ${PAGED}[21][customer_number]

Filter By Customer Number Last Name Birth Year And City
    [Documentation]    requirements.md 5.4: jokaisen sarakkeen suodatin toimii (osittainen, kirjainkoosta riippumaton).
    [Tags]    positive
    Search Paged Persons
    Set Filter    customer-number    ${PAGED}[22][customer_number]
    Displayed Rows Should Be    ${PAGED}[22][customer_number]
    Results Count Should Be    1
    # Suodattimen tyhjennyksen jälkeen odotetaan, että kaikki 25 tulosta ovat palanneet, ennen seuraavaa suodatinta.
    Set Filter    customer-number    ${EMPTY}
    Results Count Should Be    25
    Set Filter    last-name    ${TAG_UPPER}SUKUAC
    Displayed Rows Should Be    ${PAGED}[22][customer_number]
    Results Count Should Be    1
    Set Filter    last-name    ${EMPTY}
    Results Count Should Be    25
    Set Filter    birth-year    193
    Displayed Rows Should Be    ${PAGED}[20][customer_number]    ${PAGED}[21][customer_number]
    Results Count Should Be    2
    Set Filter    birth-year    ${EMPTY}
    Results Count Should Be    25
    Set Filter    city    eiosumaa
    Results Count Should Be    0
    Set Filter    city    CITY
    Results Count Should Be    25
    Page Info Should Be    1    2

Filter Without Matches Shows Zero Results
    [Documentation]    requirements.md 5.4: suodatus ilman osumia ei näytä rivejä, ja tulosten määrä on "0 tulosta".
    [Tags]    negative
    Search Paged Persons
    Set Filter    first-name    eiosumaa
    No Rows Should Be Displayed
    Results Count Should Be    0

Filter Change Returns To First Page
    [Documentation]    requirements.md 5.4: suodattimen muutos palauttaa ensimmäiselle sivulle.
    [Tags]    positive
    Search Paged Persons
    Click    id=page-next-button
    Page Info Should Be    2    2
    Set Filter    city    city
    Page Info Should Be    1    2
    ${first_page}=    Get Slice From List    ${PAGED_NUMBERS}    0    20
    Displayed Rows Should Be    @{first_page}

Sort By Birth Year Ascending And Descending Across All Results
    [Documentation]    requirements.md 5.4, 9 (kohta 4): klikkaus lajittelee nousevaan, uusi klikkaus laskevaan;
    ...    syntymävuosi numeerisesti; lajittelu koskee kaikkia tuloksia, ei vain näkyvää sivua.
    [Tags]    positive
    Search Paged Persons
    ${asc}=    Expected Order    birth_year    ${False}
    ${desc}=    Expected Order    birth_year    ${True}
    Click Sort    birth-year
    ${page}=    Get Slice From List    ${asc}    0    20
    Displayed Rows Should Be    @{page}
    Click Sort    birth-year
    ${page}=    Get Slice From List    ${desc}    0    20
    Displayed Rows Should Be    @{page}
    Click    id=page-next-button
    ${page}=    Get Slice From List    ${desc}    20
    Displayed Rows Should Be    @{page}

Sort By First Name And Last Name
    [Documentation]    requirements.md 5.4: tekstisarakkeiden lajittelu nousevaan ja laskevaan järjestykseen.
    [Tags]    positive
    Search Paged Persons
    Click Sort    last-name
    ${order}=    Expected Order    last_name    ${False}
    ${page}=    Get Slice From List    ${order}    0    20
    Displayed Rows Should Be    @{page}
    Click Sort    first-name
    ${order}=    Expected Order    first_name    ${False}
    ${page}=    Get Slice From List    ${order}    0    20
    Displayed Rows Should Be    @{page}
    Click Sort    first-name
    ${order}=    Expected Order    first_name    ${True}
    ${page}=    Get Slice From List    ${order}    0    20
    Displayed Rows Should Be    @{page}

First Click On Customer Number Keeps Ascending Order
    [Documentation]    requirements.md 5.4: oletusjärjestys (asiakasnumero nousevasti) ei ole käyttäjän valitsema
    ...    lajittelu, joten ensimmäinen klikkaus asiakasnumerosarakkeeseen lajittelee nousevaan järjestykseen ja
    ...    järjestys pysyy nousevana. Vasta toinen klikkaus vaihtaa laskevaan; lajittelu on numeerinen.
    ...    Koska ensimmäinen sivu näyttää samalta ennen ja jälkeen klikkauksen, nouseva järjestys todennetaan
    ...    myös sivulta 2, joka muuttuu näkyvästi (testing-standards.md 5.3, odotukset).
    [Tags]    positive
    Search Paged Persons
    Click Sort    customer-number
    ${page}=    Get Slice From List    ${PAGED_NUMBERS}    0    20
    Displayed Rows Should Be    @{page}
    Click    id=page-next-button
    Page Info Should Be    2    2
    ${page}=    Get Slice From List    ${PAGED_NUMBERS}    20
    Displayed Rows Should Be    @{page}
    Click Sort    customer-number
    Page Info Should Be    1    2
    ${desc}=    Evaluate    list(reversed($PAGED_NUMBERS))
    ${page}=    Get Slice From List    ${desc}    0    20
    Displayed Rows Should Be    @{page}

Sort By Customer Number After Other Sort
    [Documentation]    requirements.md 5.4: kun lajittelu vaihdetaan toisesta sarakkeesta asiakasnumeroon, ensimmäinen
    ...    klikkaus lajittelee numeerisesti nousevaan ja toinen laskevaan järjestykseen.
    [Tags]    positive
    Search Paged Persons
    Click Sort    birth-year
    ${by_year}=    Expected Order    birth_year    ${False}
    ${page}=    Get Slice From List    ${by_year}    0    20
    Displayed Rows Should Be    @{page}
    Click Sort    customer-number
    ${page}=    Get Slice From List    ${PAGED_NUMBERS}    0    20
    Displayed Rows Should Be    @{page}
    Click Sort    customer-number
    ${desc}=    Evaluate    list(reversed($PAGED_NUMBERS))
    ${page}=    Get Slice From List    ${desc}    0    20
    Displayed Rows Should Be    @{page}

Sort Indicator Shows Active Column And Direction
    [Documentation]    requirements.md 5.4: aktiivinen sarake ja suunta näytetään (esim. ▲/▼). Tarkistetaan, että
    ...    otsikon teksti muuttuu, kun sarake aktivoituu, ja eroaa nousevassa ja laskevassa suunnassa.
    [Tags]    positive
    Search Paged Persons
    ${inactive}=    Get Text    id=sort-city
    Click Sort    city
    Get Text    id=sort-city    !=    ${inactive}
    ${ascending}=    Get Text    id=sort-city
    Click Sort    city
    Get Text    id=sort-city    !=    ${ascending}
    Get Text    id=sort-city    !=    ${inactive}
    Click Sort    first-name
    Get Text    id=sort-city    ==    ${inactive}

Sort Change Returns To First Page
    [Documentation]    requirements.md 5.4: lajittelun muutos palauttaa ensimmäiselle sivulle.
    [Tags]    positive
    Search Paged Persons
    Click    id=page-next-button
    Page Info Should Be    2    2
    Click Sort    birth-year
    Page Info Should Be    1    2

Filter Then Sort Then Paginate
    [Documentation]    requirements.md 5.4: järjestys on suodatus, lajittelu ja sivutus.
    [Tags]    positive
    Search Paged Persons
    Set Filter    first-name    ${TAG_LOWER}etu
    Results Count Should Be    23
    ${filtered}=    Evaluate    [p for p in $PAGED if p['first_name'].startswith($TAG + 'Etu')]
    Click Sort    birth-year
    ${asc}=    Evaluate    [p['customer_number'] for p in sorted($filtered, key=lambda p: p['birth_year'])]
    ${page}=    Get Slice From List    ${asc}    0    20
    Displayed Rows Should Be    @{page}
    Click Sort    birth-year
    ${order}=    Evaluate    [p['customer_number'] for p in sorted($filtered, key=lambda p: -p['birth_year'])]
    ${page}=    Get Slice From List    ${order}    0    20
    Displayed Rows Should Be    @{page}
    Click    id=page-next-button
    Page Info Should Be    2    2
    ${page}=    Get Slice From List    ${order}    20
    Displayed Rows Should Be    @{page}

First Names Are Sorted In Finnish Alphabetical Order
    [Documentation]    requirements.md 5.4: tekstit lajitellaan suomalaisen aakkosjärjestyksen mukaan
    ...    (a < o < z < å < ä < ö).
    [Tags]    positive
    Search In Ui    last_name=${TAG}Lajittelu
    Click Sort    first-name
    ${asc}=    Finnish Order    ${FINNISH_FIRST_ORDER}
    Displayed Rows Should Be    @{asc}
    Click Sort    first-name
    ${desc}=    Evaluate    list(reversed($asc))
    Displayed Rows Should Be    @{desc}

Cities Are Sorted In Finnish Alphabetical Order
    [Documentation]    requirements.md 5.4: paikkakunnat lajitellaan suomalaisen aakkosjärjestyksen mukaan
    ...    (a < o < z < å < ä < ö).
    [Tags]    positive
    Search In Ui    last_name=${TAG}Lajittelu
    Click Sort    city
    ${asc}=    Finnish Order    ${FINNISH_CITY_ORDER}
    Displayed Rows Should Be    @{asc}
    Click Sort    city
    ${desc}=    Evaluate    list(reversed($asc))
    Displayed Rows Should Be    @{desc}


*** Keywords ***
Initialize Table Suite
    Initialize Ui Suite
    ${combos}=    Evaluate    [a + b for a in 'abcde' for b in 'abcde']
    ${persons}=    Create List
    FOR    ${i}    IN RANGE    25
        IF    ${i} == 20
            ${first}=    Set Variable    ${TAG}Suodatina
            ${year}=    Set Variable    1931
        ELSE IF    ${i} == 21
            ${first}=    Set Variable    ${TAG}Suodatinb
            ${year}=    Set Variable    1932
        ELSE
            ${first}=    Set Variable    ${TAG}Etu${combos}[${i}]
            ${year}=    Evaluate    1950 + (${i} * 7) % 25
        END
        ${j}=    Evaluate    24 - ${i}
        ${last}=    Set Variable    ${TAG}Suku${combos}[${j}]
        ${person}=    Api Create Person    ${first}    ${last}    ${year}    ${CITY}
        Append To List    ${persons}    ${person}
    END
    ${by_number}=    Evaluate    sorted($persons, key=lambda p: int(p['customer_number']))
    ${numbers}=    Evaluate    [p['customer_number'] for p in $by_number]
    Set Suite Variable    ${PAGED}    ${persons}
    Set Suite Variable    ${PAGED_NUMBERS}    ${numbers}
    # Suomalainen aakkosjärjestys: luontijärjestyksen loppuliitteet ja odotettu nouseva järjestys indekseinä.
    ${finnish}=    Create List
    ${first_suffixes}=    Create List    ö    a    å    z    ä    o
    ${city_suffixes}=    Create List    z    ä    o    ö    a    å
    FOR    ${i}    IN RANGE    6
        ${person}=    Api Create Person    ${TAG}${first_suffixes}[${i}]    ${TAG}Lajittelu    1970
        ...    ${TAG} ${city_suffixes}[${i}]
        Append To List    ${finnish}    ${person}
    END
    Set Suite Variable    ${FINNISH}    ${finnish}
    ${first_order}=    Create List    ${1}    ${5}    ${3}    ${2}    ${4}    ${0}
    ${city_order}=    Create List    ${4}    ${2}    ${0}    ${5}    ${1}    ${3}
    Set Suite Variable    ${FINNISH_FIRST_ORDER}    ${first_order}
    Set Suite Variable    ${FINNISH_CITY_ORDER}    ${city_order}

Search Paged Persons
    [Documentation]    Hakee suiten 25 henkilöä paikkakunnalla ja odottaa ensimmäisen sivun.
    Search In Ui    city=${CITY}
    Wait For Elements State    id=person-row-${PAGED_NUMBERS}[0]    visible

Expected Order
    [Documentation]    Palauttaa 25 henkilön asiakasnumerot lajiteltuna kentän mukaan (kaikki arvot ovat yksilöllisiä).
    [Arguments]    ${key}    ${reverse}
    ${order}=    Evaluate
    ...    [p['customer_number'] for p in sorted($PAGED, key=operator.itemgetter($key), reverse=$reverse)]
    ...    modules=operator
    RETURN    ${order}

Finnish Order
    [Documentation]    Muuntaa indeksilistan suomalaisen lajittelun henkilöiden asiakasnumeroiksi.
    [Arguments]    ${indexes}
    ${order}=    Create List
    FOR    ${i}    IN    @{indexes}
        Append To List    ${order}    ${FINNISH}[${i}][customer_number]
    END
    RETURN    ${order}
