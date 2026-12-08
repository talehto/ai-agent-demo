*** Settings ***
Documentation       Henkilön muokkaus käyttöliittymässä: esitäyttö, vain luku -asiakasnumero, tallennus, peruutus,
...                 validointi ja listan päivittyminen.
...                 Speksit: requirements.md 3, 5.5, 5.5.1, 5.7, 9 (kohdat 5 ja 7); testing-standards.md 3.3, 3.4.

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
    ${p}=    Api Create Person    ${TAG}Esitaytto    ${TAG}Virtanen    ${EDITABLE_YEAR}    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    customer_number=${nro}
    Open Edit Dialog    ${nro}
    Get Element States    id=person-form-title    contains    visible
    Form Labels Should Be Shown    ${True}
    Get Text    id=form-customer-number    ==    ${nro}
    Get Element States    id=form-customer-number    not contains    editable
    Form Should Contain    ${TAG}Esitaytto    ${TAG}Virtanen    ${EDITABLE_YEAR}    ${CITY}
    FOR    ${field}    IN    first-name    last-name    birth-year    city
        Field Error Should Not Exist    ${field}
    END

Person Aged 64 Can Be Edited
    [Documentation]    requirements.md 5.5, 5.5.1: alle 65-vuotiaan (raja-arvo 64, syntymävuosi kuluvasta vuodesta) rivillä on
    ...    Muokkaa-painike, dialogi avautuu esitäytettynä ja tallennus onnistuu.
    [Tags]    positive
    ${p}=    Api Create Person Aged    ${64}    ${TAG}Raja    ${TAG}Raja    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    ${year}=    Birth Year For Age    ${64}
    Search In Ui    customer_number=${nro}
    Displayed Rows Should Be    ${nro}
    Row Should Be Editable    ${nro}
    Open Edit Dialog    ${nro}
    Form Should Contain    ${TAG}Raja    ${TAG}Raja    ${year}    ${CITY}
    Fill Text    id=form-first-name    ${TAG}Rajamuokattu
    Click And Wait For Search Response    id=form-save-button
    Person Form Should Be Closed
    Row Should Show Person    ${nro}    ${TAG}Rajamuokattu    ${TAG}Raja    ${year}    ${CITY}
    Api Person Should Be    ${nro}    ${TAG}Rajamuokattu    ${TAG}Raja    ${year}    ${CITY}

Person Edited To Age 65 Is No Longer Editable
    [Documentation]    requirements.md 5.5.1: sääntö perustuu tallennettuun syntymävuoteen. Nuoremman henkilön syntymävuoden
    ...    voi muuttaa niin, että hän täyttää 65; tallennuksen jälkeen uudelleen ajetussa haussa rivi on himmennetty
    ...    (data-editable="false") eikä Muokkaa-painiketta ole.
    [Tags]    positive
    ${p}=    Api Create Person Aged    ${40}    ${TAG}Vanhenee    ${TAG}Vanhenee    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    ${year}=    Birth Year For Age    ${65}
    Search In Ui    customer_number=${nro}
    Row Should Be Editable    ${nro}
    Open Edit Dialog    ${nro}
    Fill Text    id=form-birth-year    ${year}
    Click And Wait For Search Response    id=form-save-button
    Person Form Should Be Closed
    Get Text    id=cell-birth-year-${nro}    ==    ${{str($year)}}
    Row Should Not Be Editable    ${nro}
    Api Person Should Be    ${nro}    ${TAG}Vanhenee    ${TAG}Vanhenee    ${year}    ${CITY}

Edit Replaces All Four Fields
    [Documentation]    requirements.md 5.5, 9 (kohdat 5 ja 7): tallennus korvaa kaikki neljä kenttää, dialogi suljetaan
    ...    ja voimassa oleva haku ajetaan uudelleen; asiakasnumero ei muutu.
    [Tags]    positive
    ${p}=    Api Create Person    ${TAG}Vanha    ${TAG}Vanha    ${EDITABLE_YEAR}    ${CITY}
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
    ${p}=    Api Create Person    ${TAG}Trimmaus    ${TAG}Trimmaus    ${EDITABLE_YEAR}    ${CITY}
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
    ${p}=    Api Create Person    ${TAG}Pysyva    ${TAG}Pysyva    ${EDITABLE_YEAR}    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    customer_number=${nro}
    Open Edit Dialog    ${nro}
    Fill Person Form    ${TAG}Muutettu    ${TAG}Muutettu    1999    ${CITY} Muutettu
    Click    id=form-cancel-button
    Person Form Should Be Closed
    Row Should Show Person    ${nro}    ${TAG}Pysyva    ${TAG}Pysyva    ${EDITABLE_YEAR}    ${CITY}
    Api Person Should Be    ${nro}    ${TAG}Pysyva    ${TAG}Pysyva    ${EDITABLE_YEAR}    ${CITY}
    Open Edit Dialog    ${nro}
    Form Should Contain    ${TAG}Pysyva    ${TAG}Pysyva    ${EDITABLE_YEAR}    ${CITY}

Edit With Empty Fields Is Not Saved
    [Documentation]    requirements.md 5.5, 3.1, 9 (kohdat 2 ja 5): yksikään kenttä ei saa jäädä tyhjäksi; virheet
    ...    näytetään kenttäkohtaisesti, dialogi pysyy auki eikä tietoja tallenneta.
    [Tags]    negative
    ${p}=    Api Create Person    ${TAG}Tyhjaksi    ${TAG}Tyhjaksi    ${EDITABLE_YEAR}    ${CITY}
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
    Api Person Should Be    ${nro}    ${TAG}Tyhjaksi    ${TAG}Tyhjaksi    ${EDITABLE_YEAR}    ${CITY}

Edit With Single Empty Field Is Not Saved
    [Documentation]    requirements.md 5.5, 9 (kohta 5): yhdenkin kentän tyhjentäminen estää tallennuksen.
    [Tags]    negative
    ${p}=    Api Create Person    ${TAG}Yksi    ${TAG}Yksi    ${EDITABLE_YEAR}    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    customer_number=${nro}
    Open Edit Dialog    ${nro}
    Fill Text    id=form-last-name    ${SPACE * 3}
    Click    id=form-save-button
    Only Field Error Should Be    last-name    ${MSG_LN_REQUIRED}
    Person Form Should Stay Open
    Api Person Should Be    ${nro}    ${TAG}Yksi    ${TAG}Yksi    ${EDITABLE_YEAR}    ${CITY}

Edit With Invalid Values Shows Field Errors
    [Documentation]    requirements.md 5.5, 3.1: validointi ja virheiden näyttö toimivat kuten lisäyksessä.
    [Tags]    negative
    ${p}=    Api Create Person    ${TAG}Virheet    ${TAG}Virheet    ${EDITABLE_YEAR}    ${CITY}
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
    Api Person Should Be    ${nro}    ${TAG}Virheet    ${TAG}Virheet    ${EDITABLE_YEAR}    ${CITY}

Edited Person Leaves Search Results When No Longer Matching
    [Documentation]    requirements.md 5.5, 5.7: tallennuksen jälkeen haku ajetaan uudelleen samoilla ehdoilla, joten
    ...    henkilö, joka ei enää vastaa hakuehtoja, poistuu listalta.
    [Tags]    positive
    ${stay}=    Api Create Person    ${TAG}Jaa    ${TAG}Jaa    ${EDITABLE_YEAR}    ${TAG} Ennen
    ${move}=    Api Create Person    ${TAG}Siirtyy    ${TAG}Siirtyy    ${EDITABLE_YEAR}    ${TAG} Ennen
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
    # Iät 56, 46 ja 36 (muokattavia), muokkauksen jälkeen a:n ikä 26; syntymävuodet kuluvasta vuodesta.
    ${a}=    Api Create Person Aged    ${56}    ${TAG}Aaa    ${TAG}Kept    ${TAG} Sailyy
    ${b}=    Api Create Person Aged    ${46}    ${TAG}Bbb    ${TAG}Kept    ${TAG} Sailyy
    ${c}=    Api Create Person Aged    ${36}    ${TAG}Ccc    ${TAG}Kept    ${TAG} Sailyy
    ${x}=    Api Create Person Aged    ${50}    ${TAG}Xxx    ${TAG}Muu    ${TAG} Sailyy
    ${new_year}=    Birth Year For Age    ${26}
    Search In Ui    city=${TAG} Sailyy
    Set Filter    last-name    kept
    Displayed Rows Should Be    ${a}[customer_number]    ${b}[customer_number]    ${c}[customer_number]
    Click Sort    birth-year
    Click Sort    birth-year
    Displayed Rows Should Be    ${c}[customer_number]    ${b}[customer_number]    ${a}[customer_number]
    Open Edit Dialog    ${a}[customer_number]
    Fill Text    id=form-birth-year    ${new_year}
    Click And Wait For Search Response    id=form-save-button
    Person Form Should Be Closed
    Get Text    id=filter-last-name    ==    kept
    Displayed Rows Should Be    ${a}[customer_number]    ${c}[customer_number]    ${b}[customer_number]
    Get Text    id=cell-birth-year-${a}[customer_number]    ==    ${new_year}
    Get Element Count    id=person-row-${x}[customer_number]    ==    0
