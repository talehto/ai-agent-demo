*** Settings ***
Documentation       Tulostaulukko: sarakkeet, suodatus, lajittelu (suomalainen aakkosjärjestys) ja sivutus (20 riviä).
...                 Speksit: requirements.md 5.4, 5.5.1, 9 (kohta 4); testing-standards.md 3.3.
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
    ...    ja toiminnot Muokkaa ja Poista. Muokkaa-painike on vain alle 65-vuotiaan rivillä (requirements.md 5.5.1),
    ...    joten rivitoiminnot tarkistetaan erikseen luodulla 30-vuotiaalla (syntymävuosi kuluvasta vuodesta).
    [Tags]    positive
    ${p}=    Api Create Person Aged    ${30}    ${TAG}Toiminnot    ${TAG}Toiminnot    ${TAG} Toiminnot
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    city=${TAG} Toiminnot
    Displayed Rows Should Be    ${nro}
    Row Should Show Person    ${nro}    ${p}[first_name]    ${p}[last_name]    ${p}[birth_year]    ${p}[city]
    Get Text    id=sort-customer-number    *=    Asiakasnumero
    Get Text    id=sort-first-name    *=    Etunimi
    Get Text    id=sort-last-name    *=    Sukunimi
    Get Text    id=sort-birth-year    *=    Syntymävuosi
    Get Text    id=sort-city    *=    Paikkakunta
    Get Text    id=edit-button-${nro}    ==    Muokkaa
    Get Text    id=delete-button-${nro}    ==    Poista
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

Row Of Person Aged 65 Has No Edit Button
    [Documentation]    requirements.md 5.4, 5.5.1; testing-standards.md 3.3: 65 vuotta täyttäneen (raja-arvo, kuluva vuosi -
    ...    syntymävuosi = 65) rivillä data-editable="false" eikä edit-button-{nro}-elementtiä; Poista-painike on
    ...    olemassa. 64-vuotiaan rivillä data-editable="true" ja Muokkaa-painike.
    [Tags]    positive
    ${senior}=    Api Create Person Aged    ${65}    ${TAG}Seniori    ${TAG}Ikaraja    ${TAG} Ikaraja
    ${junior}=    Api Create Person Aged    ${64}    ${TAG}Juniori    ${TAG}Ikaraja    ${TAG} Ikaraja
    Search In Ui    city=${TAG} Ikaraja
    ${both}=    Numbers Of    ${senior}    ${junior}
    Displayed Rows Should Be    @{both}
    Row Should Show Person    ${senior}[customer_number]    ${TAG}Seniori    ${TAG}Ikaraja    ${senior}[birth_year]
    ...    ${TAG} Ikaraja
    Row Should Not Be Editable    ${senior}[customer_number]
    Row Should Show Person    ${junior}[customer_number]    ${TAG}Juniori    ${TAG}Ikaraja    ${junior}[birth_year]
    ...    ${TAG} Ikaraja
    Row Should Be Editable    ${junior}[customer_number]

Row Of Person Aged Over 65 Has No Edit Button
    [Documentation]    requirements.md 5.4, 5.5.1; testing-standards.md 3.3: selvästi yli 65-vuotiaan (syntymävuosi 1900)
    ...    rivillä data-editable="false" eikä Muokkaa-painiketta; Poista-painike on olemassa.
    [Tags]    positive
    ${p}=    Api Create Person    ${TAG}Vanhin    ${TAG}Vanhin    1900    ${TAG} Vanhin
    Search In Ui    city=${TAG} Vanhin
    Displayed Rows Should Be    ${p}[customer_number]
    Row Should Not Be Editable    ${p}[customer_number]

Dimmed Rows Do Not Affect Filtering And Sorting
    [Documentation]    requirements.md 5.4, 5.5.1: himmennys ei vaikuta suodatukseen eikä lajitteluun. Sekarivit
    ...    (ikä 80, 66, 65, 64 ja 30) lajitellaan syntymävuoden mukaan numeerisesti kumpaankin suuntaan ja
    ...    suodatetaan etunimellä; jokaisen rivin muokattavuus säilyy oikeana järjestyksen ja suodatuksen jälkeen.
    [Tags]    positive
    ${city}=    Set Variable    ${TAG} Sekarivit
    ${age64}=    Api Create Person Aged    ${64}    ${TAG}Bmuokattava    ${TAG}Seka    ${city}
    ${age80}=    Api Create Person Aged    ${80}    ${TAG}Ahimmea    ${TAG}Seka    ${city}
    ${age30}=    Api Create Person Aged    ${30}    ${TAG}Cmuokattava    ${TAG}Seka    ${city}
    ${age65}=    Api Create Person Aged    ${65}    ${TAG}Dhimmea    ${TAG}Seka    ${city}
    ${age66}=    Api Create Person Aged    ${66}    ${TAG}Emuokattava    ${TAG}Seka    ${city}
    ${dimmed}=    Create List    ${age80}    ${age66}    ${age65}
    ${editable}=    Create List    ${age64}    ${age30}
    Search In Ui    city=${city}
    ${all}=    Numbers Of    ${age64}    ${age80}    ${age30}    ${age65}    ${age66}
    Displayed Rows Should Be    @{all}
    Results Count Should Be    5
    Mixed Rows Editability Should Be Correct    ${dimmed}    ${editable}
    # Syntymävuosi nousevasti: vanhin ensin (himmennetyt ja muokattavat lajitellaan samalla säännöllä).
    Click Sort    birth-year
    Displayed Rows Should Be    ${age80}[customer_number]    ${age66}[customer_number]    ${age65}[customer_number]
    ...    ${age64}[customer_number]    ${age30}[customer_number]
    Mixed Rows Editability Should Be Correct    ${dimmed}    ${editable}
    Click Sort    birth-year
    Displayed Rows Should Be    ${age30}[customer_number]    ${age64}[customer_number]    ${age65}[customer_number]
    ...    ${age66}[customer_number]    ${age80}[customer_number]
    Mixed Rows Editability Should Be Correct    ${dimmed}    ${editable}
    # Etunimen mukaan nousevasti: A (80), B (64), C (30), D (65), E (66) vuorottelevat himmennettyjen kanssa.
    Click Sort    first-name
    Displayed Rows Should Be    ${age80}[customer_number]    ${age64}[customer_number]    ${age30}[customer_number]
    ...    ${age65}[customer_number]    ${age66}[customer_number]
    # Suodatus "muokattava" osuu sekä muokattaviin (B, C) että himmennettyyn (E, ikä 66).
    Set Filter    first-name    MUOKATTAVA
    Displayed Rows Should Be    ${age64}[customer_number]    ${age30}[customer_number]    ${age66}[customer_number]
    Results Count Should Be    3
    Row Should Not Be Editable    ${age66}[customer_number]
    Row Should Be Editable    ${age64}[customer_number]
    Row Should Be Editable    ${age30}[customer_number]
    # Suodatus "himmea" osuu vain himmennettyihin.
    Set Filter    first-name    himmea
    Displayed Rows Should Be    ${age80}[customer_number]    ${age65}[customer_number]
    Results Count Should Be    2
    Row Should Not Be Editable    ${age80}[customer_number]
    Row Should Not Be Editable    ${age65}[customer_number]

Dimmed Rows Do Not Affect Pagination
    [Documentation]    requirements.md 5.4, 5.5.1; testing-standards.md 3.3: himmennys ei vaikuta sivutukseen. 22 henkilöä,
    ...    joista parillisilla indekseillä alle 65-vuotiaat (ikä 30-50) ja parittomilla 65 vuotta täyttäneet (ikä 66-86),
    ...    syntymävuodet kuluvasta vuodesta. Sivulla 1 on 20 riviä ja sivulla 2 loput 2; jokaisen rivin
    ...    data-editable ja Muokkaa-painike ovat oikein kummallakin sivulla.
    [Tags]    positive
    ${city}=    Set Variable    ${TAG} Ikasivut
    ${persons}=    Create List
    ${dimmed}=    Create List
    ${editable}=    Create List
    FOR    ${i}    IN RANGE    22
        IF    ${i} % 2 == 0
            ${p}=    Api Create Person Aged    ${{30 + $i}}    ${TAG}Sivu    ${TAG}Muokattava    ${city}
            Append To List    ${editable}    ${p}
        ELSE
            ${p}=    Api Create Person Aged    ${{65 + $i}}    ${TAG}Sivu    ${TAG}Himmea    ${city}
            Append To List    ${dimmed}    ${p}
        END
        Append To List    ${persons}    ${p}
    END
    ${numbers}=    Numbers Of    @{persons}
    Search In Ui    city=${city}
    Results Count Should Be    22
    Page Info Should Be    1    2
    ${first_page}=    Get Slice From List    ${numbers}    0    20
    Displayed Rows Should Be    @{first_page}
    Get Element Count    css=[id^="person-row-"]    ==    20
    Page Rows Editability Should Be Correct    ${first_page}    ${dimmed}
    Click    id=page-next-button
    Page Info Should Be    2    2
    ${second_page}=    Get Slice From List    ${numbers}    20
    Displayed Rows Should Be    @{second_page}
    Page Rows Editability Should Be Correct    ${second_page}    ${dimmed}
    Results Count Should Be    22


*** Keywords ***
Page Rows Editability Should Be Correct
    [Documentation]    Sivun rivit, joiden henkilö on listassa ${dimmed}, eivät ole muokattavia; muut ovat.
    [Arguments]    ${page_numbers}    ${dimmed}
    ${dimmed_numbers}=    Evaluate    [p['customer_number'] for p in $dimmed]
    FOR    ${nro}    IN    @{page_numbers}
        IF    $nro in $dimmed_numbers
            Row Should Not Be Editable    ${nro}
        ELSE
            Row Should Be Editable    ${nro}
        END
    END

Mixed Rows Editability Should Be Correct
    [Documentation]    Himmennettyjen rivien muokattavuus on "false" ja muiden "true" (requirements.md 5.5.1).
    [Arguments]    ${dimmed}    ${editable}
    FOR    ${p}    IN    @{dimmed}
        Row Should Not Be Editable    ${p}[customer_number]
    END
    FOR    ${p}    IN    @{editable}
        Row Should Be Editable    ${p}[customer_number]
    END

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
