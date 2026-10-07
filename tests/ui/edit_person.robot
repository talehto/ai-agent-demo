*** Settings ***
Documentation       Henkilön muokkaus käyttöliittymässä: esitäyttö, vain luku -asiakasnumero, tallennus, peruutus,
...                 validointi ja listan päivittyminen.
...                 Speksit: requirements.md 3, 5.5, 5.7, 9 (kohdat 5 ja 7); testing-standards.md 3.4.

Resource            resources/ui.resource

Suite Setup         Initialize Ui Suite
Suite Teardown      Cleanup Ui Suite
Test Setup          Reset Ui

Test Tags           edit


*** Test Cases ***
Edit Dialog Is Prefilled And Customer Number Is Read Only
    [Documentation]    requirements.md 5.5: Muokkaa avaa lomakedialogin, jossa nykyiset tiedot on esitäytetty, ja
    ...    asiakasnumero näytetään vain luku -tietona. testing-standards.md 3.4: kenttien otsikot sanatarkasti,
    ...    muokkauksessa myös "Asiakasnumero" (form-customer-number-label).
    [Tags]    positive
    ${p}=    Api Create Person    ${TAG}Esitaytto    ${TAG}Virtanen    1978    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    customer_number=${nro}
    Open Edit Dialog    ${nro}
    Get Element States    id=person-form-title    contains    visible
    Form Labels Should Be Shown    ${True}
    Get Text    id=form-customer-number    ==    ${nro}
    Get Element States    id=form-customer-number    not contains    editable
    Form Should Contain    ${TAG}Esitaytto    ${TAG}Virtanen    1978    ${CITY}
    FOR    ${field}    IN    first-name    last-name    birth-year    city
        Field Error Should Not Exist    ${field}
    END

Edit Replaces All Four Fields
    [Documentation]    requirements.md 5.5, 9 (kohdat 5 ja 7): tallennus korvaa kaikki neljä kenttää, dialogi suljetaan
    ...    ja voimassa oleva haku ajetaan uudelleen; asiakasnumero ei muutu.
    [Tags]    positive
    ${p}=    Api Create Person    ${TAG}Vanha    ${TAG}Vanha    1978    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    customer_number=${nro}
    Open Edit Dialog    ${nro}
    Fill Person Form    ${TAG}Uusi    ${TAG}Uusinen    1999    ${CITY} Uusi
    Click And Wait For Search Response    id=form-save-button
    Person Form Should Be Closed
    Displayed Rows Should Be    ${nro}
    Row Should Show Person    ${nro}    ${TAG}Uusi    ${TAG}Uusinen    1999    ${CITY} Uusi
    Api Person Should Be    ${nro}    ${TAG}Uusi    ${TAG}Uusinen    1999    ${CITY} Uusi

Edited Values Are Trimmed
    [Documentation]    requirements.md 3, 5.5: muokkauksessa alun ja lopun välilyönnit poistetaan ennen tallennusta.
    [Tags]    positive
    ${p}=    Api Create Person    ${TAG}Trimmaus    ${TAG}Trimmaus    1978    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    customer_number=${nro}
    Open Edit Dialog    ${nro}
    Fill Person Form    ${SPACE * 2}${TAG}Trimmattu${SPACE}    ${SPACE}${TAG}Trimmattu${SPACE * 2}    1979
    ...    ${SPACE}${CITY} Trimmattu${SPACE}
    Click And Wait For Search Response    id=form-save-button
    Person Form Should Be Closed
    Row Should Show Person    ${nro}    ${TAG}Trimmattu    ${TAG}Trimmattu    1979    ${CITY} Trimmattu
    Api Person Should Be    ${nro}    ${TAG}Trimmattu    ${TAG}Trimmattu    1979    ${CITY} Trimmattu

Cancel Closes Edit Dialog Without Saving
    [Documentation]    requirements.md 5.5: Peruuta sulkee dialogin tallentamatta.
    [Tags]    negative
    ${p}=    Api Create Person    ${TAG}Pysyva    ${TAG}Pysyva    1978    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    customer_number=${nro}
    Open Edit Dialog    ${nro}
    Fill Person Form    ${TAG}Muutettu    ${TAG}Muutettu    1999    ${CITY} Muutettu
    Click    id=form-cancel-button
    Person Form Should Be Closed
    Row Should Show Person    ${nro}    ${TAG}Pysyva    ${TAG}Pysyva    1978    ${CITY}
    Api Person Should Be    ${nro}    ${TAG}Pysyva    ${TAG}Pysyva    1978    ${CITY}
    Open Edit Dialog    ${nro}
    Form Should Contain    ${TAG}Pysyva    ${TAG}Pysyva    1978    ${CITY}

Edit With Empty Fields Is Not Saved
    [Documentation]    requirements.md 5.5, 3.1, 9 (kohdat 2 ja 5): yksikään kenttä ei saa jäädä tyhjäksi; virheet
    ...    näytetään kenttäkohtaisesti, dialogi pysyy auki eikä tietoja tallenneta.
    [Tags]    negative
    ${p}=    Api Create Person    ${TAG}Tyhjaksi    ${TAG}Tyhjaksi    1978    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    customer_number=${nro}
    Open Edit Dialog    ${nro}
    Fill Person Form    ${EMPTY}    ${EMPTY}    ${EMPTY}    ${EMPTY}
    Click    id=form-save-button
    Field Error Should Be    first-name    ${MSG_FN_REQUIRED}
    Field Error Should Be    last-name    ${MSG_LN_REQUIRED}
    Field Error Should Be    birth-year    ${MSG_BY_REQUIRED}
    Field Error Should Be    city    ${MSG_CITY_REQUIRED}
    Person Form Should Stay Open
    Api Person Should Be    ${nro}    ${TAG}Tyhjaksi    ${TAG}Tyhjaksi    1978    ${CITY}

Edit With Single Empty Field Is Not Saved
    [Documentation]    requirements.md 5.5, 9 (kohta 5): yhdenkin kentän tyhjentäminen estää tallennuksen.
    [Tags]    negative
    ${p}=    Api Create Person    ${TAG}Yksi    ${TAG}Yksi    1978    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    customer_number=${nro}
    Open Edit Dialog    ${nro}
    Fill Text    id=form-last-name    ${SPACE * 3}
    Click    id=form-save-button
    Only Field Error Should Be    last-name    ${MSG_LN_REQUIRED}
    Person Form Should Stay Open
    Api Person Should Be    ${nro}    ${TAG}Yksi    ${TAG}Yksi    1978    ${CITY}

Edit With Invalid Values Shows Field Errors
    [Documentation]    requirements.md 5.5, 3.1: validointi ja virheiden näyttö toimivat kuten lisäyksessä.
    [Tags]    negative
    ${p}=    Api Create Person    ${TAG}Virheet    ${TAG}Virheet    1978    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    ${long_city}=    City Of Length    51
    Search In Ui    customer_number=${nro}
    Open Edit Dialog    ${nro}
    Fill Person Form    ${TAG}3    ${TAG}'a    1899    ${long_city}
    Click    id=form-save-button
    Field Error Should Be    first-name    ${MSG_FN_CHARS}
    Field Error Should Be    last-name    ${MSG_LN_CHARS}
    Field Error Should Be    birth-year    ${MSG_BY_RANGE}
    Field Error Should Be    city    ${MSG_CITY_LENGTH}
    Person Form Should Stay Open
    Api Person Should Be    ${nro}    ${TAG}Virheet    ${TAG}Virheet    1978    ${CITY}

Edited Person Leaves Search Results When No Longer Matching
    [Documentation]    requirements.md 5.5, 5.7: tallennuksen jälkeen haku ajetaan uudelleen samoilla ehdoilla, joten
    ...    henkilö, joka ei enää vastaa hakuehtoja, poistuu listalta.
    [Tags]    positive
    ${stay}=    Api Create Person    ${TAG}Jaa    ${TAG}Jaa    1978    ${TAG} Ennen
    ${move}=    Api Create Person    ${TAG}Siirtyy    ${TAG}Siirtyy    1978    ${TAG} Ennen
    Search In Ui    city=${TAG} Ennen
    ${both}=    Numbers Of    ${stay}    ${move}
    Displayed Rows Should Be    @{both}
    Open Edit Dialog    ${move}[customer_number]
    Fill Text    id=form-city    ${TAG} Jalkeen
    Click And Wait For Search Response    id=form-save-button
    Person Form Should Be Closed
    Displayed Rows Should Be    ${stay}[customer_number]
    Get Element Count    id=person-row-${move}[customer_number]    ==    0

Filters And Sort Are Kept After Edit
    [Documentation]    requirements.md 5.7, 9 (kohta 7): muokkauksen jälkeen haku ajetaan uudelleen, ja taulukon
    ...    suodattimet ja lajittelu säilyvät; muuttunut arvo vaikuttaa järjestykseen.
    [Tags]    positive
    ${a}=    Api Create Person    ${TAG}Aaa    ${TAG}Kept    1970    ${TAG} Sailyy
    ${b}=    Api Create Person    ${TAG}Bbb    ${TAG}Kept    1980    ${TAG} Sailyy
    ${c}=    Api Create Person    ${TAG}Ccc    ${TAG}Kept    1990    ${TAG} Sailyy
    ${x}=    Api Create Person    ${TAG}Xxx    ${TAG}Muu    1960    ${TAG} Sailyy
    Search In Ui    city=${TAG} Sailyy
    Set Filter    last-name    kept
    Displayed Rows Should Be    ${a}[customer_number]    ${b}[customer_number]    ${c}[customer_number]
    Click Sort    birth-year
    Click Sort    birth-year
    Displayed Rows Should Be    ${c}[customer_number]    ${b}[customer_number]    ${a}[customer_number]
    Open Edit Dialog    ${a}[customer_number]
    Fill Text    id=form-birth-year    2000
    Click And Wait For Search Response    id=form-save-button
    Person Form Should Be Closed
    Get Text    id=filter-last-name    ==    kept
    Displayed Rows Should Be    ${a}[customer_number]    ${c}[customer_number]    ${b}[customer_number]
    Get Text    id=cell-birth-year-${a}[customer_number]    ==    2000
    Get Element Count    id=person-row-${x}[customer_number]    ==    0
