*** Settings ***
Documentation       Virhetilanteet käyttöliittymässä: 404 (poistettu henkilö), 403 (muokkaus estetty, henkilö täyttänyt 65),
...                 400 (virheellinen haku), verkkokatko,
...                 backend alhaalla (yhteysvirhe ja 502/503/504), tuntematon virhe sekä globaalin virheilmoituksen
...                 sulkeminen ja lomakedialogin säilyminen virheessä.
...                 Speksit: requirements.md 5.5.1, 5.8, 9 (kohdat 8 ja 9); api-conventions.md 4.3, 5;
...                 testing-standards.md 3.2, 5.3.
...
...                 403 tuotetaan reitityksellä (Mock Api Response PUT 403): oikea backend palauttaa 403 vain 65 vuotta
...                 täyttäneelle, jonka rivillä ei ole Muokkaa-painiketta.
...
...                 Verkkokatko tuotetaan Browser-kirjaston offline-tilalla (Set Offline). Backendin alhaalla olo ja
...                 502/503/504 tuotetaan reitityksellä (resources/browser_network.js). HTTP 500 on rajattu
...                 testauksen ulkopuolelle (testing-standards.md 4.3, 5.3); tuntematon virhe testataan
...                 rajapinnassa käyttämättömällä statuksella 409.

Resource            resources/ui.resource

Suite Setup         Initialize Ui Suite
Suite Teardown      Cleanup Ui Suite
Test Setup          Reset Ui
Test Teardown       Reset Network

Test Tags           errors


*** Test Cases ***
Editing Deleted Person Shows Not Found Error
    [Documentation]    requirements.md 5.8, 9 (kohta 8): 404 muokkauksessa -> globaali virhe backendin message
    ...    "Customer <nro> was not found. It may have been deleted by another user.", dialogi suljetaan ja haku
    ...    ajetaan uudelleen.
    [Tags]    negative
    ${p}=    Api Create Person    ${TAG}Kadonnut    ${TAG}Muokkaus    ${EDITABLE_YEAR}    ${TAG} Kadonneet
    ${other}=    Api Create Person    ${TAG}Toinen    ${TAG}Muokkaus    1979    ${TAG} Kadonneet
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    city=${TAG} Kadonneet
    ${both}=    Numbers Of    ${p}    ${other}
    Displayed Rows Should Be    @{both}
    Open Edit Dialog    ${nro}
    Api Delete Person    ${nro}
    Fill Text    id=form-first-name    ${TAG}Muutettu
    Click And Wait For Search Response    id=form-save-button
    ${message}=    Not Found Message    ${nro}
    Global Error Should Be    ${message}
    Person Form Should Be Closed
    Displayed Rows Should Be    ${other}[customer_number]
    Api Person Should Not Exist    ${nro}

Edit Forbidden Shows Backend Message And Refreshes Search
    [Documentation]    requirements.md 5.5.1, 5.8; api-conventions.md 4.3, 5: kun päivitys saa vastauksen 403 FORBIDDEN,
    ...    globaali virhe on sanatarkasti backendin message "Customer <nro> cannot be edited because the person is
    ...    65 years or older.", dialogi suljetaan ja haku ajetaan uudelleen. Tietoja ei muuteta.
    [Tags]    negative
    ${p}=    Api Create Person Aged    ${64}    ${TAG}Estetty    ${TAG}Esto    ${TAG} Estetyt
    ${other}=    Api Create Person Aged    ${30}    ${TAG}Toinen    ${TAG}Esto    ${TAG} Estetyt
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    city=${TAG} Estetyt
    ${both}=    Numbers Of    ${p}    ${other}
    Displayed Rows Should Be    @{both}
    ${message}=    Forbidden Message    ${nro}
    ${body}=    Error Body    FORBIDDEN    ${message}
    Mock Api Response    PUT    403    ${body}
    Open Edit Dialog    ${nro}
    Fill Text    id=form-first-name    ${TAG}Muutettu
    Click And Wait For Search Response    id=form-save-button
    Global Error Should Be    ${message}
    Person Form Should Be Closed
    Displayed Rows Should Be    @{both}
    Api Person Should Be    ${nro}    ${TAG}Estetty    ${TAG}Esto    ${p}[birth_year]    ${TAG} Estetyt

Deleting Deleted Person Shows Not Found Error
    [Documentation]    requirements.md 5.8, 9 (kohta 8): 404 poistossa -> globaali virhe backendin message,
    ...    vahvistusdialogi suljetaan ja haku ajetaan uudelleen.
    [Tags]    negative
    ${p}=    Api Create Person    ${TAG}Kadonnut    ${TAG}Poisto    1978    ${TAG} Poistetut
    ${other}=    Api Create Person    ${TAG}Toinen    ${TAG}Poisto    1979    ${TAG} Poistetut
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    city=${TAG} Poistetut
    ${both}=    Numbers Of    ${p}    ${other}
    Displayed Rows Should Be    @{both}
    Open Delete Dialog    ${nro}
    Api Delete Person    ${nro}
    Click And Wait For Search Response    id=delete-confirm-button
    ${message}=    Not Found Message    ${nro}
    Global Error Should Be    ${message}
    Wait For Elements State    id=delete-confirm-dialog    hidden
    Displayed Rows Should Be    ${other}[customer_number]

Invalid Search Parameter Shows Bad Request Error
    [Documentation]    requirements.md 5.8, api-conventions.md 4.2, 5: syntymävuosi, joka ei ole kokonaisluku, ->
    ...    backend 400 -> globaali virhe on sanatarkasti pelkkä backendin message "Invalid search parameter."
    ...    ilman kenttätietoja.
    [Tags]    negative
    ${response}=    Search In Ui    last_name=${TAG}    birth_year=abc
    Should Be Equal As Integers    ${response}[status]    400
    Global Error Should Be    ${MSG_BAD_SEARCH}
    No Rows Should Be Displayed

Network Down Shows No Network Connection Error On Search
    [Documentation]    requirements.md 5.8, 9 (kohta 9): fetch epäonnistuu ja navigator.onLine === false ->
    ...    "No network connection. Check your connection and try again.".
    [Tags]    negative
    Fill Search Form    last_name=${TAG}
    Set Offline    ${True}
    Click    id=search-button
    Global Error Should Be    ${MSG_NETWORK}

Backend Not Responding Shows Service Unavailable Error On Search
    [Documentation]    requirements.md 5.8, 9 (kohta 9): fetch epäonnistuu verkon ollessa päällä ->
    ...    "The service is currently unavailable. Please try again later.".
    [Tags]    negative
    Abort Api Requests    *
    Search Expecting Global Error    ${MSG_UNAVAILABLE}

Backend 502 Shows Service Unavailable Error
    [Documentation]    requirements.md 5.8: HTTP 502 -> "The service is currently unavailable. Please try again later.".
    [Tags]    negative
    Mock Api Response    *    502    {}
    Search Expecting Global Error    ${MSG_UNAVAILABLE}

Backend 503 Shows Service Unavailable Error
    [Documentation]    requirements.md 5.8: HTTP 503 -> "The service is currently unavailable. Please try again later.".
    [Tags]    negative
    Mock Api Response    *    503    {}
    Search Expecting Global Error    ${MSG_UNAVAILABLE}

Backend 504 Shows Service Unavailable Error
    [Documentation]    requirements.md 5.8: HTTP 504 -> "The service is currently unavailable. Please try again later.".
    [Tags]    negative
    Mock Api Response    *    504    {}
    Search Expecting Global Error    ${MSG_UNAVAILABLE}

Unexpected Response Shows Unknown Error
    [Documentation]    requirements.md 5.8, 9 (kohta 9): muu odottamaton vastaus -> "An unexpected error occurred.
    ...    Please try again.". Käytetään statusta 409, jota rajapinta ei käytä (api-conventions.md 3).
    [Tags]    negative
    ${body}=    Error Body    CONFLICT    Conflict.
    Mock Api Response    *    409    ${body}
    Search Expecting Global Error    ${MSG_UNEXPECTED}

Error Message Can Be Closed
    [Documentation]    requirements.md 5.8: globaali virheilmoitus näkyy, kunnes käyttäjä sulkee sen.
    [Tags]    negative
    Abort Api Requests    *
    Search Expecting Global Error    ${MSG_UNAVAILABLE}
    Clear Api Routes
    Click    id=error-message-close
    Global Error Should Not Be Shown

Error Message Disappears After Next Successful Action
    [Documentation]    requirements.md 5.8: globaali virheilmoitus poistuu, kun seuraava toiminto onnistuu.
    [Tags]    negative
    ${p}=    Api Create Person    ${TAG}Onnistuu    ${TAG}Onnistuu    1978    ${CITY}
    Abort Api Requests    *
    Search Expecting Global Error    ${MSG_UNAVAILABLE}
    Clear Api Routes
    Search In Ui    customer_number=${p}[customer_number]
    Displayed Rows Should Be    ${p}[customer_number]
    Global Error Should Not Be Shown

Add Dialog Stays Open With Data When Network Is Down
    [Documentation]    requirements.md 5.8: kun lomakedialogin tallennus epäonnistuu verkkovirheeseen, dialogi pysyy
    ...    auki ja syötetyt tiedot säilyvät; virheilmoitus on verkkokatkon viesti.
    [Tags]    negative
    Open Add Dialog
    Fill Person Form    ${TAG}Offline    ${TAG}Offline    1981    ${CITY} Offline
    Set Offline    ${True}
    Click    id=form-save-button
    Global Error Should Be    ${MSG_NETWORK}
    Person Form Should Stay Open
    Form Should Contain    ${TAG}Offline    ${TAG}Offline    1981    ${CITY} Offline
    Set Offline    ${False}
    Api Should Find No Persons    first_name=${TAG}Offline

Add Dialog Stays Open With Data When Backend Is Down
    [Documentation]    requirements.md 5.8: kun tallennus epäonnistuu palvelinvirheeseen (backend ei vastaa), dialogi
    ...    pysyy auki ja syötetyt tiedot säilyvät.
    [Tags]    negative
    Abort Api Requests    POST
    Open Add Dialog
    Fill Person Form    ${TAG}Alhaalla    ${TAG}Alhaalla    1982    ${CITY} Alhaalla
    Click    id=form-save-button
    Global Error Should Be    ${MSG_UNAVAILABLE}
    Person Form Should Stay Open
    Form Should Contain    ${TAG}Alhaalla    ${TAG}Alhaalla    1982    ${CITY} Alhaalla
    Api Should Find No Persons    first_name=${TAG}Alhaalla

Edit Dialog Stays Open With Data When Backend Returns 503
    [Documentation]    requirements.md 5.8: kun muokkauksen tallennus epäonnistuu palvelinvirheeseen (503), dialogi
    ...    pysyy auki, syötetyt tiedot säilyvät eikä muutosta tallenneta.
    [Tags]    negative
    ${p}=    Api Create Person    ${TAG}Ennallaan    ${TAG}Ennallaan    ${EDITABLE_YEAR}    ${CITY}
    ${nro}=    Set Variable    ${p}[customer_number]
    Search In Ui    customer_number=${nro}
    Mock Api Response    PUT    503    {}
    Open Edit Dialog    ${nro}
    Fill Person Form    ${TAG}Muuttuisi    ${TAG}Muuttuisi    1999    ${CITY} Muuttuisi
    Click    id=form-save-button
    Global Error Should Be    ${MSG_UNAVAILABLE}
    Person Form Should Stay Open
    Form Should Contain    ${TAG}Muuttuisi    ${TAG}Muuttuisi    1999    ${CITY} Muuttuisi
    Api Person Should Be    ${nro}    ${TAG}Ennallaan    ${TAG}Ennallaan    ${EDITABLE_YEAR}    ${CITY}


*** Keywords ***
Search Expecting Global Error
    [Documentation]    Tekee haun ajokohtaisella tunnisteella ja odottaa globaalia virheilmoitusta.
    [Arguments]    ${message}
    Fill Search Form    last_name=${TAG}
    Click    id=search-button
    Global Error Should Be    ${message}
