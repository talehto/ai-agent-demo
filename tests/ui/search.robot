*** Settings ***
Documentation       Haku käyttöliittymässä: alkutila, tyhjä haku, "Ei hakutuloksia", haun säännöt ja Tyhjennä.
...                 Speksit: requirements.md 4, 5.3, 9 (kohta 3); testing-standards.md 3.1, 3.2, 3.3.

Resource            resources/ui.resource

Suite Setup         Initialize Search Suite
Suite Teardown      Cleanup Ui Suite
Test Setup          Reset Ui

Test Tags           search


*** Test Cases ***
List Is Empty On Start
    [Documentation]    requirements.md 5.3, 9 (kohta 3): lista on alussa tyhjä, vaikka tietokannassa on henkilöitä.
    [Tags]    positive
    Get Element States    id=search-button    contains    visible
    No Rows Should Be Displayed
    Get Element Count    id=person-row-${A}[customer_number]    ==    0

Search Form Texts Are In Finnish
    [Documentation]    requirements.md 5, 5.2, 5.3; testing-standards.md 3.1: hakukenttien otsikot "Asiakasnumero",
    ...    "Etunimi", "Sukunimi", "Syntymävuosi" ja "Paikkakunta" sekä painikkeet Hae, Tyhjennä ja "Lisää henkilö"
    ...    suomeksi sanatarkasti.
    [Tags]    positive
    Search Labels Should Be Shown
    Get Text    id=search-button    ==    Hae
    Get Text    id=search-clear-button    ==    Tyhjennä
    Get Text    id=add-person-button    ==    Lisää henkilö

Empty Search Shows Info And No Table
    [Documentation]    requirements.md 5.3: Hae kaikki kentät tyhjinä -> taulukkoa ei näytetä ja info
    ...    "Anna vähintään yksi hakuehto.".
    [Tags]    negative
    Fill Search Form
    Click    id=search-button
    Get Text    id=info-message    ==    ${TXT_ENTER_CRITERIA}
    Results Table Should Not Be Shown
    No Rows Should Be Displayed

Whitespace Only Search Is Treated As Empty
    [Documentation]    requirements.md 4, 5.3: pelkät välilyönnit kaikissa kentissä tulkitaan tyhjäksi hauksi.
    [Tags]    negative
    Fill Search Form    ${SPACE * 3}    ${SPACE * 3}    ${SPACE * 3}    ${SPACE * 3}    ${SPACE * 3}
    Click    id=search-button
    Get Text    id=info-message    ==    ${TXT_ENTER_CRITERIA}
    Results Table Should Not Be Shown
    No Rows Should Be Displayed

Empty Search After Results Hides Table
    [Documentation]    requirements.md 5.3: tyhjä haku edellisen onnistuneen haun jälkeen ei näytä taulukkoa,
    ...    koska näkymässä näytetään vain viimeisimmän haun tulokset.
    [Tags]    negative
    Search In Ui    first_name=${TAG}Matti
    Displayed Rows Should Be    @{MATTI}
    Fill Search Form
    Click    id=search-button
    Get Text    id=info-message    ==    ${TXT_ENTER_CRITERIA}
    Results Table Should Not Be Shown
    No Rows Should Be Displayed

Search Without Matches Shows No Results Message
    [Documentation]    requirements.md 5.3: jos hakutuloksia ei ole, näytetään "Ei hakutuloksia.".
    [Tags]    negative
    Search In Ui    first_name=${TAG}Eiloydy
    Get Text    id=no-results-message    ==    ${TXT_NO_RESULTS}
    No Rows Should Be Displayed

Search By First Name Shows Matching Persons
    [Documentation]    requirements.md 4, 5.3: tarkka osuma etunimeen; tulokset asiakasnumeron mukaan nousevasti
    ...    (oletusjärjestys, 5.4), solut näyttävät tiedot.
    [Tags]    positive
    Search In Ui    first_name=${TAG}Matti
    Displayed Rows Should Be    @{MATTI}
    Row Should Show Person    ${A}[customer_number]    ${TAG}Matti    ${TAG}Virtanen    1978    ${CITY}
    Row Should Show Person    ${B}[customer_number]    ${TAG}Matti    ${TAG}Korhonen    1985    ${CITY}
    Results Count Should Be    2

Search Is Case Insensitive
    [Documentation]    requirements.md 4, 9 (kohta 3): tekstikenttien vertailu ei riipu kirjainkoosta.
    [Tags]    positive
    Search In Ui    first_name=${TAG_LOWER}matti
    Displayed Rows Should Be    @{MATTI}
    Search Again In Ui    first_name=${TAG_UPPER}MATTI
    Displayed Rows Should Be    @{MATTI}
    Search Again In Ui    last_name=${TAG_UPPER}VIRTANEN
    Displayed Rows Should Be    @{VIRTANEN}

Search Handles Scandinavian Letters Case Insensitively
    [Documentation]    requirements.md 4: ä, ö ja å vertaillaan kirjainkoosta riippumatta (etunimi, sukunimi, paikkakunta).
    [Tags]    positive
    ${d}=    Set Variable    ${D}[customer_number]
    Search In Ui    first_name=${TAG_LOWER}äijö
    Displayed Rows Should Be    ${d}
    Row Should Show Person    ${d}    ${TAG}Äijö    ${TAG}Ålander    1990    ${TAG} Hämeenlinna
    Search Again In Ui    last_name=${TAG_UPPER}ÅLANDER
    Displayed Rows Should Be    ${d}
    Search Again In Ui    city=${TAG_UPPER} HÄMEENLINNA
    Displayed Rows Should Be    ${d}

Partial Match Does Not Find Person
    [Documentation]    requirements.md 4: osittainen osuma ei riitä (esim. "Virt" ei löydä Virtasta).
    [Tags]    negative
    Search In Ui    last_name=${TAG}Virt
    Get Text    id=no-results-message    ==    ${TXT_NO_RESULTS}
    No Rows Should Be Displayed
    Search Again In Ui    city=${TAG}
    Get Text    id=no-results-message    ==    ${TXT_NO_RESULTS}
    No Rows Should Be Displayed

Multiple Criteria Are Combined With And
    [Documentation]    requirements.md 4, 9 (kohta 3): useat hakuehdot yhdistetään JA-ehdolla.
    [Tags]    positive
    Search In Ui    first_name=${TAG}Matti    last_name=${TAG}Virtanen
    Displayed Rows Should Be    ${A}[customer_number]
    Search In Ui    last_name=${TAG}Virtanen    birth_year=1978
    Displayed Rows Should Be    @{VIRTANEN}
    Search In Ui    first_name=${TAG}Matti    city=${TAG} Åbo
    Get Text    id=no-results-message    ==    ${TXT_NO_RESULTS}
    No Rows Should Be Displayed

Search By Birth Year Is Exact
    [Documentation]    requirements.md 4: syntymävuosi on tarkka osuma yhteen vuoteen.
    [Tags]    positive
    Search In Ui    first_name=${TAG}Matti    birth_year=1985
    Displayed Rows Should Be    ${B}[customer_number]
    Search In Ui    first_name=${TAG}Matti    birth_year=1979
    Get Text    id=no-results-message    ==    ${TXT_NO_RESULTS}

Search By Customer Number Is Exact
    [Documentation]    requirements.md 4, 5.4: asiakasnumero on tarkka osuma; numeron alkuosa ei löydä henkilöä.
    ...    Yhdellä tuloksella tulosten määrä on "1 tulos".
    [Tags]    positive
    ${nro}=    Set Variable    ${B}[customer_number]
    Search In Ui    customer_number=${nro}
    Displayed Rows Should Be    ${nro}
    Row Should Show Person    ${nro}    ${TAG}Matti    ${TAG}Korhonen    1985    ${CITY}
    Results Count Should Be    1
    Search In Ui    customer_number=${nro}[0:7]
    Get Text    id=no-results-message    ==    ${TXT_NO_RESULTS}
    No Rows Should Be Displayed

Search Values Are Trimmed
    [Documentation]    requirements.md 4: hakuarvot trimmataan; välilyönneistä koostuva kenttä on antamaton.
    [Tags]    positive
    Search In Ui    customer_number=${SPACE * 2}    first_name=${SPACE * 2}${TAG}Matti${SPACE * 2}    city=${SPACE * 2}
    Displayed Rows Should Be    @{MATTI}

Only Latest Search Results Are Shown
    [Documentation]    requirements.md 5.3: näkymässä näytetään vain viimeisimmän haun tulokset.
    [Tags]    positive
    Search In Ui    first_name=${TAG}Matti
    Displayed Rows Should Be    @{MATTI}
    Search In Ui    first_name=${TAG}Liisa
    Displayed Rows Should Be    ${C}[customer_number]

Clear Button Empties Fields And Table
    [Documentation]    requirements.md 5.3: Tyhjennä tyhjentää hakukentät ja tulostaulukon.
    [Tags]    positive
    Search In Ui    customer_number=${A}[customer_number]    first_name=${TAG}Matti    last_name=${TAG}Virtanen
    ...    birth_year=1978    city=${CITY}
    Displayed Rows Should Be    ${A}[customer_number]
    Click    id=search-clear-button
    Search Fields Should Be Empty
    No Rows Should Be Displayed
    Results Table Should Not Be Shown

Clear Button Removes Active Search
    [Documentation]    requirements.md 5.2, 5.3: Tyhjennä poistaa voimassa olevan haun, joten lisäyksen jälkeen
    ...    hakupyyntöä ei tehdä eikä listaa näytetä, vaikka uusi henkilö vastaisi aiempaa hakua.
    [Tags]    positive
    Search In Ui    city=${TAG} Tyhjennys
    Get Text    id=no-results-message    ==    ${TXT_NO_RESULTS}
    Click    id=search-clear-button
    Wait For Elements State    id=no-results-message    hidden
    Search Fields Should Be Empty
    No Rows Should Be Displayed
    Open Add Dialog
    Fill Person Form    ${TAG}Tyhjennys    ${TAG}Virtanen    1980    ${TAG} Tyhjennys
    No Search Request Should Be Sent    id=form-save-button
    ${nro}=    Created Customer Number Should Be Shown
    Search Fields Should Be Empty
    No Rows Should Be Displayed
    Results Table Should Not Be Shown


*** Keywords ***
Initialize Search Suite
    Initialize Ui Suite
    ${a}=    Api Create Person    ${TAG}Matti    ${TAG}Virtanen    1978    ${CITY}
    ${b}=    Api Create Person    ${TAG}Matti    ${TAG}Korhonen    1985    ${CITY}
    ${c}=    Api Create Person    ${TAG}Liisa    ${TAG}Virtanen    1978    ${TAG} Åbo
    ${d}=    Api Create Person    ${TAG}Äijö    ${TAG}Ålander    1990    ${TAG} Hämeenlinna
    Set Suite Variable    ${A}    ${a}
    Set Suite Variable    ${B}    ${b}
    Set Suite Variable    ${C}    ${c}
    Set Suite Variable    ${D}    ${d}
    ${matti}=    Numbers Of    ${a}    ${b}
    ${virtanen}=    Numbers Of    ${a}    ${c}
    Set Suite Variable    @{MATTI}    @{matti}
    Set Suite Variable    @{VIRTANEN}    @{virtanen}
