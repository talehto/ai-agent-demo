# Agenttityönkulku

Tämä dokumentti kuvaa, miten projektin Claude Code -agentit tekevät yhteistyötä. Säännöt on kirjattu tiedostoon [CLAUDE.md](../CLAUDE.md), ja agenttien omat ohjeet ovat kansiossa [.claude/agents/](../.claude/agents/).

## Roolit

| Toimija | Malli | Tehtävä | Saa muokata |
|---|---|---|---|
| **Käyttäjä** | – | Antaa tehtävät, tekee speksipäätökset, pyytää pushin | kaikkea |
| **Pääistunto** | (istunnon malli) | Ohjaa työnkulkua: käynnistää agentit, välittää raportit ja palautteen, kirjaa käyttäjän päätökset speksiin, commitoi, ylläpitää tätä dokumenttia | `specs/`, `CLAUDE.md`, `.claude/agents/`, `scripts/`, `docs/agenttityonkulku.md`, git |
| **coder** | opus | Toteuttaa backendin ja frontendin speksin mukaan | `app/`, `alembic/`, `frontend/`, `requirements.txt` |
| **tester** | opus | Generoi ja päivittää API- ja UI-testit; luokittelee epäonnistumiset, kun ajo päättyy tulokseen FAILED | `tests/`, `test-results/` |
| **test-runner** | haiku | Ajaa testit skriptillä `scripts/run-tests.sh` ja raportoi tuloksen | ei mitään (skripti kirjoittaa `test-results/`) |
| **reviewer** | opus | Katselmoi koodin, testit ja dokumentaation speksiä vasten | ei mitään (vain luku) |
| **documenter** | sonnet | Ylläpitää README:tä, käyttöohjetta, muutoslokia, jäljitettävyysmatriisia ja arkkitehtuurikuvausta | `README.md`, `CHANGELOG.md`, `docs/` (paitsi `docs/agenttityonkulku.md`) |

**Agentit eivät voi käynnistää toisiaan eivätkä kysyä käyttäjältä.** Kaikki kulkee pääistunnon kautta. Agentit kommunikoivat sovituilla raporttimuodoilla:
- coder, tester ja documenter aloittavat raporttinsa osiolla **"Katselmoitava laajuus"**, ja reviewer katselmoi vain sen
- reviewer antaa tuloksen **APPROVED / CHANGES_REQUESTED** ja numeroidut löydökset **R1, R2, …** (BLOCKER / MAJOR / MINOR)
- test-runner antaa tuloksen **PASSED / FAILED / ERROR**
- tester luokittelee epäonnistumiset (**SOVELLUSVIRHE / TESTIVIRHE / YMPÄRISTÖ / SPEKSI EPÄSELVÄ**)

Mallit on valittu tehtävän vaativuuden mukaan: vaativa harkinta (koodi, testit, katselmointi) on Opuksella, tekstin ylläpito Sonnetilla ja mekaaninen testiajo edullisimmalla Haikulla.

## Kokonaiskuva

```mermaid
flowchart LR
    U([Käyttäjä]) <-- "tehtävät, päätökset ⇄ yhteenvedot, kysymykset" --> P{{Pääistunto<br/>ohjaa CLAUDE.md:n mukaan}}
    P -- "commit, push (pyynnöstä)" --> G[(git)]

    P <-- "tehtävä ⇄ raportti" --> CO[coder · opus]
    P <-- "laajuus ⇄ testit, luokittelu" --> TE[tester · opus]
    P <-- "aja testit ⇄ PASSED / FAILED / ERROR" --> TR[test-runner · haiku]
    P <-- "raportit ⇄ APPROVED / löydökset" --> RE[reviewer · opus]
    P <-- "laajuudet ⇄ raportti" --> DO[documenter · sonnet]

    CO --> APP[(app/<br/>alembic/<br/>frontend/)]
    TE --> TST[(tests/)]
    TR -- "scripts/run-tests.sh" --> RES[(test-results/)]
    DO --> DOC[(README<br/>CHANGELOG<br/>docs/)]
    RE -. "lukee, ajaa tarkistuksia" .-> APP

    SP[/"specs/ — määräävä lähde kaikille agenteille"/]
```

## Tehtävän kulku (sekvenssikaavio)

Tavallinen tehtävä, joka muuttaa sovellusta. Kaavion numerot vastaavat alla olevan listan vaiheita.

```mermaid
sequenceDiagram
    autonumber
    actor U as Käyttäjä
    participant P as Pääistunto
    participant C as coder
    participant T as tester
    participant R as reviewer
    participant TR as test-runner
    participant D as documenter
    participant G as git

    U->>P: Tehtävä (ja tarvittaessa speksipäätökset)
    opt Speksipäätöksiä
        P->>P: Kirjaa päätökset specs/-kansioon
        P->>G: Commit (speksi)
    end

    P->>C: Tehtävä
    C-->>P: Raportti: "Katselmoitava laajuus" + tarkistukset

    opt Rajapinta tai UI muuttui
        P->>T: Tila 1: generoi/päivitä testit (API ja/tai UI)
        T-->>P: Raportti: "Katselmoitava laajuus (testit)" + dryrun
    end

    loop Enintään 3 kierrosta
        P->>R: Coderin ja testaajan raportit
        R-->>P: APPROVED tai CHANGES_REQUESTED (R1, R2, …)
        alt CHANGES_REQUESTED
            P->>C: Koodilöydökset sellaisenaan
            C-->>P: Korjausraportti (R-tilat)
            P->>T: tests/-löydökset sellaisenaan
            T-->>P: Korjausraportti (R-tilat)
        end
    end

    P->>TR: Aja testit (api / ui / all)
    TR->>TR: scripts/run-tests.sh: palvelimet :8001/:5174, Robot, rebot, siivous
    TR-->>P: PASSED / FAILED / ERROR + test-results/ (api, ui, combined)
    alt FAILED
        P->>T: Tila 2: luokittele epäonnistumiset
        T-->>P: SOVELLUSVIRHE / TESTIVIRHE / SPEKSI EPÄSELVÄ
        P->>C: SOVELLUSVIRHE → korjaus, takaisin katselmointiin
        P->>T: TESTIVIRHE → korjaus, takaisin katselmointiin
        P->>U: SPEKSI EPÄSELVÄ → kysymys käyttäjälle
    end

    P->>D: Tila 1: laajuudet + testitulos
    D-->>P: Raportti: "Katselmoitava laajuus (dokumentaatio)"
    P->>R: Kevyt dokumentaatiotarkistus
    R-->>P: APPROVED tai löydökset → documenter korjaa

    P->>G: Commit (koodi + testit + dokumentaatio)
    P->>U: Yhteenveto: tulos, testit, avoimet kysymykset, MINOR-löydökset
    opt Käyttäjä pyytää
        U->>P: Push
        P->>G: Push
    end
```

### Vaiheet järjestyksessä

**Aloitus ja speksi**
1. **Käyttäjä → pääistunto:** käyttäjä antaa tehtävän ja tarvittaessa vastaukset avoimiin speksikysymyksiin.
2. **Pääistunto (valinnainen):** pääistunto kirjaa käyttäjän päätökset speksiin (`specs/`).
3. **Pääistunto → git (valinnainen):** speksimuutokset commitoidaan omaksi commitikseen, jotta tehtävän `git diff` sisältää vain toteutuksen.

**Toteutus**

4. **Pääistunto → coder:** coder saa tehtävän ja lukee CLAUDE.md:n, speksit ja oman ohjeensa.
5. **Coder → pääistunto:** coder palauttaa raportin, joka alkaa osiolla "Katselmoitava laajuus" (tehtävä, speksin kohdat, muutetut tiedostot). Mukana ovat sen omat tarkistukset.

**Testien kirjoittaminen** (vain jos rajapinta tai käyttöliittymä muuttui)

6. **Pääistunto → tester (tila 1):** tester saa coderin laajuuden ja testityypin (API ja/tai UI).
7. **Tester → pääistunto:** tester palauttaa raportin "Katselmoitava laajuus (testit)". Testien syntaksi on tarkistettu dryrunilla, mutta testejä ei vielä ajeta.

**Katselmointi** (toistuu, enintään 3 kierrosta)

8. **Pääistunto → reviewer:** reviewer saa coderin ja testaajan raportit sellaisinaan ja katselmoi vain niiden laajuuden.
9. **Reviewer → pääistunto:** tulos on APPROVED tai CHANGES_REQUESTED numeroiduin löydöksin (R1, R2, …).
10. **Pääistunto → coder** (jos CHANGES_REQUESTED): koodia koskevat löydökset välitetään sellaisinaan.
11. **Coder → pääistunto:** korjausraportissa on jokaisen löydöksen tila.
12. **Pääistunto → tester:** `tests/`-kansiota koskevat löydökset välitetään testaajalle.
13. **Tester → pääistunto:** korjausraportti. Sen jälkeen palataan vaiheeseen 8.

**Testiajo**

14. **Pääistunto → test-runner:** test-runner (haiku) saa käskyn ajaa testit: `all`, tai vain `api`/`ui`, jos vain toinen puoli muuttui.
15. **Test-runner ajaa skriptin** `scripts/run-tests.sh`, joka:
    - pitää WSL:n hereillä ja tarkistaa tietokannan
    - käynnistää testibackendin (8001) ja testifrontendin (5174)
    - ajaa Robotin ja muodostaa yhdistetyn raportin
    - kirjoittaa `summary.txt`-yhteenvedot ja siivoaa
16. **Test-runner → pääistunto:** tulos PASSED, FAILED tai ERROR. Jos tulos on ERROR, pääistunto korjaa ympäristön ja palaa vaiheeseen 14.
17. **Pääistunto → tester (tila 2)** (jos FAILED): tester saa test-runnerin raportin ja luokittelee epäonnistumiset.
18. **Tester → pääistunto:** jokainen epäonnistuminen on luokiteltu SOVELLUSVIRHEEKSI, TESTIVIRHEEKSI tai SPEKSIN EPÄSELVYYDEKSI.
19. **Pääistunto → coder:** sovellusvirheet korjataan, ja sen jälkeen palataan katselmointiin (vaihe 8).
20. **Pääistunto → tester:** testivirheet korjataan (tila 1), ja sen jälkeen palataan katselmointiin (vaihe 8).
21. **Pääistunto → käyttäjä:** speksin epäselvyydestä kysytään käyttäjältä. Päätös kirjataan speksiin (vaiheet 2–3).

**Dokumentointi**

22. **Pääistunto → documenter:** documenter saa laajuudet ja testituloksen.
23. **Documenter → pääistunto:** documenter on päivittänyt muutoslokin, jäljitettävyysmatriisin sekä tarvittaessa README:n, käyttöohjeen ja arkkitehtuurin. Raportti alkaa osiolla "Katselmoitava laajuus (dokumentaatio)".
24. **Pääistunto → reviewer:** reviewer tarkistaa dokumentaation kevyesti: vastaavatko komennot, portit, polut ja väitteet koodia.
25. **Reviewer → pääistunto:** tulos on APPROVED, tai löydökset menevät documenterille korjattaviksi.

**Lopetus**

26. **Pääistunto → git:** koodi, testit ja dokumentaatio commitoidaan yhdeksi commitiksi. `test-results/` ei kuulu gitiin.
27. **Pääistunto → käyttäjä:** yhteenvedossa ovat tulos, testitulokset, dokumentaatiomuutokset, avoimet kysymykset ja jäljelle jääneet MINOR-löydökset.
28. **Käyttäjä → pääistunto (valinnainen):** käyttäjä pyytää pushia.
29. **Pääistunto → git:** muutokset pushataan.

## Tehtävän tilat (tilakaavio)

Tehtävän elinkaari pääistunnon näkökulmasta. Silmukat palaavat aina katselmointiin, jotta jokainen muutos katselmoidaan ennen testiajoa.

```mermaid
stateDiagram-v2
    direction TB
    [*] --> Toteutus: käyttäjän tehtävä

    Toteutus: Toteutus (coder)
    TestienGenerointi: Testien generointi (tester, tila 1)
    Katselmointi: Katselmointi (reviewer)
    Korjaus: Korjaus (coder / tester)
    Testiajo: Testiajo (test-runner, run-tests.sh)
    Luokittelu: Luokittelu (tester, tila 2)
    Ymparisto: Ympäristön korjaus (pääistunto)
    Dokumentointi: Dokumentointi (documenter)
    DokTarkistus: Dokumentaation tarkistus (reviewer)
    Commit: Commit (pääistunto)
    Kysy: Kysy käyttäjältä

    Toteutus --> TestienGenerointi: rajapinta tai UI muuttui
    Toteutus --> Katselmointi: ei testimuutoksia
    TestienGenerointi --> Katselmointi

    Katselmointi --> Korjaus: CHANGES_REQUESTED
    Korjaus --> Katselmointi: korjausraportit
    Katselmointi --> Testiajo: APPROVED (koodi- tai testimuutoksia)
    Katselmointi --> Dokumentointi: APPROVED, ei koodi- tai testimuutoksia
    Katselmointi --> Kysy: 3 kierrosta ilman hyväksyntää<br/>tai tulkintaerimielisyys

    Testiajo --> Dokumentointi: PASSED
    Testiajo --> Luokittelu: FAILED
    Luokittelu --> Korjaus: SOVELLUSVIRHE / TESTIVIRHE
    Luokittelu --> Kysy: SPEKSI EPÄSELVÄ
    Testiajo --> Ymparisto: ERROR
    Ymparisto --> Testiajo: esim. WSL käynnistetty
    Ymparisto --> Kysy: ei korjaannu

    Dokumentointi --> DokTarkistus
    DokTarkistus --> Dokumentointi: löydöksiä
    DokTarkistus --> Commit: hyväksytty

    Kysy --> Toteutus: käyttäjän päätös kirjattu speksiin
    Commit --> [*]: yhteenveto käyttäjälle<br/>(push vain pyynnöstä)
```

## Erilliset työnkulut

```mermaid
flowchart TB
    subgraph PT["Pelkkä testaus (käyttäjä: 'aja testit')"]
        direction LR
        p1[Pääistunto] --> t1[test-runner<br/>run-tests.sh] --> r1[Tulos käyttäjälle] --> x1[FAILED: tester voi luokitella<br/>ei korjauksia eikä committia ilman pyyntöä]
    end
    subgraph PD["Pelkkä dokumentointi (käyttäjä: 'päivitä dokumentaatio')"]
        direction LR
        p2[Pääistunto] --> d2[documenter, tila 2<br/>täysi tarkistus] --> r2[reviewer<br/>dokumentaatiotarkistus] --> x2[commit vain pyynnöstä]
    end
    subgraph SP["Speksipäätös (käyttäjä vastaa kysymykseen)"]
        direction LR
        p3[Pääistunto kirjaa päätöksen<br/>specs/-kansioon] --> c3[commit] --> w3[tavallinen tehtävän kulku<br/>coder → tester → reviewer → …]
    end
```

## Testiympäristö testiajon aikana

`scripts/run-tests.sh [api|ui|all]` käynnistää testiympäristön, ajaa testit ja siivoaa jälkensä. Paluukoodi on 0 = PASSED, 1 = FAILED ja 2 = ERROR.

```mermaid
flowchart LR
    subgraph Kehitys["Käyttäjän kehitysympäristö (ei kosketa)"]
        V0[Vite :5173] --> B0[FastAPI :8000]
    end
    subgraph Testit["scripts/run-tests.sh"]
        RA[Robot: tests/api] --> B1[FastAPI :8001]
        RU[Robot + Chromium: tests/ui] --> V1[Vite :5174<br/>API_PROXY_TARGET=:8001] --> B1
    end
    B0 --> DB[(PostgreSQL WSL:ssä<br/>127.0.0.1:5432<br/>yhteinen kehityskanta)]
    B1 --> DB
    K[wsl sleep keep-alive] -.pitää hereillä.-> DB
    RA & RU --> RES[test-results/api, ui<br/>→ rebot → combined<br/>+ summary.txt]
```

Testit luovat omat ajokohtaisesti yksilöidyt henkilönsä (`Rftest…`) ja poistavat ne lopuksi. Skripti tarkistaa ajon jälkeen, ettei niitä jäänyt. Muuhun dataan ei kosketa, eikä asiakasnumerosekvenssiä nollata (ks. `specs/testing-standards.md` luku 4.4).
