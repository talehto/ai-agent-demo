*** Settings ***
Documentation       POST /api/v1/persons: henkilön lisäys, asiakasnumeron generointi ja kenttävalidointi.
...                 Speksit: api-conventions.md 1, 2, 4.1, 5; requirements.md 2, 3, 3.1, 5.5.1.

Resource            resources/api.resource

Suite Setup         Initialize Api Suite
Suite Teardown      Cleanup Api Suite

Test Tags           create


*** Test Cases ***
# ---------------------------------------------------------------------------
# Onnistuneet lisäykset
# ---------------------------------------------------------------------------
Create Valid Person Returns 201 And Created Person
    [Documentation]    api-conventions.md 4.1, 2; requirements.md 2.1, 2.2: vastaus 201, JSON, luotu henkilö
    ...    viidellä kentällä, asiakasnumero 8-numeroinen merkkijono ilman etunollia.
    [Tags]    positive
    ${body}=    Person Body    ${TAG}    ${TAG}-Virtanen    ${1978}    ${CITY}
    ${resp}=    Create Person Request    ${body}
    Status Should Be    201    ${resp}
    Response Should Be Json    ${resp}
    Person Should Be    ${resp.json()}    ${TAG}    ${TAG}-Virtanen    ${1978}    ${CITY}

Created Person Is Persisted
    [Documentation]    api-conventions.md 4.1, 4.2: luotu henkilö löytyy asiakasnumerohaulla samoilla tiedoilla.
    [Tags]    positive
    ${created}=    Create Person    ${TAG}    ${TAG}    ${1985}    ${CITY}
    ${found}=    Find Person By Number    ${created}[customer_number]
    Should Be Equal    ${found}    ${created}

Customer Numbers Are Unique And Sequential
    [Documentation]    requirements.md 2.2: asiakasnumero on juokseva ja yksilöivä. Ei oleteta tiettyä
    ...    numeroa (testing-standards.md 4.4), vaan myöhemmin luodun numero on suurempi.
    [Tags]    positive
    ${first}=    Create Person
    ${second}=    Create Person
    Should Not Be Equal    ${first}[customer_number]    ${second}[customer_number]
    Should Be True    int($second['customer_number']) > int($first['customer_number'])

Duplicate Persons Are Allowed
    [Documentation]    requirements.md 2.3: samoilla tiedoilla voi luoda useita henkilöitä, joilla on eri asiakasnumero.
    [Tags]    positive
    ${first}=    Create Person    ${TAG}    ${TAG}Kaksonen    ${1990}    ${CITY}
    ${second}=    Create Person    ${TAG}    ${TAG}Kaksonen    ${1990}    ${CITY}
    Should Not Be Equal    ${first}[customer_number]    ${second}[customer_number]
    Person Should Be    ${second}    ${TAG}    ${TAG}Kaksonen    ${1990}    ${CITY}

Text Values Are Trimmed On Create
    [Documentation]    api-conventions.md 1, 4.1; requirements.md 3: tekstiarvot trimmataan ja palautetaan trimmattuina.
    [Tags]    positive
    ${body}=    Person Body    ${SPACE * 2}${TAG}${SPACE * 3}    ${SPACE}${TAG}-Trim${SPACE}    ${2000}    ${SPACE * 2}${CITY}${SPACE * 2}
    ${resp}=    Create Person Request    ${body}
    Status Should Be    201    ${resp}
    Person Should Be    ${resp.json()}    ${TAG}    ${TAG}-Trim    ${2000}    ${CITY}
    ${found}=    Find Person By Number    ${resp.json()}[customer_number]
    Person Should Be    ${found}    ${TAG}    ${TAG}-Trim    ${2000}    ${CITY}

Customer Number In Body Is Ignored On Create
    [Documentation]    api-conventions.md 1, 2: customer_number on vain luku ja jätetään pyynnön rungossa huomiotta.
    [Tags]    positive
    ${body}=    Person Body
    Set To Dictionary    ${body}    customer_number=99999999
    ${resp}=    Create Person Request    ${body}
    Status Should Be    201    ${resp}
    Person Structure Should Be Valid    ${resp.json()}
    Should Not Be Equal    ${resp.json()}[customer_number]    99999999

Unknown Fields Are Ignored On Create
    [Documentation]    api-conventions.md 1: tuntemattomat kentät jätetään huomiotta, eikä niitä palauteta.
    [Tags]    positive
    ${body}=    Person Body
    Set To Dictionary    ${body}    nickname=Masa    extra=${123}
    ${resp}=    Create Person Request    ${body}
    Status Should Be    201    ${resp}
    Person Should Be    ${resp.json()}    ${TAG}    ${TAG}    ${DEFAULT_BIRTH_YEAR}    ${CITY}

Names With 30 Characters Are Accepted
    [Documentation]    requirements.md 3: nimi 1-30 merkkiä; yläraja 30 hyväksytään.
    [Tags]    positive
    ${name}=    Name Of Length    30
    ${person}=    Create Person    ${name}    ${name}    ${1978}    ${CITY}
    Person Should Be    ${person}    ${name}    ${name}    ${1978}    ${CITY}

Names With 1 Character Are Accepted
    [Documentation]    requirements.md 3: nimi 1-30 merkkiä; alaraja 1 hyväksytään.
    [Tags]    positive
    ${person}=    Create Person    A    B    ${1978}    ${CITY}
    Person Should Be    ${person}    A    B    ${1978}    ${CITY}

Name Length Is Checked After Trimming
    [Documentation]    requirements.md 3: pituus lasketaan trimmauksen jälkeen; 30 merkkiä + välilyönnit hyväksytään.
    [Tags]    positive
    ${name}=    Name Of Length    30
    ${person}=    Create Person    ${SPACE * 3}${name}${SPACE * 3}    ${SPACE}${name}${SPACE}    ${1978}    ${CITY}
    Person Should Be    ${person}    ${name}    ${name}    ${1978}    ${CITY}

Names With Unicode Letters And Hyphens Are Accepted
    [Documentation]    requirements.md 3: kirjaimet (Unicode, esim. ä, ö, å, é, ñ, ø, ü) ja väliviiva sallitaan.
    [Tags]    positive
    ${person}=    Create Person    ${TAG}-äöåÄÖÅ    ${TAG}-éñøü    ${1978}    ${CITY}
    Person Should Be    ${person}    ${TAG}-äöåÄÖÅ    ${TAG}-éñøü    ${1978}    ${CITY}

Birth Year Lower Bound 1900 Is Accepted
    [Documentation]    requirements.md 3: syntymävuosi 1900-2100 rajat mukaan lukien.
    [Tags]    positive
    ${person}=    Create Person    ${TAG}    ${TAG}    ${1900}    ${CITY}
    Person Should Be    ${person}    ${TAG}    ${TAG}    ${1900}    ${CITY}

Person Aged 65 Can Be Created And Found
    [Documentation]    requirements.md 5.5.1; api-conventions.md 4.1, 4.2: lisäys ja haku toimivat 65 vuotta täyttäneellä
    ...    (raja-arvo, kuluva vuosi - syntymävuosi = 65) kuten muillakin: 201 ja haku palauttaa henkilön.
    ...    Haku rajataan ajokohtaisella tunnisteella.
    [Tags]    positive    search
    ${year}=    Birth Year For Age    ${65}
    ${body}=    Person Body    ${TAG}Seniori    ${TAG}Seniori    ${year}    ${CITY}
    ${resp}=    Create Person Request    ${body}
    Status Should Be    201    ${resp}
    Person Should Be    ${resp.json()}    ${TAG}Seniori    ${TAG}Seniori    ${year}    ${CITY}
    ${nro}=    Set Variable    ${resp.json()}[customer_number]
    ${resp}=    Search Persons    last_name=${TAG}Seniori    birth_year=${year}
    Search Result Numbers Should Be    ${resp}    ${nro}
    Person Should Be    ${resp.json()}[0]    ${TAG}Seniori    ${TAG}Seniori    ${year}    ${CITY}    ${nro}

Birth Year Upper Bound 2100 Is Accepted
    [Documentation]    requirements.md 3: syntymävuosi 1900-2100 rajat mukaan lukien.
    [Tags]    positive
    ${person}=    Create Person    ${TAG}    ${TAG}    ${2100}    ${CITY}
    Person Should Be    ${person}    ${TAG}    ${TAG}    ${2100}    ${CITY}

City With 50 Characters Is Accepted
    [Documentation]    requirements.md 3: paikkakunta 1-50 merkkiä; yläraja 50 hyväksytään.
    [Tags]    positive
    ${city}=    City Of Length    50
    ${person}=    Create Person    ${TAG}    ${TAG}    ${1978}    ${city}
    Person Should Be    ${person}    ${TAG}    ${TAG}    ${1978}    ${city}

City With 1 Character Is Accepted
    [Documentation]    requirements.md 3: paikkakunta 1-50 merkkiä; alaraja 1 hyväksytään.
    [Tags]    positive
    ${person}=    Create Person    ${TAG}    ${TAG}    ${1978}    X
    Person Should Be    ${person}    ${TAG}    ${TAG}    ${1978}    X

City Allows Any Characters
    [Documentation]    requirements.md 3: paikkakunta on vapaata tekstiä; numerot, välilyönnit ja erikoismerkit sallitaan.
    [Tags]    positive
    ${city}=    Set Variable    ${CITY} 00100 Ä'ö/&.,!
    ${person}=    Create Person    ${TAG}    ${TAG}    ${1978}    ${city}
    Person Should Be    ${person}    ${TAG}    ${TAG}    ${1978}    ${city}

# ---------------------------------------------------------------------------
# Etunimen validointi
# ---------------------------------------------------------------------------
First Name Missing Returns 422
    [Documentation]    api-conventions.md 4.1, 5; requirements.md 3.1: puuttuva kenttä -> "First name is required.", value null.
    [Tags]    negative
    ${body}=    Body Without Field    first_name
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    ${None}    ${MSG_FN_REQUIRED}

First Name Null Returns 422
    [Documentation]    requirements.md 3.1, api-conventions.md 5: null-arvo puuttuu -> "First name is required.", value null.
    [Tags]    negative
    ${body}=    Body With Field    first_name    ${None}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    ${None}    ${MSG_FN_REQUIRED}

First Name Empty Returns 422
    [Documentation]    requirements.md 3, 3.1: tyhjä arvo -> "First name is required.", value "".
    [Tags]    negative
    ${body}=    Body With Field    first_name    ${EMPTY}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    ${EMPTY}    ${MSG_FN_REQUIRED}

First Name Whitespace Only Returns 422
    [Documentation]    requirements.md 3, 3.1; api-conventions.md 5: pelkät välilyönnit -> "First name is required.",
    ...    value palautetaan trimmattuna eli "".
    [Tags]    negative
    ${body}=    Body With Field    first_name    ${SPACE * 3}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    ${EMPTY}    ${MSG_FN_REQUIRED}

First Name Error Value Is Trimmed
    [Documentation]    api-conventions.md 5: merkkijonoarvot palautetaan value-kentässä trimmattuina;
    ...    " Matti3 " -> value "Matti3", viesti "First name may only contain letters and hyphens.".
    [Tags]    negative
    ${body}=    Body With Field    first_name    ${SPACE}Matti3${SPACE}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    Matti3    ${MSG_FN_CHARS}

First Name With 31 Characters Returns 422
    [Documentation]    requirements.md 3, 3.1: yli 30 merkkiä -> "First name must be at most 30 characters.", value = annettu arvo.
    [Tags]    negative
    ${name}=    Name Of Length    31
    ${body}=    Body With Field    first_name    ${name}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    ${name}    ${MSG_FN_LENGTH}

First Name With Digit Returns 422
    [Documentation]    requirements.md 3, 3.1; api-conventions.md 5 (esimerkki Matti3): numero ei kelpaa.
    [Tags]    negative
    ${body}=    Body With Field    first_name    Matti3
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    Matti3    ${MSG_FN_CHARS}

First Name With Inner Space Returns 422
    [Documentation]    requirements.md 3, 3.1: välilyönti nimen sisällä ei kelpaa.
    [Tags]    negative
    ${body}=    Body With Field    first_name    Anna Maria
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    Anna Maria    ${MSG_FN_CHARS}

First Name With Apostrophe Returns 422
    [Documentation]    requirements.md 3, 3.1: heittomerkki ei kelpaa.
    [Tags]    negative
    ${body}=    Body With Field    first_name    O'Brien
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    O'Brien    ${MSG_FN_CHARS}

First Name With Special Character Returns 422
    [Documentation]    requirements.md 3, 3.1: muut erikoismerkit eivät kelpaa.
    [Tags]    negative
    ${body}=    Body With Field    first_name    Matti_@
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    Matti_@    ${MSG_FN_CHARS}

First Name With Only Hyphens Returns 422
    [Documentation]    requirements.md 3, 3.1: arvossa on oltava vähintään yksi kirjain.
    [Tags]    negative
    ${body}=    Body With Field    first_name    ---
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    ---    ${MSG_FN_CHARS}

First Name As Number Returns 422
    [Documentation]    requirements.md 3, 3.1: nimi annetaan aina merkkijonona; luku 123 -> "First name may only contain
    ...    letters and hyphens.", value on luku 123 sellaisenaan (api-conventions.md 5).
    [Tags]    negative
    ${body}=    Body With Field    first_name    ${123}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    first_name    ${123}    ${MSG_FN_CHARS}

# ---------------------------------------------------------------------------
# Sukunimen validointi
# ---------------------------------------------------------------------------
Last Name Missing Returns 422
    [Documentation]    api-conventions.md 4.1, 5; requirements.md 3.1: puuttuva kenttä -> "Last name is required.", value null.
    [Tags]    negative
    ${body}=    Body Without Field    last_name
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    last_name    ${None}    ${MSG_LN_REQUIRED}

Last Name Null Returns 422
    [Documentation]    requirements.md 3.1, api-conventions.md 5: null -> "Last name is required.", value null.
    [Tags]    negative
    ${body}=    Body With Field    last_name    ${None}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    last_name    ${None}    ${MSG_LN_REQUIRED}

Last Name Empty Returns 422
    [Documentation]    requirements.md 3, 3.1: tyhjä arvo -> "Last name is required.", value "".
    [Tags]    negative
    ${body}=    Body With Field    last_name    ${EMPTY}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    last_name    ${EMPTY}    ${MSG_LN_REQUIRED}

Last Name Whitespace Only Returns 422
    [Documentation]    requirements.md 3, 3.1; api-conventions.md 5: pelkät välilyönnit -> "Last name is required.",
    ...    value trimmattuna "".
    [Tags]    negative
    ${body}=    Body With Field    last_name    ${SPACE * 2}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    last_name    ${EMPTY}    ${MSG_LN_REQUIRED}

Last Name With 31 Characters Returns 422
    [Documentation]    requirements.md 3, 3.1: yli 30 merkkiä -> "Last name must be at most 30 characters.".
    [Tags]    negative
    ${name}=    Name Of Length    31
    ${body}=    Body With Field    last_name    ${name}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    last_name    ${name}    ${MSG_LN_LENGTH}

Last Name With Digit Returns 422
    [Documentation]    requirements.md 3, 3.1: numero ei kelpaa -> "Last name may only contain letters and hyphens.".
    [Tags]    negative
    ${body}=    Body With Field    last_name    Virtanen2
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    last_name    Virtanen2    ${MSG_LN_CHARS}

Last Name With Inner Space Returns 422
    [Documentation]    requirements.md 3, 3.1: välilyönti sukunimen sisällä ei kelpaa.
    [Tags]    negative
    ${body}=    Body With Field    last_name    Af Forselles
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    last_name    Af Forselles    ${MSG_LN_CHARS}

Last Name With Special Character Returns 422
    [Documentation]    requirements.md 3, 3.1: muut erikoismerkit eivät kelpaa sukunimeen.
    [Tags]    negative
    ${body}=    Body With Field    last_name    Virtanen&Co
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    last_name    Virtanen&Co    ${MSG_LN_CHARS}

Last Name As Number Returns 422
    [Documentation]    requirements.md 3, 3.1: nimi annetaan aina merkkijonona; luku -> "Last name may only contain
    ...    letters and hyphens.", value on luku sellaisenaan (api-conventions.md 5).
    [Tags]    negative
    ${body}=    Body With Field    last_name    ${123}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    last_name    ${123}    ${MSG_LN_CHARS}

Last Name With Apostrophe Returns 422
    [Documentation]    requirements.md 3, 3.1: heittomerkki ei kelpaa.
    [Tags]    negative
    ${body}=    Body With Field    last_name    D'Angelo
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    last_name    D'Angelo    ${MSG_LN_CHARS}

Last Name With Only Hyphen Returns 422
    [Documentation]    requirements.md 3, 3.1: arvossa on oltava vähintään yksi kirjain.
    [Tags]    negative
    ${body}=    Body With Field    last_name    -
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    last_name    -    ${MSG_LN_CHARS}

# ---------------------------------------------------------------------------
# Syntymävuoden validointi
# ---------------------------------------------------------------------------
Birth Year Missing Returns 422
    [Documentation]    requirements.md 3.1, api-conventions.md 5: puuttuva -> "Birth year is required.", value null.
    [Tags]    negative
    ${body}=    Body Without Field    birth_year
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${None}    ${MSG_BY_REQUIRED}

Birth Year Null Returns 422
    [Documentation]    requirements.md 3.1, api-conventions.md 5: null -> "Birth year is required.", value null.
    [Tags]    negative
    ${body}=    Body With Field    birth_year    ${None}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${None}    ${MSG_BY_REQUIRED}

Birth Year 1899 Returns 422
    [Documentation]    requirements.md 3, 3.1: alarajan alitus -> "Birth year must be an integer between 1900 and 2100.".
    [Tags]    negative
    ${body}=    Body With Field    birth_year    ${1899}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${1899}    ${MSG_BY_RANGE}

Birth Year 2101 Returns 422
    [Documentation]    requirements.md 3, 3.1: ylärajan ylitys -> "Birth year must be an integer between 1900 and 2100.".
    [Tags]    negative
    ${body}=    Body With Field    birth_year    ${2101}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${2101}    ${MSG_BY_RANGE}

Birth Year 1850 Returns 422 With Integer Value
    [Documentation]    api-conventions.md 5 (esimerkki): value on virheellinen arvo kokonaislukuna 1850.
    [Tags]    negative
    ${body}=    Body With Field    birth_year    ${1850}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${1850}    ${MSG_BY_RANGE}

Birth Year Decimal Returns 422
    [Documentation]    requirements.md 3, 3.1: desimaaliluku on virheellinen.
    [Tags]    negative
    ${body}=    Body With Field    birth_year    ${1978.5}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${1978.5}    ${MSG_BY_RANGE}

Birth Year Text Returns 422
    [Documentation]    requirements.md 3, 3.1: teksti on virheellinen.
    [Tags]    negative
    ${body}=    Body With Field    birth_year    abc
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    abc    ${MSG_BY_RANGE}

Birth Year Numeric String Returns 422
    [Documentation]    requirements.md 3, 3.1: syntymävuosi annetaan aina JSON-kokonaislukuna; merkkijono "1978" on
    ...    virheellinen. value on alkuperäisenä tyyppinä merkkijono "1978" (api-conventions.md 5).
    [Tags]    negative
    ${body}=    Body With Field    birth_year    1978
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    1978    ${MSG_BY_RANGE}

Birth Year Integral Float Returns 422
    [Documentation]    requirements.md 3, 3.1: desimaaliluku 1978.0 on virheellinen. value on alkuperäisenä tyyppinä
    ...    desimaaliluku 1978.0 (api-conventions.md 5).
    [Tags]    negative
    ${body}=    Body With Field    birth_year    ${1978.0}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${1978.0}    ${MSG_BY_RANGE}

Birth Year Empty String Returns 422
    [Documentation]    requirements.md 3, 3.1: tyhjä merkkijono "" tulkitaan puuttuvaksi -> "Birth year is required.",
    ...    value "".
    [Tags]    negative
    ${body}=    Body With Field    birth_year    ${EMPTY}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${EMPTY}    ${MSG_BY_REQUIRED}

Birth Year Whitespace Only String Returns 422
    [Documentation]    requirements.md 3, 3.1; api-conventions.md 5: pelkistä välilyönneistä koostuva merkkijono "   "
    ...    tulkitaan puuttuvaksi -> "Birth year is required.", value trimmattuna "".
    [Tags]    negative
    ${body}=    Body With Field    birth_year    ${SPACE * 3}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${EMPTY}    ${MSG_BY_REQUIRED}

Birth Year Boolean Returns 422
    [Documentation]    requirements.md 3, 3.1: totuusarvo on virheellinen; value on true (ei 1).
    [Tags]    negative
    ${body}=    Body With Field    birth_year    ${True}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    birth_year    ${True}    ${MSG_BY_RANGE}

# ---------------------------------------------------------------------------
# Paikkakunnan validointi
# ---------------------------------------------------------------------------
City Missing Returns 422
    [Documentation]    requirements.md 3.1, api-conventions.md 5: puuttuva -> "City is required.", value null.
    [Tags]    negative
    ${body}=    Body Without Field    city
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    city    ${None}    ${MSG_CITY_REQUIRED}

City Null Returns 422
    [Documentation]    requirements.md 3.1, api-conventions.md 5: null -> "City is required.", value null.
    [Tags]    negative
    ${body}=    Body With Field    city    ${None}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    city    ${None}    ${MSG_CITY_REQUIRED}

City Empty Returns 422
    [Documentation]    requirements.md 3, 3.1: tyhjä -> "City is required.", value "".
    [Tags]    negative
    ${body}=    Body With Field    city    ${EMPTY}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    city    ${EMPTY}    ${MSG_CITY_REQUIRED}

City Whitespace Only Returns 422
    [Documentation]    requirements.md 3, 3.1; api-conventions.md 5: pelkät välilyönnit -> "City is required.",
    ...    value trimmattuna "".
    [Tags]    negative
    ${body}=    Body With Field    city    ${SPACE * 4}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    city    ${EMPTY}    ${MSG_CITY_REQUIRED}

City Error Value Is Trimmed
    [Documentation]    api-conventions.md 5; requirements.md 3: liian pitkän paikkakunnan value palautetaan
    ...    trimmattuna (pituus lasketaan trimmauksen jälkeen).
    [Tags]    negative
    ${city}=    City Of Length    51
    ${body}=    Body With Field    city    ${SPACE * 2}${city}${SPACE * 2}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    city    ${city}    ${MSG_CITY_LENGTH}

City With 51 Characters Returns 422
    [Documentation]    requirements.md 3, 3.1: yli 50 merkkiä -> "City must be at most 50 characters.".
    [Tags]    negative
    ${city}=    City Of Length    51
    ${body}=    Body With Field    city    ${city}
    ${resp}=    Create Person Request    ${body}
    Single Field Validation Error Should Be    ${resp}    city    ${city}    ${MSG_CITY_LENGTH}

# ---------------------------------------------------------------------------
# Useat virheet ja rungon virheet
# ---------------------------------------------------------------------------
All Fields Invalid Returns Every Field Error
    [Documentation]    api-conventions.md 5: fields sisältää jokaisen virheellisen kentän arvoineen ja viesteineen.
    [Tags]    negative
    ${long_name}=    Name Of Length    31
    ${long_city}=    City Of Length    51
    ${body}=    Person Body    Matti3    ${long_name}    ${1850}    ${long_city}
    ${resp}=    Create Person Request    ${body}
    ${fields}=    Validation Error Should Have Fields    ${resp}    4
    Error Field Should Be    ${fields}    first_name    Matti3    ${MSG_FN_CHARS}
    Error Field Should Be    ${fields}    last_name    ${long_name}    ${MSG_LN_LENGTH}
    Error Field Should Be    ${fields}    birth_year    ${1850}    ${MSG_BY_RANGE}
    Error Field Should Be    ${fields}    city    ${long_city}    ${MSG_CITY_LENGTH}

Empty Object Returns All Required Errors
    [Documentation]    api-conventions.md 4.1, 5; requirements.md 3.1: kaikki neljä kenttää pakollisia, value null.
    [Tags]    negative
    ${body}=    Create Dictionary
    ${resp}=    Create Person Request    ${body}
    ${fields}=    Validation Error Should Have Fields    ${resp}    4
    Error Field Should Be    ${fields}    first_name    ${None}    ${MSG_FN_REQUIRED}
    Error Field Should Be    ${fields}    last_name    ${None}    ${MSG_LN_REQUIRED}
    Error Field Should Be    ${fields}    birth_year    ${None}    ${MSG_BY_REQUIRED}
    Error Field Should Be    ${fields}    city    ${None}    ${MSG_CITY_REQUIRED}

Validation Error Does Not Create Person
    [Documentation]    api-conventions.md 4.1: validointivirhe ei tallenna henkilöä (haku yksilöllisellä nimellä on tyhjä).
    [Tags]    negative
    ${unique}=    Set Variable    ${TAG}Eitallennu
    ${body}=    Person Body    ${unique}    ${unique}    ${2101}    ${CITY}
    ${resp}=    Create Person Request    ${body}
    Status Should Be    422    ${resp}
    ${search}=    Search Persons    first_name=${unique}
    Search Result Numbers Should Be    ${search}

Invalid Json Body Returns 400
    [Documentation]    api-conventions.md 3, 5: runko ei ole kelvollista JSONia -> 400 BAD_REQUEST "Invalid request body.", fields [].
    [Tags]    negative
    ${resp}=    Send Raw Json Body    POST    ${PERSONS}    {"first_name": "${TAG}", "last_name":
    Bad Request Body Error Should Be    ${resp}

Empty Body Returns 400
    [Documentation]    api-conventions.md 3, 5: tyhjä runko ei ole kelvollista JSONia -> 400 "Invalid request body.".
    [Tags]    negative
    ${resp}=    Send Raw Json Body    POST    ${PERSONS}    ${EMPTY}
    Bad Request Body Error Should Be    ${resp}

Array Body Returns 400
    [Documentation]    api-conventions.md 5: runko on aina JSON-objekti; taulukko [] -> 400 BAD_REQUEST
    ...    "Invalid request body.", fields [].
    [Tags]    negative
    ${resp}=    Send Raw Json Body    POST    ${PERSONS}    []
    Bad Request Body Error Should Be    ${resp}

Deeply Nested Json Body Returns 400
    [Documentation]    api-conventions.md 4.1, 5: runko, jossa kentän arvona on 2000 sisäkkäistä taulukkoa, on virheellinen
    ...    runko -> 400 BAD_REQUEST "Invalid request body.", fields [] (ei 500).
    [Tags]    negative
    ${raw}=    Deeply Nested Json Body    ${2000}
    ${resp}=    Send Raw Json Body    POST    ${PERSONS}    ${raw}
    Bad Request Body Error Should Be    ${resp}
