*** Settings ***
Documentation       Yhteiset avainsanat ja muuttujat asiakasrekisterin UI-testeille.
...                 Speksit: specs/requirements.md luvut 3, 5 ja 9, specs/testing-standards.md luvut 3 ja 5.
...
...                 Elementit paikannetaan vain id:llä (testing-standards.md 5.3). Taulukon rivien
...                 määrän ja järjestyksen tarkistamiseen rivit luetellaan id-prefiksillä
...                 ``css=[id^="person-row-"]``, mikä on testing-standards.md 5.3:n sallima poikkeus
...                 (rivien id:t sisältävät ajokohtaisen asiakasnumeron).
...
...                 Odotukset (testing-standards.md 5.3): Browser-kirjaston oletusaikakatkaisu on
...                 ${BROWSER_TIMEOUT} (asetetaan kirjaston tuonnissa ja suite setupissa). Kaikki tarkistukset
...                 ovat odottavia (``Get Text ... ==``, ``Wait For Elements State``, ``Get Element Count ... ==``
...                 tai uudelleenyritys), eikä kiinteitä Sleep-viiveitä käytetä. Arvo luetaan vasta, kun
...                 edellisen toiminnon tila on vaihtunut (dialogi sulkeutunut, hakuvastaus saapunut tai
...                 näytetty arvo vaihtunut). Näytetyt arvot verrataan tekstinä.
...
...                 Testidata yksilöidään ajokohtaisella tunnisteella ${TAG} (Rftest + 8 kirjainta).
...                 Rajapinnan kautta luodut ja UI:ssa lisätyt henkilöt kirjataan listaan
...                 ${CREATED_PERSONS}, josta Suite Teardown poistaa ne (testing-standards.md 4.4, 5.4).
...                 Varmistuksena UI:hin syötetyt etunimet kirjataan, ja teardown poistaa niillä
...                 löytyvät henkilöt, joiden tiedoissa on ajokohtainen tunniste.

Library             Collections
Library             String
Library             RequestsLibrary
Library             Browser    jsextension=${CURDIR}${/}browser_network.js    timeout=${BROWSER_TIMEOUT}


*** Variables ***
${UI_URL}                   http://127.0.0.1:5174
${API_URL}                  http://127.0.0.1:8001
${HEADLESS}                 ${True}
# Suite-tason oletusaikakatkaisu odottaville tarkistuksille (testing-standards.md 5.3: vähintään 10 s).
${BROWSER_TIMEOUT}          10s
${API_SESSION}              uiapi
${PERSONS}                  /api/v1/persons
${CUSTOMER_NUMBER_RE}       ^[1-9][0-9]{7}$
${SEARCH_RESPONSE}          response => response.request().method() === 'GET' && response.url().includes('/api/v1/persons')
${SAVE_RESPONSE}            response => ['POST', 'PUT'].includes(response.request().method()) && response.url().includes('/api/v1/persons')

# UI-tekstit (requirements.md 5; kenttien otsikot testing-standards.md 3.1, 3.4)
@{FIELD_LABELS}             Asiakasnumero    Etunimi    Sukunimi    Syntymävuosi    Paikkakunta
${TXT_ENTER_CRITERIA}       Anna vähintään yksi hakuehto.
${TXT_NO_RESULTS}           Ei hakutuloksia.
${TXT_DELETE_QUESTION}      Haluatko varmasti poistaa?

# Validointiviestit (requirements.md 3.1)
${MSG_FN_REQUIRED}          First name is required.
${MSG_LN_REQUIRED}          Last name is required.
${MSG_BY_REQUIRED}          Birth year is required.
${MSG_CITY_REQUIRED}        City is required.
${MSG_FN_LENGTH}            First name must be at most 30 characters.
${MSG_LN_LENGTH}            Last name must be at most 30 characters.
${MSG_FN_CHARS}             First name may only contain letters and hyphens.
${MSG_LN_CHARS}             Last name may only contain letters and hyphens.
${MSG_BY_RANGE}             Birth year must be an integer between 1900 and 2100.
${MSG_CITY_LENGTH}          City must be at most 50 characters.

# Virheilmoitukset (requirements.md 5.8, api-conventions.md 5)
${MSG_NETWORK}              No network connection. Check your connection and try again.
${MSG_UNAVAILABLE}          The service is currently unavailable. Please try again later.
${MSG_UNEXPECTED}           An unexpected error occurred. Please try again.
${MSG_BAD_SEARCH}           Invalid search parameter.


*** Keywords ***
# ---------------------------------------------------------------------------
# Suite setup ja teardown
# ---------------------------------------------------------------------------
Initialize Ui Suite
    [Documentation]    Luo ajokohtaisen tunnisteen, rajapintasession testidataa varten ja selaimen
    ...    (Chromium, oletuksena headless; testing-standards.md 5.1).
    ${letters}=    Generate Random String    8    [LOWER]
    Set Suite Variable    ${TAG}    Rftest${letters}
    ${upper}=    Convert To Upper Case    ${TAG}
    ${lower}=    Convert To Lower Case    ${TAG}
    Set Suite Variable    ${TAG_UPPER}    ${upper}
    Set Suite Variable    ${TAG_LOWER}    ${lower}
    Set Suite Variable    ${CITY}    ${TAG} City
    ${created}=    Create List
    Set Suite Variable    ${CREATED_PERSONS}    ${created}
    ${names}=    Create List
    Set Suite Variable    ${ENTERED_FIRST_NAMES}    ${names}
    # Ikäsäännön syntymävuodet lasketaan kuluvasta vuodesta, jotta testit eivät vanhene (requirements.md 5.5.1).
    Set Suite Variable    ${CURRENT_YEAR}    ${{datetime.date.today().year}}
    # Muokattavien henkilöiden syntymävuosi (ikä 48, vuonna 2026 = 1978) tekstinä: pysyy alle 65 vuoden.
    Set Suite Variable    ${EDITABLE_YEAR}    ${{str(int($CURRENT_YEAR) - 48)}}
    Create Session    ${API_SESSION}    ${API_URL}    disable_warnings=1
    Set Browser Timeout    ${BROWSER_TIMEOUT}
    New Browser    chromium    headless=${HEADLESS}
    New Context    viewport={'width': 1400, 'height': 1000}
    New Page    ${UI_URL}

Cleanup Ui Suite
    [Documentation]    Sulkee selaimen ja poistaa kaikki suiten luomat henkilöt, myös jos testit epäonnistuivat.
    Run Keyword And Ignore Error    Clear Api Routes
    Run Keyword And Ignore Error    Close Browser    ALL
    FOR    ${nro}    IN    @{CREATED_PERSONS}
        Run Keyword And Ignore Error    DELETE On Session    ${API_SESSION}    ${PERSONS}/${nro}    expected_status=any
    END
    ${names}=    Evaluate    sorted(set($ENTERED_FIRST_NAMES))
    FOR    ${name}    IN    @{names}
        Run Keyword And Ignore Error    Delete Tagged Persons Found By    first_name    ${name}
    END
    Run Keyword And Ignore Error    Delete Tagged Persons Found By    first_name    ${TAG}
    Run Keyword And Ignore Error    Delete Tagged Persons Found By    last_name    ${TAG}
    Run Keyword And Ignore Error    Delete Tagged Persons Found By    city    ${CITY}
    Delete All Sessions

Delete Tagged Persons Found By
    [Documentation]    Poistaa tarkalla haulla löytyvät henkilöt, joiden tiedoissa on ajokohtainen tunniste.
    [Arguments]    ${param}    ${value}
    &{params}=    Create Dictionary    ${param}=${value}
    ${resp}=    GET On Session    ${API_SESSION}    ${PERSONS}    params=${params}    expected_status=any
    IF    ${resp.status_code} != 200    RETURN
    FOR    ${person}    IN    @{resp.json()}
        IF    $TAG in $person['first_name'] or $TAG in $person['last_name'] or $TAG in $person['city']
            DELETE On Session    ${API_SESSION}    ${PERSONS}/${person}[customer_number]    expected_status=any
        END
    END

Reset Ui
    [Documentation]    Test Setup: poistaa verkkoreititykset ja offline-tilan ja lataa sovelluksen uudelleen,
    ...    jolloin jokainen testi alkaa alkutilasta.
    Reset Network
    Go To    ${UI_URL}
    Wait For Elements State    id=search-button    visible
    Wait For Elements State    id=add-person-button    visible

Reset Network
    [Documentation]    Palauttaa verkon normaaliksi (ei reitityksiä, online).
    Run Keyword And Ignore Error    Clear Api Routes
    Set Offline    ${False}

# ---------------------------------------------------------------------------
# Testidata rajapinnan kautta (testing-standards.md 5.4)
# ---------------------------------------------------------------------------
Register Created Number
    [Documentation]    Kirjaa asiakasnumeron poistettavaksi Suite Teardownissa.
    [Arguments]    ${nro}
    Append To List    ${CREATED_PERSONS}    ${nro}

Api Create Person
    [Documentation]    Esivalmistelu: luo henkilön rajapinnan kautta (201) ja palauttaa vastausrungon.
    [Arguments]    ${first_name}    ${last_name}    ${birth_year}    ${city}
    &{body}=    Create Dictionary    first_name=${first_name}    last_name=${last_name}
    ...    birth_year=${{int($birth_year)}}    city=${city}
    ${resp}=    POST On Session    ${API_SESSION}    ${PERSONS}    json=${body}    expected_status=any
    IF    ${resp.status_code} == 201    Register Created Number    ${resp.json()}[customer_number]
    Status Should Be    201    ${resp}
    RETURN    ${resp.json()}

Api Delete Person
    [Documentation]    Poistaa henkilön rajapinnan kautta (esim. toisen käyttäjän poiston simulointi), odottaa 204.
    [Arguments]    ${nro}
    ${resp}=    DELETE On Session    ${API_SESSION}    ${PERSONS}/${nro}    expected_status=any
    Status Should Be    204    ${resp}

Api Search
    [Documentation]    GET /api/v1/persons annetuilla parametreilla, odottaa 200 ja palauttaa listan.
    [Arguments]    &{params}
    ${resp}=    GET On Session    ${API_SESSION}    ${PERSONS}    params=${params}    expected_status=any
    Status Should Be    200    ${resp}
    RETURN    ${resp.json()}

Api Person Should Be
    [Documentation]    Tarkistaa rajapinnasta, että henkilö on tallennettu täsmälleen annetuin arvoin.
    [Arguments]    ${nro}    ${first_name}    ${last_name}    ${birth_year}    ${city}
    ${list}=    Api Search    customer_number=${nro}
    Length Should Be    ${list}    1
    ${person}=    Set Variable    ${list}[0]
    Should Be Equal    ${person}[customer_number]    ${nro}
    Should Be Equal    ${person}[first_name]    ${first_name}
    Should Be Equal    ${person}[last_name]    ${last_name}
    Should Be Equal As Integers    ${person}[birth_year]    ${birth_year}
    Should Be Equal    ${person}[city]    ${city}

Api Person Should Not Exist
    [Arguments]    ${nro}
    ${list}=    Api Search    customer_number=${nro}
    Should Be Empty    ${list}    msg=Customer ${nro} should not exist

Api Should Find No Persons
    [Documentation]    Tarkistaa, ettei annetuilla tarkoilla hakuehdoilla ole tallennettu ketään. Jos löytyy
    ...    (sovellusvirhe), löydetyt kirjataan siivottaviksi ennen epäonnistumista.
    [Arguments]    &{params}
    ${list}=    Api Search    &{params}
    FOR    ${person}    IN    @{list}
        Register Created Number    ${person}[customer_number]
    END
    Should Be Empty    ${list}    msg=No person should have been saved with ${params}

Birth Year For Age
    [Documentation]    requirements.md 5.5.1: palauttaa syntymävuoden, jolla ``kuluva vuosi - syntymävuosi = ${age}``.
    ...    Palautetaan tekstinä, koska UI:ssa näytetyt arvot verrataan tekstinä (testing-standards.md 5.3).
    [Arguments]    ${age}
    RETURN    ${{str(int($CURRENT_YEAR) - int($age))}}

Api Create Person Aged
    [Documentation]    Esivalmistelu: luo rajapinnan kautta henkilön, jonka ikä ikäsäännön laskutavalla on ${age}.
    [Arguments]    ${age}    ${first_name}    ${last_name}    ${city}
    ${year}=    Birth Year For Age    ${age}
    ${person}=    Api Create Person    ${first_name}    ${last_name}    ${year}    ${city}
    RETURN    ${person}

Numbers Of
    [Documentation]    Palauttaa henkilölistan asiakasnumerot nousevassa numerojärjestyksessä.
    [Arguments]    @{persons}
    ${numbers}=    Evaluate    sorted([p['customer_number'] for p in $persons], key=int)
    RETURN    ${numbers}

# ---------------------------------------------------------------------------
# Haku (requirements.md 5.3)
# ---------------------------------------------------------------------------
Fill Search Form
    [Arguments]    ${customer_number}=${EMPTY}    ${first_name}=${EMPTY}    ${last_name}=${EMPTY}
    ...    ${birth_year}=${EMPTY}    ${city}=${EMPTY}
    Fill Text    id=search-customer-number    ${customer_number}
    Fill Text    id=search-first-name    ${first_name}
    Fill Text    id=search-last-name    ${last_name}
    Fill Text    id=search-birth-year    ${birth_year}
    Fill Text    id=search-city    ${city}

Click And Wait For Search Response
    [Documentation]    Klikkaa elementtiä ja odottaa, että UI saa vastauksen hakupyyntöön (GET /api/v1/persons).
    ...    Palauttaa vastauksen. Tällä todennetaan myös haun uudelleenajo muutosten jälkeen.
    [Arguments]    ${locator}
    ${promise}=    Promise To    Wait For Response    matcher=${SEARCH_RESPONSE}    timeout=15s
    Click    ${locator}
    ${response}=    Wait For    ${promise}
    RETURN    ${response}

No Search Request Should Be Sent
    [Documentation]    Klikkaa elementtiä ja todentaa, ettei UI tee hakupyyntöä (GET /api/v1/persons) ${timeout} kuluessa.
    [Arguments]    ${locator}    ${timeout}=2s
    No Api Response Should Arrive    ${locator}    ${SEARCH_RESPONSE}    ${timeout}

No Save Request Should Be Sent
    [Documentation]    Klikkaa elementtiä ja todentaa, ettei UI lähetä tallennuspyyntöä (POST tai PUT /api/v1/persons)
    ...    ${timeout} kuluessa (requirements.md 5.2: UI validoi ennen lähetystä).
    [Arguments]    ${locator}    ${timeout}=2s
    No Api Response Should Arrive    ${locator}    ${SAVE_RESPONSE}    ${timeout}

No Api Response Should Arrive
    [Documentation]    Klikkaa elementtiä ja todentaa, ettei ehtoa ${matcher} vastaavaa vastausta tule ${timeout} kuluessa.
    ...    Negatiivinen odotus on aikarajattu odotus tapahtumalle, ei kiinteä viive.
    [Arguments]    ${locator}    ${matcher}    ${timeout}
    ${promise}=    Promise To    Wait For Response    matcher=${matcher}    timeout=${timeout}
    Click    ${locator}
    Run Keyword And Expect Error    *    Wait For    ${promise}

Search In Ui
    [Documentation]    Täyttää hakulomakkeen, painaa Hae ja odottaa hakuvastauksen.
    [Arguments]    ${customer_number}=${EMPTY}    ${first_name}=${EMPTY}    ${last_name}=${EMPTY}
    ...    ${birth_year}=${EMPTY}    ${city}=${EMPTY}
    Fill Search Form    ${customer_number}    ${first_name}    ${last_name}    ${birth_year}    ${city}
    ${response}=    Click And Wait For Search Response    id=search-button
    RETURN    ${response}

Search Again In Ui
    [Documentation]    Uusi haku samassa näkymässä niin, ettei edellisen haun tulosta voi lukea uuden haun tuloksena:
    ...    ensin Tyhjennä ja odotus, että taulukko ja "Ei hakutuloksia." -teksti ovat poistuneet, sitten haku
    ...    ja hakuvastauksen odotus (testing-standards.md 5.3, odotukset). Käytetään, kun peräkkäisten hakujen
    ...    odotettu näkymä voi olla sama.
    [Arguments]    ${customer_number}=${EMPTY}    ${first_name}=${EMPTY}    ${last_name}=${EMPTY}
    ...    ${birth_year}=${EMPTY}    ${city}=${EMPTY}
    Click    id=search-clear-button
    Results Table Should Not Be Shown
    Wait For Elements State    id=no-results-message    hidden
    ${response}=    Search In Ui    ${customer_number}    ${first_name}    ${last_name}    ${birth_year}    ${city}
    RETURN    ${response}

Search Labels Should Be Shown
    [Documentation]    testing-standards.md 3.1: hakukenttien otsikot sanatarkasti suomeksi.
    ${ids}=    Create List    customer-number    first-name    last-name    birth-year    city
    FOR    ${id}    ${text}    IN ZIP    ${ids}    ${FIELD_LABELS}
        Get Text    id=search-${id}-label    ==    ${text}
    END

Search Fields Should Be Empty
    FOR    ${field}    IN    customer-number    first-name    last-name    birth-year    city
        Get Text    id=search-${field}    ==    ${EMPTY}
    END

# ---------------------------------------------------------------------------
# Tulostaulukko (requirements.md 5.4)
# ---------------------------------------------------------------------------
Displayed Row Numbers
    [Documentation]    Palauttaa näkyvien rivien asiakasnumerot näyttöjärjestyksessä (rivin id person-row-{nro}).
    ${elements}=    Get Elements    css=[id^="person-row-"]
    ${numbers}=    Create List
    FOR    ${element}    IN    @{elements}
        ${visible}=    Get Element States    ${element}    then    bool(value & visible)
        IF    not ${visible}    CONTINUE
        ${id}=    Get Attribute    ${element}    id
        ${nro}=    Remove String    ${id}    person-row-
        Append To List    ${numbers}    ${nro}
    END
    RETURN    ${numbers}

Displayed Row Numbers Should Equal
    [Arguments]    @{expected}
    ${actual}=    Displayed Row Numbers
    Lists Should Be Equal    ${actual}    ${expected}    msg=Displayed rows differ from expected

Displayed Rows Should Be
    [Documentation]    Odottaa, että taulukossa näkyvät täsmälleen annetut rivit annetussa järjestyksessä.
    [Arguments]    @{expected}
    Wait Until Keyword Succeeds    ${BROWSER_TIMEOUT}    250ms    Displayed Row Numbers Should Equal    @{expected}

No Rows Should Be Displayed
    Displayed Rows Should Be

Results Table Should Not Be Shown
    Wait For Elements State    id=results-table    hidden

Row Should Show Person
    [Documentation]    Rivin solut näyttävät henkilön tiedot sanatarkasti. Numerot verrataan tekstinä
    ...    (testing-standards.md 5.3).
    [Arguments]    ${nro}    ${first_name}    ${last_name}    ${birth_year}    ${city}
    Get Text    id=cell-customer-number-${nro}    ==    ${{str($nro)}}
    Get Text    id=cell-first-name-${nro}    ==    ${first_name}
    Get Text    id=cell-last-name-${nro}    ==    ${last_name}
    Get Text    id=cell-birth-year-${nro}    ==    ${{str($birth_year)}}
    Get Text    id=cell-city-${nro}    ==    ${city}

Row Should Be Editable
    [Documentation]    requirements.md 5.4, 5.5.1; testing-standards.md 3.3: alle 65-vuotiaan rivillä data-editable="true",
    ...    Muokkaa- ja Poista-painikkeet.
    [Arguments]    ${nro}
    Get Attribute    id=person-row-${nro}    data-editable    ==    true
    Get Text    id=edit-button-${nro}    ==    Muokkaa
    Get Text    id=delete-button-${nro}    ==    Poista

Row Should Not Be Editable
    [Documentation]    requirements.md 5.4, 5.5.1; testing-standards.md 3.3: 65 vuotta täyttäneen rivillä
    ...    data-editable="false" eikä Muokkaa-painiketta (edit-button-{nro} ei renderöidä); Poista-painike on käytössä.
    [Arguments]    ${nro}
    Get Attribute    id=person-row-${nro}    data-editable    ==    false
    Get Element Count    id=edit-button-${nro}    ==    0
    Get Text    id=delete-button-${nro}    ==    Poista
    Get Element States    id=delete-button-${nro}    contains    visible    enabled

Results Count Should Be
    [Documentation]    requirements.md 5.4: tulosten määrä suodatuksen jälkeen: "1 tulos", muuten "N tulosta"
    ...    (esim. "0 tulosta", "12 tulosta").
    [Arguments]    ${count}
    IF    int($count) == 1
        Get Text    id=results-count    ==    1 tulos
    ELSE
        Get Text    id=results-count    ==    ${count} tulosta
    END

Page Info Should Be
    [Documentation]    requirements.md 5.4: sivuilmaisin "Sivu X / Y".
    [Arguments]    ${page}    ${pages}
    Get Text    id=page-info    ==    Sivu ${page} / ${pages}

Click Sort
    [Documentation]    Klikkaa sarakkeen lajitteluotsikkoa (customer-number, first-name, last-name, birth-year, city).
    [Arguments]    ${column}
    Click    id=sort-${column}

Set Filter
    [Arguments]    ${column}    ${value}
    Fill Text    id=filter-${column}    ${value}

# ---------------------------------------------------------------------------
# Lisäys- ja muokkausdialogi (requirements.md 5.2, 5.5)
# ---------------------------------------------------------------------------
Open Add Dialog
    Click    id=add-person-button
    Wait For Elements State    id=person-form-dialog    visible

Open Edit Dialog
    [Arguments]    ${nro}
    Click    id=edit-button-${nro}
    Wait For Elements State    id=person-form-dialog    visible

Open Delete Dialog
    [Documentation]    requirements.md 5.6: Poista-painike avaa vahvistusdialogin; odotetaan, että dialogi on näkyvissä.
    [Arguments]    ${nro}
    Click    id=delete-button-${nro}
    Wait For Elements State    id=delete-confirm-dialog    visible

Fill Person Form
    [Documentation]    Täyttää lomakkeen kentät. Etunimi kirjataan siivouksen varmistusta varten.
    [Arguments]    ${first_name}    ${last_name}    ${birth_year}    ${city}
    ${trimmed}=    Strip String    ${first_name}
    Append To List    ${ENTERED_FIRST_NAMES}    ${trimmed}
    Fill Text    id=form-first-name    ${first_name}
    Fill Text    id=form-last-name    ${last_name}
    Fill Text    id=form-birth-year    ${birth_year}
    Fill Text    id=form-city    ${city}

Form Labels Should Be Shown
    [Documentation]    testing-standards.md 3.4: lomakkeen kenttien otsikot sanatarkasti suomeksi. Asiakasnumeron otsikko
    ...    (form-customer-number-label) näkyy vain muokkauksessa (${edit}=${True}).
    [Arguments]    ${edit}
    IF    ${edit}
        Get Text    id=form-customer-number-label    ==    ${FIELD_LABELS}[0]
    ELSE
        Get Element Count    id=form-customer-number-label    ==    0
    END
    ${ids}=    Create List    first-name    last-name    birth-year    city
    ${texts}=    Get Slice From List    ${FIELD_LABELS}    1
    FOR    ${id}    ${text}    IN ZIP    ${ids}    ${texts}
        Get Text    id=form-${id}-label    ==    ${text}
    END

Form Should Contain
    [Arguments]    ${first_name}    ${last_name}    ${birth_year}    ${city}
    Get Text    id=form-first-name    ==    ${first_name}
    Get Text    id=form-last-name    ==    ${last_name}
    Get Text    id=form-birth-year    ==    ${birth_year}
    Get Text    id=form-city    ==    ${city}

Person Form Should Be Closed
    Wait For Elements State    id=person-form-dialog    hidden

Person Form Should Stay Open
    Wait For Elements State    id=person-form-dialog    visible

Created Customer Number Should Be Shown
    [Documentation]    requirements.md 5.2: viestialueella "Henkilö lisätty. Asiakasnumero: <nro>", numero 8-numeroinen.
    ...    Numero kirjataan siivottavaksi ja palautetaan.
    ...    Edellisen lisäyksen viestiä ei lueta: ensin odotetaan dialogin sulkeutumista ja, jos ${previous}
    ...    on annettu, sitä, että näytetty numero on vaihtunut.
    [Arguments]    ${previous}=${None}
    Person Form Should Be Closed
    Wait For Elements State    id=created-customer-number    visible
    IF    $previous is not None
        Get Text    id=created-customer-number    !=    ${previous}
    END
    ${nro}=    Get Text    id=created-customer-number
    ${nro}=    Strip String    ${nro}
    Register Created Number    ${nro}
    Should Match Regexp    ${nro}    ${CUSTOMER_NUMBER_RE}
    Get Text    id=info-message    ==    Henkilö lisätty. Asiakasnumero: ${nro}
    RETURN    ${nro}

Create Person In Ui
    [Documentation]    Lisää henkilön käyttöliittymän kautta, odottaa dialogin sulkeutumisen ja palauttaa
    ...    näytetyn asiakasnumeron.
    [Arguments]    ${first_name}    ${last_name}    ${birth_year}    ${city}
    ${previous}=    Shown Created Customer Number
    Open Add Dialog
    Fill Person Form    ${first_name}    ${last_name}    ${birth_year}    ${city}
    Click    id=form-save-button
    ${nro}=    Created Customer Number Should Be Shown    ${previous}
    RETURN    ${nro}

Shown Created Customer Number
    [Documentation]    Palauttaa viestialueella näkyvän asiakasnumeron tai ${None}, jos lisäysviestiä ei näy.
    ${count}=    Get Element Count    id=created-customer-number
    IF    ${count} == 0    RETURN    ${None}
    ${nro}=    Get Text    id=created-customer-number
    RETURN    ${nro}

Field Error Should Be
    [Documentation]    Kenttäkohtainen virhe kentän alla (field: first-name, last-name, birth-year, city).
    [Arguments]    ${field}    ${message}
    Get Text    id=form-error-${field}    ==    ${message}

Field Error Should Not Exist
    [Documentation]    testing-standards.md 2: virhe-elementti renderöidään vain, kun kentässä on virhe.
    [Arguments]    ${field}
    Get Element Count    id=form-error-${field}    ==    0

Only Field Error Should Be
    [Documentation]    Vain annetussa kentässä on virhe annetulla viestillä.
    [Arguments]    ${field}    ${message}
    Field Error Should Be    ${field}    ${message}
    FOR    ${other}    IN    first-name    last-name    birth-year    city
        IF    $other != $field    Field Error Should Not Exist    ${other}
    END

# ---------------------------------------------------------------------------
# Viestit (requirements.md 5.8)
# ---------------------------------------------------------------------------
Global Error Should Be
    [Documentation]    Globaali virheilmoitus on sanatarkasti annettu viesti (requirements.md 5.8). Myös 400-haun
    ...    virhe on pelkkä backendin message ilman kenttätietoja.
    [Arguments]    ${message}
    Wait For Elements State    id=error-message    visible
    Get Text    id=error-message    ==    ${message}

Global Error Should Not Be Shown
    Wait For Elements State    id=error-message    hidden

Not Found Message
    [Arguments]    ${nro}
    RETURN    Customer ${nro} was not found. It may have been deleted by another user.

Forbidden Message
    [Documentation]    api-conventions.md 5: 403 FORBIDDEN -viesti (requirements.md 5.5.1, 5.8).
    [Arguments]    ${nro}
    RETURN    Customer ${nro} cannot be edited because the person is 65 years or older.

Error Body
    [Documentation]    Muodostaa api-conventions.md 5:n mukaisen virherungon JSON-merkkijonona.
    [Arguments]    ${code}    ${message}    @{fields}
    ${body}=    Evaluate    json.dumps({"error": {"code": $code, "message": $message, "fields": list($fields)}})
    ...    modules=json
    RETURN    ${body}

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
    ${city}=    Evaluate    ($CITY + ' 12' + 'x' * 100)[:int($length)]
    Should Be Equal As Integers    ${{len($city)}}    ${length}
    RETURN    ${city}
