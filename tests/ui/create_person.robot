*** Settings ***
Documentation       Henkilön lisäys käyttöliittymässä: dialogi, asiakasnumeron näyttö ja listan päivittyminen.
...                 Speksit: requirements.md 2.2, 2.3, 5.2, 5.7, 9 (kohdat 1 ja 7); testing-standards.md 3.2, 3.4.

Resource            resources/ui.resource

Suite Setup         Initialize Ui Suite
Suite Teardown      Cleanup Ui Suite
Test Setup          Reset Ui

Test Tags           create


*** Test Cases ***
Add Dialog Opens With Empty Fields
    [Documentation]    requirements.md 5.2: "Lisää henkilö" avaa lomakedialogin, jossa ovat tyhjät kentät Etunimi,
    ...    Sukunimi, Syntymävuosi ja Paikkakunta (otsikot sanatarkasti, testing-standards.md 3.4). Asiakasnumero
    ...    ja sen otsikko (form-customer-number-label) näytetään vain muokkauksessa.
    [Tags]    positive
    Open Add Dialog
    Get Element States    id=person-form-title    contains    visible
    Form Labels Should Be Shown    ${False}
    Form Should Contain    ${EMPTY}    ${EMPTY}    ${EMPTY}    ${EMPTY}
    FOR    ${field}    IN    first-name    last-name    birth-year    city
        Get Element States    id=form-${field}    contains    visible    editable
        Field Error Should Not Exist    ${field}
    END
    Get Element Count    id=form-customer-number    ==    0
    Get Element States    id=form-save-button    contains    visible    enabled
    Get Text    id=form-cancel-button    ==    Peruuta

Create Person Shows Generated Customer Number
    [Documentation]    requirements.md 5.2, 9 (kohta 1): onnistuneen lisäyksen jälkeen dialogi suljetaan ja
    ...    viestialueella näytetään "Henkilö lisätty. Asiakasnumero: <8 numeroa>". Tiedot tallentuvat sellaisenaan.
    [Tags]    positive
    Open Add Dialog
    Fill Person Form    ${TAG}Matti    ${TAG}Virtanen    1978    ${CITY}
    Click    id=form-save-button
    ${nro}=    Created Customer Number Should Be Shown
    Person Form Should Be Closed
    Api Person Should Be    ${nro}    ${TAG}Matti    ${TAG}Virtanen    1978    ${CITY}

Created Values Are Trimmed
    [Documentation]    requirements.md 3: alun ja lopun välilyönnit poistetaan ennen tallennusta.
    [Tags]    positive
    ${nro}=    Create Person In Ui    ${SPACE * 2}${TAG}Trimmi${SPACE * 2}    ${SPACE}${TAG}Trim${SPACE}
    ...    1980    ${SPACE * 2}${CITY} Trim${SPACE * 2}
    Api Person Should Be    ${nro}    ${TAG}Trimmi    ${TAG}Trim    1980    ${CITY} Trim

Duplicate Persons Get Different Customer Numbers
    [Documentation]    requirements.md 2.2, 2.3: samoilla tiedoilla voi lisätä useita henkilöitä, ja heidät erottaa
    ...    yksilöllinen asiakasnumero.
    [Tags]    positive
    ${first}=    Create Person In Ui    ${TAG}Tupla    ${TAG}Tupla    1990    ${CITY}
    ${second}=    Create Person In Ui    ${TAG}Tupla    ${TAG}Tupla    1990    ${CITY}
    Should Not Be Equal    ${first}    ${second}
    Api Person Should Be    ${first}    ${TAG}Tupla    ${TAG}Tupla    1990    ${CITY}
    Api Person Should Be    ${second}    ${TAG}Tupla    ${TAG}Tupla    1990    ${CITY}

Cancel Closes Add Dialog Without Saving
    [Documentation]    requirements.md 5.2, 5.5: Peruuta sulkee lomakedialogin tallentamatta.
    [Tags]    negative
    Open Add Dialog
    Fill Person Form    ${TAG}Peruttu    ${TAG}Peruttu    1980    ${CITY}
    Click    id=form-cancel-button
    Person Form Should Be Closed
    Api Should Find No Persons    first_name=${TAG}Peruttu

Add Dialog Is Empty After Previous Add
    [Documentation]    requirements.md 5.2: uusi lisäys alkaa tyhjällä lomakkeella. Create Person In Ui odottaa
    ...    edellisen dialogin sulkeutumisen ennen uuden avaamista.
    [Tags]    positive
    Create Person In Ui    ${TAG}Edellinen    ${TAG}Edellinen    1980    ${CITY}
    Open Add Dialog
    Form Should Contain    ${EMPTY}    ${EMPTY}    ${EMPTY}    ${EMPTY}

Matching New Person Appears In Active Search
    [Documentation]    requirements.md 5.2, 5.7, 9 (kohta 7): voimassa oleva haku ajetaan uudelleen samoilla ehdoilla,
    ...    ja hakuehtoja vastaava uusi henkilö näkyy listalla.
    [Tags]    positive
    ${existing}=    Api Create Person    ${TAG}Olemassa    ${TAG}Lista    1970    ${TAG} Listaus
    Search In Ui    city=${TAG} Listaus
    Displayed Rows Should Be    ${existing}[customer_number]
    Open Add Dialog
    Fill Person Form    ${TAG}Uusi    ${TAG}Lista    1971    ${TAG} Listaus
    Click And Wait For Search Response    id=form-save-button
    ${nro}=    Created Customer Number Should Be Shown
    ${expected}=    Evaluate    sorted([$existing['customer_number'], $nro], key=int)
    Displayed Rows Should Be    @{expected}
    Row Should Show Person    ${nro}    ${TAG}Uusi    ${TAG}Lista    1971    ${TAG} Listaus
    Results Count Should Be    2

Non Matching New Person Does Not Appear In Active Search
    [Documentation]    requirements.md 5.2, 5.7: haku ajetaan uudelleen, mutta uusi henkilö näkyy vain, jos hän vastaa
    ...    hakuehtoja. Jotta uudelleen ajetun haun tulos muuttuu näkyvästi (testing-standards.md 5.3, odotukset),
    ...    hakua vastaava merkkihenkilö poistetaan rajapinnan kautta dialogin ollessa auki. Tallennuksen jälkeen
    ...    odotetaan, että merkkihenkilön rivi on poistunut, ja vasta sitten tarkistetaan uuden henkilön puuttuminen.
    [Tags]    positive
    ${existing}=    Api Create Person    ${TAG}Olemassa    ${TAG}Rajattu    1970    ${TAG} Rajaus
    ${marker}=    Api Create Person    ${TAG}Merkki    ${TAG}Rajattu    1972    ${TAG} Rajaus
    Search In Ui    city=${TAG} Rajaus
    ${both}=    Numbers Of    ${existing}    ${marker}
    Displayed Rows Should Be    @{both}
    Open Add Dialog
    Fill Person Form    ${TAG}Muualla    ${TAG}Rajattu    1971    ${TAG} Muualla
    Api Delete Person    ${marker}[customer_number]
    Click And Wait For Search Response    id=form-save-button
    ${nro}=    Created Customer Number Should Be Shown
    Displayed Rows Should Be    ${existing}[customer_number]
    Get Element Count    id=person-row-${nro}    ==    0

No List Is Shown After Add Without Active Search
    [Documentation]    requirements.md 5.2, 5.3: ilman voimassa olevaa hakua lisäyksen jälkeen ei tehdä hakupyyntöä,
    ...    ja lista pysyy tyhjänä.
    [Tags]    positive
    Open Add Dialog
    Fill Person Form    ${TAG}Eihakua    ${TAG}Eihakua    1980    ${CITY}
    No Search Request Should Be Sent    id=form-save-button
    ${nro}=    Created Customer Number Should Be Shown
    No Rows Should Be Displayed
    Get Element Count    id=person-row-${nro}    ==    0

Filters And Sort Are Kept After Add
    [Documentation]    requirements.md 5.7: lisäyksen jälkeen haku ajetaan uudelleen, ja taulukon suodattimet ja
    ...    lajittelu säilyvät.
    [Tags]    positive
    ${a}=    Api Create Person    ${TAG}Aaa    ${TAG}Suodatus    1970    ${TAG} Sailyy
    ${c}=    Api Create Person    ${TAG}Ccc    ${TAG}Suodatus    1971    ${TAG} Sailyy
    ${x}=    Api Create Person    ${TAG}Xxx    ${TAG}Muu    1972    ${TAG} Sailyy
    Search In Ui    city=${TAG} Sailyy
    Set Filter    last-name    suodatus
    Displayed Rows Should Be    ${a}[customer_number]    ${c}[customer_number]
    Click Sort    first-name
    Click Sort    first-name
    Displayed Rows Should Be    ${c}[customer_number]    ${a}[customer_number]
    Open Add Dialog
    Fill Person Form    ${TAG}Bbb    ${TAG}Suodatus    1973    ${TAG} Sailyy
    Click And Wait For Search Response    id=form-save-button
    ${b}=    Created Customer Number Should Be Shown
    Get Text    id=filter-last-name    ==    suodatus
    Displayed Rows Should Be    ${c}[customer_number]    ${b}    ${a}[customer_number]
    Get Element Count    id=person-row-${x}[customer_number]    ==    0
