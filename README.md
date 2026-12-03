# Juanonymizer

![Platform: macOS 15+ på Apple Silicon](https://img.shields.io/badge/macOS_15%2B-Apple_Silicon-30343B)
![Brugerflade: SwiftUI](https://img.shields.io/badge/brugerflade-SwiftUI-C55232)
[![Dansk model: DaCy Small](https://img.shields.io/badge/dansk_model-DaCy_Small-346557)](https://github.com/centre-for-humanities-computing/DaCy)
[![Kodelicens: Apache 2.0](https://img.shields.io/badge/licens-Apache_2.0-325D82)](LICENSE)
[![GitHub-stjerner](https://img.shields.io/github/stars/somejuandk/Juanonymizer?style=flat&label=Stjerner)](https://github.com/somejuandk/Juanonymizer)

**Skjul personoplysninger i din tekst, før du sender den til ChatGPT, Claude eller en anden AI-chat. Gendan dem i svaret, når du skal bruge det.**

En chat kan sagtens hjælpe dig med at forkorte et mødereferat, formulere et kundesvar eller prioritere supportsager uden at kende personernes navne, CPR-numre eller bankoplysninger. Juanonymizer hjælper dig med at opdage de oplysninger, der ellers let kommer med, når du kopierer en tekst.

**Din originaltekst bliver på din Mac under scanningen.** Den danske sprogmodel DaCy følger med appen og kører lokalt, også uden internet. Juanonymizer erstatter de personoplysninger, den finder, med markører. Du kan derfor gennemlæse den beskyttede tekst, før du selv kopierer den til ChatGPT, Claude eller en anden tjeneste i skyen. Når du får svar, kan Juanonymizer sætte oplysningerne tilbage på din Mac.

## Kan jeg bruge appen?

Du skal bruge en **Mac med Apple-chip (M1 eller nyere) og macOS 15 eller nyere**. Er du i tvivl, kan du kopiere spørgsmålet her til din agent, før du henter appen.

```text
Kan jeg bruge Juanonymizer på min computer?
Læs systemkravene på https://github.com/somejuandk/Juanonymizer.
Har du adgang til min Mac, så tjek chip og macOS-version.
Ellers bed mig om de to oplysninger fra  → Om denne Mac.
Fortæl mig, om min computer opfylder kravene, uden at hente eller installere appen.
```

**[Hent Juanonymizer 0.2.3 til Mac (.dmg · 369 MiB)](https://github.com/somejuandk/Juanonymizer/releases/download/v0.2.3/Juanonymizer-0.2.3-arm64-local.dmg)** · [Installation](#installation) · [Sikkerhedstest](#sikkerhedstest)

## Fra supportnotat til brugbart svar

1. **Beskyt teksten.** Indsæt dit notat, og vælg **Scan tekst**. I eksemplet bliver Line Holms navn og telefonnummer skjult. Fejlen i kalenderen og fristen fredag kl. 12 bliver stående.
2. **Gennemlæs forhåndsvisningen.** Kan du stadig genkende nogen, fx på et særligt kaldenavn? Markér kaldenavnet, og klik på **Skjul og husk**. Appen erstatter den valgte forekomst med en markør og husker originalen i denne samtale. Står kaldenavnet flere steder, så markér også de andre forekomster. Vælg **Kopiér beskyttet tekst**, når du er tilfreds.
3. **Brug din AI-chat.** Indsæt den beskyttede tekst, og bed fx om en kort opgave til en kollega. Bed chatten om at bevare markørerne.
4. **Gendan svaret.** Kopiér chattens svar, og indsæt det under **Gendan svar** i Juanonymizer. Klik på **Gendan oplysninger**. Nu står der igen, hvem kollegaen skal ringe til og på hvilket nummer. De oplysninger, du selv har skjult, gendannes på samme måde.

<img src="docs/images/beskyt-og-gendan.gif" width="640" alt="Først erstattes Line Holm og telefonnummeret med to markører i et fiktivt supportnotat. Derefter indsættes navn og nummer igen i et kort svar med samme frist.">

Billederne viser scanning og gendannelse i 0.2.2. I 0.2.3 finder du også **Skjul og husk** ved forhåndsvisningen.

[Vis stillbillede af beskyttelsen](docs/images/beskyt-tekst.png) · [Vis stillbillede af gendannelsen](docs/images/gendan-svar.png)

Det kaldes **pseudonymisering**, fordi appen kan sætte de oprindelige oplysninger tilbage. Hold appen åben, mens du arbejder. Koblingerne ligger i hukommelsen og slettes, når du vælger **Ny samtale** eller afslutter appen. Gendannelse kræver, at chatten har bevaret markøren. Når du kopierer det gendannede svar, ligger personoplysningerne igen på din udklipsholder.

## Installation

Betaen er afprøvet på én 14″ MacBook Pro med M4 og macOS 15.3.1.

1. Hent DMG-filen øverst på siden. Åbn den, og træk **Juanonymizer** over på mappen **Programmer**.
2. Åbn **Juanonymizer** fra **Programmer**. DaCy og alt andet, appen skal bruge, er allerede installeret.
3. Vælg **Scan tekst** på den fiktive tekst i vinduet for at prøve appen. Du kan derefter indsætte din egen tekst på op til 4.000 tegn.

**Hvis macOS ikke kan bekræfte udvikleren:** Betaen er lokalt signeret og mangler Apples notarbekræftelse. Hvis du har hentet den fra dette repo og stoler på den, så prøv først at åbne appen. Gå derefter til **Systemindstillinger → Anonymitet & sikkerhed → Åbn alligevel**, og bekræft med **Åbn**. Hvis macOS melder om skadelig software eller en beskadiget fil, skal du afbryde installationen. [Apples vejledning](https://support.apple.com/da-dk/102445)

<details>
<summary>Installér med hjælp fra en agent</summary>

Giv en agent med lokal adgang til din Mac denne besked:

> Hjælp mig med at installere Juanonymizer fra https://github.com/somejuandk/Juanonymizer. Tjek min chip og macOS-version, hent 0.2.3-betaens DMG fra repoets udgivelser, og sammenlign dens SHA-256 med SECURITY.md. Installér den i Programmer, lad mig selv godkende en eventuel macOS-advarsel, og vis mig beskyttelse og gendannelse med et fiktivt eksempel.

</details>

## Hvad finder DaCy?

**DaCy Small** er en dansk sprogmodel fra Kenneth Enevoldsen og bidragyderne til DaCy ved Center for Humanities Computing, Aarhus Universitet. Appen bruger *Named Entity Recognition* (NER), også kaldet navnegenkendelse. Modellen bruger ordene omkring et navn til at vurdere, om det fx er en person, en organisation eller et sted. [DaCy på GitHub](https://github.com/centre-for-humanities-computing/DaCy) · [Modelkort og træningsdata](https://huggingface.co/chcaa/da_dacy_small_trf)

**Vores tilpasning består af danske regler og afprøvning.** Vi brugte seks fiktive hverdagseksempler til at fastlægge, hvad der skulle skjules, og vurderede derefter resultater på 20 nye tekster. Oven på DaCys oprindelige model har vi tilføjet mønstre for bl.a. CPR-numre, e-mailadresser, danske telefonnumre, bankernes registrerings- og kontonumre, ordrenumre, profillinks og koder til nøglebokse. Fx hjælper ordet *reg.nr.* appen med at forstå de fire cifre, der følger. Modellens vægte er uændrede. Dine tekster bruges kun til den lokale scanning og gendannelse. [De seks eksempler](docs/model-selection/calibration.md) · [De danske regler](engine/scan.py) · [Hent den præcise DaCy-model separat](https://huggingface.co/chcaa/da_dacy_small_trf/resolve/17a2ed0d197543c3ce82f67daec4dcd43a48cfc0/da_dacy_small_trf-any-py3-none-any.whl)

Juanonymizer er et hjælpemiddel. En beskrivelse som “den eneste nattevagt på afdelingen” kan afsløre en person, selv når navnet er skjult. Brug **Skjul og husk** på hele beskrivelsen, hvis den kan identificere nogen.

## Sikkerhedstest

0.2.3 bestod kontrol af diskbilledet og appens signatur. Med netværket blokeret testede vi scanning og gendannelse fra DMG’en. Alle 20 referenceeksempler gav de forventede modelmarkeringer. Syv prøver af de danske regler bestod, og ni prøver gav præcis den forventede forhåndsvisning. Det er en kontrol af kendte eksempler. Nye tekster kan stadig give fejl.

Vi gennemgik 66 sikkerhedsvarsler fra den tidligere beta og opdaterede PyTorch og filelock. Der er fortsat 29 forskellige varsler for det medfølgende Transformers-bibliotek. Med appens faste model fandt vi ingen vej fra tekstfeltet til de berørte funktioner. Du kan tjekke din download mod den offentliggjorte SHA-256. [Testresultater og kontrolsum](SECURITY.md) · [Rapportér en sårbarhed privat](https://github.com/somejuandk/Juanonymizer/security/advisories/new)

## Gratis at bruge og bygge videre på

Juanonymizer er gratis. Du må bruge, ændre, forke og dele projektets kode under Apache 2.0. Bevar de relevante licenser og krediteringer, når du deler en kopi. Tak til DaCy-udviklerne for den danske model og til Jón Friðrik Daðason for Nordic ELECTRA-Small, som modellen bygger på. Model, grundmodel og biblioteker har deres egne licenser. [Licens](LICENSE) · [Kreditering](NOTICE) · [Tredjepartskode og kilder](docs/build/tredjepart.md)

Forslag, danske testeksempler og bidrag til fx en Windows-version er velkomne. Brug gerne fiktive data, når du opretter et issue eller et pull request. [Byg appen fra kilde](docs/build/build.md)

Hvis appen hjalp dig, vil jeg sætte pris på en **stjerne på GitHub**. [Giv projektet en stjerne](https://github.com/somejuandk/Juanonymizer)
