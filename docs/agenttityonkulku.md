# Agenttityönkulku

Tämä dokumentti kuvaa, miten projektin Claude Code -agentit tekevät yhteistyötä. Säännöt on kirjattu tiedostoon [CLAUDE.md](../CLAUDE.md), ja agenttien omat ohjeet ovat kansiossa [.claude/agents/](../.claude/agents/).

## Roolit

| Toimija | Malli | Tehtävä | Saa muokata |
|---|---|---|---|
| **Käyttäjä** | – | Antaa tehtävät, tekee speksipäätökset, pyytää pushin | kaikkea |
| **Pääistunto** | (istunnon malli) | Ohjaa työnkulkua: käynnistää agentit, välittää raportit ja palautteen, kirjaa käyttäjän päätökset speksiin, commitoi, ylläpitää tätä dokumenttia | `specs/`, `CLAUDE.md`, `.claude/agents/`, `docs/agenttityonkulku.md`, git |
| **coder** | opus | Toteuttaa backendin ja frontendin speksin mukaan | `app/`, `alembic/`, `frontend/`, `requirements.txt` |
| **tester** | opus | Generoi ja ajaa API- ja UI-testit, tallentaa tulokset | `tests/`, `test-results/` |
| **reviewer** | opus | Katselmoi koodin, testit ja dokumentaation speksiä vasten | ei mitään (vain luku) |
| **documenter** | sonnet | Ylläpitää README:tä, käyttöohjetta, muutoslokia, jäljitettävyysmatriisia ja arkkitehtuurikuvausta | `README.md`, `CHANGELOG.md`, `docs/` (paitsi `docs/agenttityonkulku.md`) |

**Agentit eivät voi käynnistää toisiaan eivätkä kysyä käyttäjältä.** Kaikki kulkee pääistunnon kautta. Agentit kommunikoivat sovituilla raporttimuodoilla:

- coder ja tester aloittavat raporttinsa osiolla **"Katselmoitava laajuus"**, ja reviewer katselmoi vain sen
- reviewer antaa tuloksen **APPROVED / CHANGES_REQUESTED** ja numeroidut löydökset **R1, R2, …** (BLOCKER / MAJOR / MINOR)
- tester antaa testiajosta tuloksen **PASSED / FAILED / ERROR** ja luokittelee epäonnistumiset (**SOVELLUSVIRHE / TESTIVIRHE / YMPÄRISTÖ / SPEKSI EPÄSELVÄ**)

## Kokonaiskuva

```mermaid
flowchart LR
    U([Käyttäjä]) <-- "tehtävät, päätökset ⇄ yhteenvedot, kysymykset" --> P{{Pääistunto<br/>ohjaa CLAUDE.md:n mukaan}}
    P -- "commit, push (pyynnöstä)" --> G[(git)]

    P <-- "tehtävä ⇄ raportti" --> CO[coder]
    P <-- "laajuus ⇄ testit, testitulos" --> TE[tester]
    P <-- "raportit ⇄ APPROVED / löydökset" --> RE[reviewer]
    P <-- "laajuudet ⇄ raportti" --> DO[documenter]

    CO --> APP[(app/<br/>alembic/<br/>frontend/)]
    TE --> TST[(tests/<br/>test-results/)]
    DO --> DOC[(README<br/>CHANGELOG<br/>docs/)]
    RE -. "lukee, ajaa tarkistuksia" .-> APP

    SP[/"specs/ — määräävä lähde kaikille agenteille"/]
```

## Tehtävän kulku (sekvenssikaavio)

Tavallinen tehtävä, joka muuttaa sovellusta. Korjauskierrokset on kuvattu `alt`- ja `loop`-lohkoina.

```mermaid
sequenceDiagram
    autonumber
    actor U as Käyttäjä
    participant P as Pääistunto
    participant C as coder
    participant T as tester
    participant R as reviewer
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

    P->>T: Tila 2: aja API- ja UI-testit
    T->>T: Backend :8001, Vite :5174, WSL keep-alive
    T-->>P: PASSED / FAILED / ERROR + test-results/ (api, ui, combined)
    alt FAILED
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
    Testiajo: Testiajo (tester, tila 2)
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
    Katselmointi --> Kysy: 3 kierrosta ilman hyväksyntää\ntai tulkintaerimielisyys

    Testiajo --> Dokumentointi: PASSED
    Testiajo --> Korjaus: FAILED (SOVELLUSVIRHE / TESTIVIRHE)
    Testiajo --> Kysy: FAILED (SPEKSI EPÄSELVÄ)
    Testiajo --> Ymparisto: ERROR
    Ymparisto --> Testiajo: esim. WSL käynnistetty
    Ymparisto --> Kysy: ei korjaannu

    Dokumentointi --> DokTarkistus
    DokTarkistus --> Dokumentointi: löydöksiä
    DokTarkistus --> Commit: hyväksytty

    Kysy --> Toteutus: käyttäjän päätös kirjattu speksiin
    Commit --> [*]: yhteenveto käyttäjälle\n(push vain pyynnöstä)
```

## Erilliset työnkulut

```mermaid
flowchart TB
    subgraph PT["Pelkkä testaus (käyttäjä: 'aja testit')"]
        direction LR
        p1[Pääistunto] --> t1[tester, tila 2] --> r1[Tulos käyttäjälle] --> x1[ei korjauksia eikä committia<br/>ilman pyyntöä]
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

```mermaid
flowchart LR
    subgraph Kehitys["Käyttäjän kehitysympäristö (ei kosketa)"]
        V0[Vite :5173] --> B0[FastAPI :8000]
    end
    subgraph Testit["tester-agentin testiympäristö"]
        RA[Robot: tests/api] --> B1[FastAPI :8001]
        RU[Robot + Chromium: tests/ui] --> V1[Vite :5174<br/>API_PROXY_TARGET=:8001] --> B1
    end
    B0 --> DB[(PostgreSQL WSL:ssä<br/>127.0.0.1:5432<br/>yhteinen kehityskanta)]
    B1 --> DB
    K[wsl sleep keep-alive] -.pitää hereillä.-> DB
    RA & RU --> RES[test-results/api, ui<br/>→ rebot → combined]
```

Testit luovat omat ajokohtaisesti yksilöidyt henkilönsä (`Rftest…`) ja poistavat ne lopuksi. Muuhun dataan ei kosketa, eikä asiakasnumerosekvenssiä nollata (ks. `specs/testing-standards.md` luku 4.4).
