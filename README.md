# Juanonymizer

![Platform: macOS 15+ på Apple Silicon](https://img.shields.io/badge/macOS_15%2B-Apple_Silicon-30343B)
![Brugerflade: SwiftUI](https://img.shields.io/badge/brugerflade-SwiftUI-C55232)
[![Dansk model: DaCy Small](https://img.shields.io/badge/dansk_model-DaCy_Small-346557)](https://github.com/centre-for-humanities-computing/DaCy)
[![Kodelicens: Apache 2.0](https://img.shields.io/badge/licens-Apache_2.0-325D82)](LICENSE)
[![GitHub-stjerner](https://img.shields.io/github/stars/somejuandk/Juanonymizer?style=flat&label=Stjerner)](https://github.com/somejuandk/Juanonymizer)

**Skjul personoplysninger i din tekst ved hjælp af en lokal dansk sprogmodel, før du sender den til ChatGPT, Claude eller en anden AI-chat. Gendan personoplysninger i svaret, når du skal bruge det igen.**

**[Hent Juanonymizer 0.3.2 til Mac](https://github.com/somejuandk/Juanonymizer/releases/download/v0.3.2/Juanonymizer-0.3.2-arm64-local.dmg)** · 388 MB · [Installation](#installation) · [Sikkerhedstest](#sikkerhedstest)

Du skal bruge en **Mac med Apple-chip (M1 eller nyere) og macOS 15 eller nyere**.

Et navn midt i et langt referat eller et telefonnummer i en mailsignatur er let at overse. Med ét klik på **Scan tekst** gennemgår den danske sprogmodel DaCy teksten på din Mac. Den genkender blandt andet personnavne ud fra sammenhængen, mens danske regler hjælper med at finde fx telefonnumre og CPR-numre. Originalteksten bliver på din Mac under scanningen, også når du er online. Du ser resultatet, før du selv kopierer det til chatten.

## Kan jeg bruge appen?

Er du i tvivl om din Mac, kan du kopiere spørgsmålet her til din agent, før du henter appen.

```text
Kan jeg bruge Juanonymizer på min computer?
Læs systemkravene på https://github.com/somejuandk/Juanonymizer.
Har du adgang til min Mac, så tjek chip og macOS-version.
Ellers bed mig om de to oplysninger fra  → Om denne Mac.
Fortæl mig, om min computer opfylder kravene, uden at hente eller installere appen.
```

## Fra supportnotat til brugbart svar

Når du åbner appen, kan du prøve den på dette fiktive supportnotat:

```text
Jeg kan ikke åbne vagtplanen efter opdateringen. Jeg er den eneste nattevagt og skal kende mine vagter inden weekenden. Kan I ringe inden fredag kl. 12?

Line Holm
Telefon: 00 24 68 10 · Mail: line@example.com
CPR-nr.: 140280-0000
```

1. **Scan tekst.** Appen erstatter Line Holm med `[PERSON_1]`, telefonnummeret med `[TELEFON_1]`, mailadressen med `[MAIL_1]` og CPR-nummeret med `[CPR_1]`. Fristen fredag kl. 12 bliver stående.
2. **Gennemlæs og kopiér.** Rollen “den eneste nattevagt” kan også afsløre, hvem der skriver. Markér ordene i forhåndsvisningen og vælg **Skjul og husk**, hvis du vil erstatte dem med `[SKJULT_1]`. Vælg **Kopiér beskyttet tekst**. Bed fx chatten om at skrive en kort opgave til en kollega og bevare pladsholderne.
3. **Gendan svaret.** Indsæt chattens svar under **Gendan svar** og vælg **Gendan oplysninger**. Et svar som `Ring til [PERSON_1] på [TELEFON_1] inden fredag kl. 12. Hjælp [SKJULT_1] med at åbne vagtplanen.` bliver til:

> Ring til Line Holm på 00 24 68 10 inden fredag kl. 12. Hjælp den eneste nattevagt med at åbne vagtplanen.

<img src="docs/images/beskyt-og-gendan.gif" width="660" alt="Automatisk scanning af supportnotatet, valgfri skjulning af rollen og gendannelse af svaret i appen.">

[Se den automatiske scanning som stillbillede](docs/images/beskyt-tekst.png) · [Se det gendannede svar](docs/images/gendan-svar.png)

Det kaldes **pseudonymisering**, fordi appen kan sætte de oprindelige oplysninger tilbage. Hold appen åben, mens du arbejder. Koblingerne ligger i hukommelsen og slettes, når du vælger **Ny samtale** eller afslutter appen. Gendannelse kræver, at chatten har bevaret pladsholderen. Når du kopierer det gendannede svar, ligger personoplysningerne igen på din udklipsholder.

**Flere former af samme navn.** Et fuldt navn og dets entydige kortformer deler en pladsholder. Hvis svaret bruger den lige så mange gange som den seneste scanning af personen, gendannes navneformerne i deres oprindelige rækkefølge. Har chatten fjernet eller tilføjet forekomster, bruger appen personens fulde navn, hvis det er kendt. Fx bliver pladsholderen til “Line Holm”, også når “Line” stod først i originalen. Tjek derfor navnene, når chatten har omarrangeret teksten.

## Installation

Appen er afprøvet på én 14″ MacBook Pro med M4 og macOS 15.3.1.

1. Hent DMG-filen via downloadlinket øverst på siden. Åbn diskbilledet, og træk **Juanonymizer** over på **Programmer**.
2. Åbn **Juanonymizer** fra **Programmer**. Første gang viser macOS en advarsel. Følg de fire trin under [Første gang: macOS advarer om appen](#første-gang-macos-advarer-om-appen). DaCy og alt andet, appen skal bruge, følger med.
3. Vælg **Scan tekst** på supportnotatet i vinduet. Appen tager op til 100.000 tegn pr. scanning. Du kan dele en længere tekst i flere scanninger i samme samtale.

### Første gang: macOS advarer om appen

Første gang du åbner Juanonymizer, markerer macOS appen som usikker og vil ikke åbne den. Det sker, fordi appen ikke er signeret og notariseret hos Apple endnu. Advarslen siger ikke noget om, hvad appen gør. Du kommer forbi den på under et minut:

1. **Åbn appen, og klik på OK i advarslen.** macOS skriver, at Apple ikke kan undersøge “Juanonymizer” for skadelig software. Vælg **OK**, ikke **Flyt til papirkurv**.
2. **Åbn Systemindstillinger → Anonymitet og sikkerhed**, og rul ned til afsnittet **Sikkerhed**.
3. **Klik på Åbn alligevel** ud for Juanonymizer. Knappen kommer først frem, når du har prøvet at åbne appen og lukket advarslen i trin 1. Kan du ikke se den, så åbn appen en gang til, og klik på **OK** igen.
4. **Klik på Åbn**, når advarslen vises igen. Beder macOS om din adgangskode eller Touch ID, så godkend.

Det skal du kun gøre én gang. Derefter åbner appen som alle andre. [Apples vejledning](https://support.apple.com/da-dk/102445)

**Er det sikkert?** Appen er testet for sikkerhed, og intet forlader din Mac. Den kører i Apples sandkasse uden adgang til netværket, så den kan ikke sende din tekst nogen steder hen. Koden ligger åbent, og du kan sammenligne filens SHA-256 med værdien i SECURITY.md, hvis du vil være sikker på, at du har den rigtige fil. [Sikkerhedstest og SHA-256](SECURITY.md)

**Hvornår skal du stoppe?** Hvis macOS skriver noget andet end ovenfor, for eksempel at appen er beskadiget eller vil beskadige din computer. Så er filen ikke den, der blev udgivet. Slet den, og hent den igen fra [projektets udgivelser](https://github.com/somejuandk/Juanonymizer/releases).

**Bliver det nemmere?** Ja, hvis nok mennesker synes, appen er nyttig. Så bliver den signeret og notariseret hos Apple, og advarslen forsvinder. En [stjerne på GitHub](https://github.com/somejuandk/Juanonymizer) er den nemmeste måde at vise det på.

<details>
<summary>Installér med hjælp fra en agent</summary>

Giv en agent med lokal adgang til din Mac denne besked:

> Hjælp mig med at installere Juanonymizer fra https://github.com/somejuandk/Juanonymizer. Tjek min chip og macOS-version, hent DMG-filen til Juanonymizer 0.3.2 fra repoets udgivelser, og sammenlign dens SHA-256 med SECURITY.md. Installér den i Programmer, lad mig selv godkende en eventuel macOS-advarsel, og vis mig beskyttelse og gendannelse med et fiktivt eksempel.

</details>

## Kommandolinje

Appen er alt, du behøver. Arbejder du i Terminal, følger kommandoen `juanonymizer` med i samme app. Den bruger samme model og regler og kører lige så lokalt.

<details>
<summary>Sådan bruger du kommandoen i Terminal</summary>

Når appen ligger i Programmer, kan du give kommandoen et kort navn i Terminal:

```sh
mkdir -p "$HOME/.local/bin"
ln -s /Applications/Juanonymizer.app/Contents/MacOS/Juanonymizer "$HOME/.local/bin/juanonymizer"
export PATH="$HOME/.local/bin:$PATH"
```

Linket bliver liggende. Den sidste linje gælder for det åbne terminalvindue. Du kan også kalde `~/.local/bin/juanonymizer` direkte.

Beskyt en fiktiv mailadresse. På stdout får du `Skriv til [MAIL_1] inden fredag.` i en ny samtale.

```sh
juanonymizer new
printf '%s\n' 'Skriv til demo@example.com inden fredag.' | juanonymizer protect
```

Gendan derefter et svar, hvor chatten har bevaret pladsholderen. Resultatet er `Jeg skriver til demo@example.com torsdag.`

```sh
printf '%s\n' 'Jeg skriver til [MAIL_1] torsdag.' | juanonymizer restore
```

Begge kommandoer læser UTF-8 fra stdin og accepterer også `-`. Brug `juanonymizer protect < notat.txt` til en fil. Shellens omdirigering åbner filen. Antal og fejl går til stderr. Exitkoderne er 0 ved succes, 2 ved ugyldigt input, 3 over 100.000 tegn, 4 ved gendannelse uden aktiv samtale og 5 ved en læse-, proces- eller forbindelsesfejl.

Terminalvinduer under din brugerkonto deler én CLI-samtale. Appvinduet har sin egen. `juanonymizer status` viser antal koblinger, og om modellen er indlæst. Efter **2 minutter uden scanning** frigives modellen. Du kan stadig gendanne svar, og næste `protect` indlæser modellen igen. Efter **60 minutter uden brug** lukker samtalen, og koblingerne slettes. `new` nulstiller koblingerne med det samme. `stop` lukker baggrundsprocessen.

Tekst sendt videre med `pbcopy` får ikke appens fortrolighedsmærke. Brug omdirigering eller et rør til rigtig tekst, så selve teksten holdes ude af shellhistorikken.

</details>

## Hvad finder DaCy?

**DaCy Small** er en dansk sprogmodel fra Kenneth Enevoldsen og bidragyderne til DaCy ved Center for Humanities Computing, Aarhus Universitet. Appen bruger *Named Entity Recognition* (NER), også kaldet navnegenkendelse. Modellen bruger ordene omkring et navn til at vurdere, om det fx er en person, en organisation eller et sted. [DaCy på GitHub](https://github.com/centre-for-humanities-computing/DaCy) · [Modelkort og træningsdata](https://huggingface.co/chcaa/da_dacy_small_trf)

Flere lokale modeller blev afprøvet. Valget faldt på DaCy Small, fordi den er lille og hurtig, og fordi både model og kode kan deles under åbne licenser. De 20 fiktive referencetekster bruges til at kontrollere modellens egne fund. [Modelvalg og målinger](docs/model-selection/results.md)

**Juanonymizers danske regler** supplerer modellen uden at ændre dens vægte. De finder blandt andet:

- CPR-numre med og uden bindestreg, fødselsdatoer med ledeord, mailadresser og telefonnumre, fx 4+4 cifre eller et kompakt nummer efter *mobil*.
- Gadeadresser med husnummer, etage, postnummer og by samt personlige profillinks, fx på LinkedIn.
- Registrerings- og kontonumre, danske IBAN-numre, nøglebokskoder samt ordre-, medlems-, kunde- og sagsnumre med ledeord.

De seks kalibreringseksempler viser, hvilke oplysninger der er nyttige at bevare, fx frister og beløb. [Kalibrering](docs/model-selection/calibration.md) · [Reglerne](engine/scan.py) · [Hent den fastlåste lokale model separat](https://huggingface.co/chcaa/da_dacy_small_trf/resolve/17a2ed0d197543c3ce82f67daec4dcd43a48cfc0/da_dacy_small_trf-any-py3-none-any.whl)

Juanonymizer er et hjælpemiddel. En beskrivelse som “den eneste nattevagt på afdelingen” kan afsløre en person, selv når navnet er skjult. Brug **Skjul og husk** på hele beskrivelsen, hvis den kan identificere nogen.

### Hvor godt genkender DaCy navne i dansk tekst?

DaCy-udviklerne har målt de tre modeller på samme danske testsæt, DaNE. *Genfundne navne* viser, hvor stor en andel af de annoterede navne modellen fandt og klassificerede korrekt. *F1* tager også højde for fejlagtige markeringer. Testen omfatter blandt andet navne på personer, steder og organisationer.

| DaCy-model | Genfundne navne | F1 (0–100) |
|---|---:|---:|
| **Small** (følger med Juanonymizer) | 81,72 % | 82,38 |
| Medium | 84,59 % | 85,82 |
| Large | 86,20 % | 87,38 |

Tallene gælder modellernes navnegenkendelse. Juanonymizers regler for fx CPR- og telefonnumre er afprøvet separat i appen. [Modelkort for Small](https://huggingface.co/chcaa/da_dacy_small_trf) · [Medium](https://huggingface.co/chcaa/da_dacy_medium_trf) · [Large](https://huggingface.co/chcaa/da_dacy_large_trf)

## Sikkerhedstest

Appens installations-, scannings- og CLI-prøver samt privatlivsprøven er gennemført på Mac. En manuel rundtur fra beskyttelse til gendannelse er også afprøvet. De samme prøver er kørt fra det færdige diskbillede. [Kontroller, begrænsninger og SHA-256](SECURITY.md) · [Rapportér en sårbarhed privat](https://github.com/somejuandk/Juanonymizer/security/advisories/new)

## Gratis at bruge og bygge videre på

Juanonymizer er gratis. Du må bruge, ændre, forke og dele projektets kode under Apache 2.0. Bevar de relevante licenser og krediteringer, når du deler en kopi. Tak til DaCy-udviklerne for den danske model og til Jón Friðrik Daðason for Nordic ELECTRA-Small, som modellen bygger på. Model, grundmodel og biblioteker har deres egne licenser. [Licens](LICENSE) · [Kreditering](NOTICE) · [Tredjepartskode og kilder](docs/build/tredjepart.md)

Forslag, danske testeksempler og bidrag til fx en Windows-version er velkomne. Brug gerne fiktive data, når du opretter et issue eller et pull request. [Byg appen fra kilde](docs/build/build.md)

Hvis appen hjalp dig, vil jeg sætte pris på en **stjerne på GitHub**. [Giv projektet en stjerne](https://github.com/somejuandk/Juanonymizer)
