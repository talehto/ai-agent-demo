*** Settings ***
Documentation       Henkilön poisto käyttöliittymässä: vahvistusdialogi, peruutus, pysyvä poisto ja listan päivittyminen.
...                 Speksit: requirements.md 5.5.1, 5.6, 5.7, 9 (kohdat 6 ja 7); testing-standards.md 2, 3.3, 3.5.

Resource            resources/ui.resource

Suite Setup         Initialize Ui Suite
Suite Teardown      Cleanup Ui Suite
Test Setup          Reset Ui

Test Tags           delete


*** Test Cases ***
Delete Button Opens Confirmation Dialog
    [Documentation]    requirements.md 5.6, 9 (kohta 6): Poista avaa sovelluksen oman vahvistusdialogin, jossa on teksti
    ...    "Haluatko varmasti poistaa?" sekä henkilön nimi ja asiakasnumero; painikkeet Poista ja Peruuta.
    [Tags]    positive
    ${p}=    Api Create Person    ${TAG}Poistettava    ${TAG}Henkilo    1978    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    customer_number=${nro}
    Open Delete Dialog    ${nro}
    Get Text    id=delete-confirm-text    *=    ${TXT_DELETE_QUESTION}
    Get Text    id=delete-confirm-text    *=    ${TAG}Poistettava
    Get Text    id=delete-confirm-text    *=    ${TAG}Henkilo
    Get Text    id=delete-confirm-text    *=    ${nro}
    Get Text    id=delete-confirm-button    ==    Poista
    Get Text    id=delete-cancel-button    ==    Peruuta

Cancel Keeps Person
    [Documentation]    requirements.md 5.6: Peruuta sulkee vahvistusdialogin, eikä henkilöä poisteta.
    [Tags]    negative
    ${p}=    Api Create Person    ${TAG}Sailyva    ${TAG}Sailyva    1978    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    customer_number=${nro}
    Open Delete Dialog    ${nro}
    Click    id=delete-cancel-button
    Wait For Elements State    id=delete-confirm-dialog    hidden
    Displayed Rows Should Be    ${nro}
    Api Person Should Be    ${nro}    ${TAG}Sailyva    ${TAG}Sailyva    1978    ${CITY}

Confirm Deletes Person Permanently And Refreshes List
    [Documentation]    requirements.md 5.6, 5.7, 9 (kohdat 6 ja 7): vahvistus poistaa henkilön pysyvästi, ja voimassa
    ...    oleva haku ajetaan uudelleen; muut hakutulokset säilyvät.
    [Tags]    positive
    ${keep}=    Api Create Person    ${TAG}Jaava    ${TAG}Poisto    1978    ${TAG} Poisto
    ${remove}=    Api Create Person    ${TAG}Lahteva    ${TAG}Poisto    1979    ${TAG} Poisto
    Search In Ui    city=${TAG} Poisto
    ${both}=    Numbers Of    ${keep}    ${remove}
    Displayed Rows Should Be    @{both}
    Open Delete Dialog    ${remove}[customer_number]
    Click And Wait For Search Response    id=delete-confirm-button
    Wait For Elements State    id=delete-confirm-dialog    hidden
    Displayed Rows Should Be    ${keep}[customer_number]
    Get Element Count    id=person-row-${remove}[customer_number]    ==    0
    Api Person Should Not Exist    ${remove}[customer_number]
    Api Person Should Be    ${keep}[customer_number]    ${TAG}Jaava    ${TAG}Poisto    1978    ${TAG} Poisto

Person Aged 65 Can Be Deleted
    [Documentation]    requirements.md 5.4, 5.5.1, 5.6: 65 vuotta täyttäneen (raja-arvo, syntymävuosi kuluvasta vuodesta)
    ...    himmennetyllä rivillä Poista-painike toimii normaalisti: vahvistus poistaa henkilön, haku ajetaan uudelleen
    ...    ja muut tulokset säilyvät.
    [Tags]    positive
    ${keep}=    Api Create Person Aged    ${30}    ${TAG}Jaava    ${TAG}Seniorit    ${TAG} Seniorit
    ${senior}=    Api Create Person Aged    ${65}    ${TAG}Seniori    ${TAG}Seniorit    ${TAG} Seniorit
    ${nro}=    Set Variable    ${senior}[customer_number]
    Search In Ui    city=${TAG} Seniorit
    ${both}=    Numbers Of    ${keep}    ${senior}
    Displayed Rows Should Be    @{both}
    Row Should Not Be Editable    ${nro}
    Open Delete Dialog    ${nro}
    Get Text    id=delete-confirm-text    *=    ${TAG}Seniori
    Get Text    id=delete-confirm-text    *=    ${nro}
    Click And Wait For Search Response    id=delete-confirm-button
    Wait For Elements State    id=delete-confirm-dialog    hidden
    Displayed Rows Should Be    ${keep}[customer_number]
    Get Element Count    id=person-row-${nro}    ==    0
    Api Person Should Not Exist    ${nro}

Deleting Last Search Result Shows No Results
    [Documentation]    requirements.md 5.3, 5.6: kun ainoa hakutulos poistetaan, uudelleen ajettu haku näyttää "Ei hakutuloksia.".
    [Tags]    positive
    ${p}=    Api Create Person    ${TAG}Ainoa    ${TAG}Ainoa    1978    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    customer_number=${nro}
    Displayed Rows Should Be    ${nro}
    Open Delete Dialog    ${nro}
    Click And Wait For Search Response    id=delete-confirm-button
    Wait For Elements State    id=delete-confirm-dialog    hidden
    Get Text    id=no-results-message    ==    ${TXT_NO_RESULTS}
    No Rows Should Be Displayed
    Api Person Should Not Exist    ${nro}

Deleting Only Row Of Last Page Moves To Last Existing Page
    [Documentation]    requirements.md 5.7: jos nykyinen sivu ei enää ole olemassa, siirrytään viimeiselle sivulle.
    [Tags]    positive
    ${persons}=    Create List
    FOR    ${i}    IN RANGE    21
        ${p}=    Api Create Person    ${TAG}Sivu    ${TAG}Sivutus    ${{1950 + $i}}    ${TAG} Sivutus
        Append To List    ${persons}    ${p}
    END
    ${numbers}=    Numbers Of    @{persons}
    Search In Ui    city=${TAG} Sivutus
    Page Info Should Be    1    2
    Click    id=page-next-button
    Displayed Rows Should Be    ${numbers}[20]
    Page Info Should Be    2    2
    Open Delete Dialog    ${numbers}[20]
    Click And Wait For Search Response    id=delete-confirm-button
    Wait For Elements State    id=delete-confirm-dialog    hidden
    ${first_page}=    Get Slice From List    ${numbers}    0    20
    Displayed Rows Should Be    @{first_page}
    Page Info Should Be    1    1
    Results Count Should Be    20

Filters And Sort Are Kept After Delete
    [Documentation]    requirements.md 5.7: poiston jälkeen haku ajetaan uudelleen, ja taulukon suodattimet ja lajittelu säilyvät.
    [Tags]    positive
    ${a}=    Api Create Person    ${TAG}Aaa    ${TAG}Kept    1970    ${TAG} Sailyy
    ${b}=    Api Create Person    ${TAG}Bbb    ${TAG}Kept    1980    ${TAG} Sailyy
    ${c}=    Api Create Person    ${TAG}Ccc    ${TAG}Kept    1990    ${TAG} Sailyy
    ${x}=    Api Create Person    ${TAG}Xxx    ${TAG}Muu    1960    ${TAG} Sailyy
    Search In Ui    city=${TAG} Sailyy
    Set Filter    last-name    kept
    Displayed Rows Should Be    ${a}[customer_number]    ${b}[customer_number]    ${c}[customer_number]
    Click Sort    first-name
    Click Sort    first-name
    Displayed Rows Should Be    ${c}[customer_number]    ${b}[customer_number]    ${a}[customer_number]
    Open Delete Dialog    ${b}[customer_number]
    Click And Wait For Search Response    id=delete-confirm-button
    Wait For Elements State    id=delete-confirm-dialog    hidden
    Get Text    id=filter-last-name    ==    kept
    Displayed Rows Should Be    ${c}[customer_number]    ${a}[customer_number]
    Get Element Count    id=person-row-${x}[customer_number]    ==    0
    Api Person Should Not Exist    ${b}[customer_number]
