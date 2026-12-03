# Juanonymizer

![Platform: macOS 15+ på Apple Silicon](https://img.shields.io/badge/macOS_15%2B-Apple_Silicon-30343B)
![Brugerflade: SwiftUI](https://img.shields.io/badge/brugerflade-SwiftUI-C55232)
[![Dansk model: DaCy Small](https://img.shields.io/badge/dansk_model-DaCy_Small-346557)](https://github.com/centre-for-humanities-computing/DaCy)
[![Kodelicens: Apache 2.0](https://img.shields.io/badge/licens-Apache_2.0-325D82)](LICENSE)
[![GitHub-stjerner](https://img.shields.io/github/stars/somejuandk/Juanonymizer?style=flat&label=Stjerner)](https://github.com/somejuandk/Juanonymizer)

**Skjul personoplysninger i din tekst ved hjælp af en lokal dansk sprogmodel, før du sender den til ChatGPT, Claude eller en anden AI-chat. Gendan personoplysninger i svaret, når du skal bruge det igen.**

**[Hent Juanonymizer 0.2.3 til Mac (.dmg · 369 MiB)](https://github.com/somejuandk/Juanonymizer/releases/download/v0.2.3/Juanonymizer-0.2.3-arm64-local.dmg)** · [Installation](#installation) · [Sikkerhedstest](#sikkerhedstest)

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

I dette fiktive supportnotat er opgaven at hjælpe en medarbejder med at åbne vagtplanen inden fredag. Nederst i appens vindue kan du se, hvad ét klik på **Scan tekst** har skjult.

<img src="docs/images/beskyt-og-gendan.gif" width="660" alt="Juanonymizer 0.2.3 skjuler automatisk navn, telefonnummer, mail og CPR-nummer i et supportnotat. Brugeren skjuler også rollen som eneste nattevagt. Det omskrevne svar får navn, telefonnummer og rolle tilbage.">

1. **Scan og gennemlæs.** Appen skjuler selv Line Holms navn, telefonnummer, mailadresse og CPR-nummer. Problemet med vagtplanen og fristen fredag kl. 12 står stadig i teksten.
2. **Kopiér til din AI-chat.** Vil du skjule en ekstra detalje, kan du markere den i forhåndsvisningen og vælge **Skjul og husk**. I eksemplet er det “den eneste nattevagt”. Vælg **Kopiér beskyttet tekst**, og bed fx chatten om at skrive en kort opgave til en kollega og bevare markørerne.
3. **Gendan svaret.** Indsæt chattens svar under **Gendan svar**, og klik på **Gendan oplysninger**. Kollegaen kan nu se, hvem der skal ringes til og på hvilket nummer. Mail og CPR er udeladt i chattens svar og dukker derfor heller ikke op i den gendannede tekst.

[Se den automatiske scanning som stillbillede](docs/images/beskyt-tekst.png) · [Se det gendannede svar](docs/images/gendan-svar.png)

Det kaldes **pseudonymisering**, fordi appen kan sætte de oprindelige oplysninger tilbage. Hold appen åben, mens du arbejder. Koblingerne ligger i hukommelsen og slettes, når du vælger **Ny samtale** eller afslutter appen. Gendannelse kræver, at chatten har bevaret markøren. Når du kopierer det gendannede svar, ligger personoplysningerne igen på din udklipsholder.

## Installation

Betaen er afprøvet på én 14″ MacBook Pro med M4 og macOS 15.3.1.

1. [Hent DMG-filen](https://github.com/somejuandk/Juanonymizer/releases/download/v0.2.3/Juanonymizer-0.2.3-arm64-local.dmg). Åbn den, og træk **Juanonymizer** over på mappen **Programmer**.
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

**Juanonymizers tilpasning består af danske regler og afprøvning.** Juanonymizer brugte seks fiktive hverdagseksempler til at fastlægge, hvad der skulle skjules, og lod derefter en bedømmer vurdere resultaterne på 20 nye tekster. Appen supplerer DaCy med mønstre for bl.a. CPR-numre, e-mailadresser, danske telefonnumre, bankernes registrerings- og kontonumre, ordrenumre, profillinks og koder til nøglebokse. Fx hjælper ordet *reg.nr.* appen med at forstå de fire cifre, der følger. Modellens vægte er uændrede. Dine tekster bruges kun til den lokale scanning og gendannelse. [De seks eksempler](docs/model-selection/calibration.md) · [De danske regler](engine/scan.py) · [Hent den præcise DaCy-model separat](https://huggingface.co/chcaa/da_dacy_small_trf/resolve/17a2ed0d197543c3ce82f67daec4dcd43a48cfc0/da_dacy_small_trf-any-py3-none-any.whl)

Juanonymizer er et hjælpemiddel. En beskrivelse som “den eneste nattevagt på afdelingen” kan afsløre en person, selv når navnet er skjult. Brug **Skjul og husk** på hele beskrivelsen, hvis den kan identificere nogen.

### Hvor godt genkender DaCy navne i dansk tekst?

DaCy-udviklerne har målt de tre modeller på samme danske testsæt, DaNE. *Genfundne navne* viser, hvor stor en andel af de annoterede navne modellen fandt og klassificerede korrekt. *F1* tager også højde for fejlagtige markeringer. Testen omfatter blandt andet navne på personer, steder og organisationer.

| DaCy-model (version 0.2.0) | Genfundne navne | F1 (0–100) |
|---|---:|---:|
| **Small** (følger med Juanonymizer) | 81,72 % | 82,38 |
| Medium | 84,59 % | 85,82 |
| Large | 86,20 % | 87,38 |

Tallene gælder modellernes navnegenkendelse. Juanonymizers regler for fx CPR- og telefonnumre er afprøvet separat i appen. [Modelkort for Small](https://huggingface.co/chcaa/da_dacy_small_trf) · [Medium](https://huggingface.co/chcaa/da_dacy_medium_trf) · [Large](https://huggingface.co/chcaa/da_dacy_large_trf)

## Sikkerhedstest

0.2.3 bestod kontrol af diskbilledet og appens signatur. Scanning og gendannelse fra DMG’en bestod også med netværket blokeret. Alle 20 referenceeksempler gav de forventede modelmarkeringer. Syv prøver af de danske regler bestod, og ni prøver gav præcis den forventede forhåndsvisning. Det er en kontrol af kendte eksempler. Nye tekster kan stadig give fejl.

Juanonymizer gennemgik 66 sikkerhedsvarsler fra den tidligere beta og opdaterede PyTorch og filelock. Der er fortsat 29 forskellige varsler for det medfølgende Transformers-bibliotek. Gennemgangen fandt ingen vej fra tekstfeltet til de berørte funktioner med appens faste model. Du kan tjekke din download mod den offentliggjorte SHA-256. [Testresultater og kontrolsum](SECURITY.md) · [Rapportér en sårbarhed privat](https://github.com/somejuandk/Juanonymizer/security/advisories/new)

## Gratis at bruge og bygge videre på

Juanonymizer er gratis. Du må bruge, ændre, forke og dele projektets kode under Apache 2.0. Bevar de relevante licenser og krediteringer, når du deler en kopi. Tak til DaCy-udviklerne for den danske model og til Jón Friðrik Daðason for Nordic ELECTRA-Small, som modellen bygger på. Model, grundmodel og biblioteker har deres egne licenser. [Licens](LICENSE) · [Kreditering](NOTICE) · [Tredjepartskode og kilder](docs/build/tredjepart.md)

Forslag, danske testeksempler og bidrag til fx en Windows-version er velkomne. Brug gerne fiktive data, når du opretter et issue eller et pull request. [Byg appen fra kilde](docs/build/build.md)

Hvis appen hjalp dig, vil jeg sætte pris på en **stjerne på GitHub**. [Giv projektet en stjerne](https://github.com/somejuandk/Juanonymizer)
