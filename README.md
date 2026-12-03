# Juanonymizer

**Skjul personoplysninger, før du sender dansk tekst til ChatGPT eller en anden AI-chat. Sæt dem tilbage i svaret på din Mac.**

Har du en mail, du gerne vil have hjælp til at besvare? Juanonymizer kan erstatte kundens navn, telefonnummer og mailadresse med markører som `[PERSON_…]`. Du kan stadig bede om et venligt svar med en frist på fredag. Når du får svaret tilbage, kan appen sætte kundens oplysninger ind igen.

**[Se betaudgivelser til Mac](https://github.com/somejuandk/Juanonymizer/releases)** · [Sådan installerer du](#installation) · [Hjælp fra en agent](#installation-med-en-agent)

<img src="docs/images/beskyt-tekst.png" width="590" alt="En fiktiv mail før og efter scanning. Navne, telefon og mailadresse er skjult, mens fredag kl. 12 stadig er synlig.">

*Den indbyggede eksempelmail. Skærmbilledet er fra 0.2.0. I 0.2.1 har teksten, der kopieres, fået sin egen ramme.*

## Prøv med en mail

1. **Beskyt.** Indsæt mailen i Juanonymizer, og vælg **Scan tekst**. Se efter personoplysninger i forhåndsvisningen. Appen kan fx overse et navn i et profillink. Hvis noget slipper igennem, kan du fjerne det i originalfeltet og scanne igen.
2. **Brug din chat.** Klik på **Kopiér beskyttet tekst**, og indsæt den i din AI-chat. Bed fx om et kort svar, og bed chatten bevare markørerne.
3. **Gendan.** Kopiér chattens svar. Vælg **Gendan svar** i Juanonymizer, indsæt svaret, og klik på **Gendan oplysninger**. Gennemlæs svaret, før du kopierer det til din mail.

Appen scanner op til 4.000 tegn ad gangen. Du vælger selv, hvad du indsætter og kopierer. Din normale ⌘V fungerer som altid.

### Hvor bliver oplysningerne af?

Scanning og gendannelse kører lokalt, også offline. Appen holder forbindelsen mellem hver markør og dens original i hukommelsen. Hold appen åben, indtil du har gendannet svaret. **Ny samtale** og afslutning af appen sletter forbindelsen. En ændret eller ukendt markør bliver stående. Når du kopierer det gendannede svar, indeholder udklipsholderen igen personoplysninger.

Det kaldes *pseudonymisering*. Teksten kan stadig identificere en person gennem sammenhængen, fx hvis den beskriver den eneste nattevagt på en bestemt afdeling. Du vælger, hvad der er nødvendigt at dele.

## Installation

**Bygget til** Apple Silicon (M1 eller nyere) med macOS 15 eller nyere. **Afprøvet på** én 14″ MacBook Pro med M4 (2024, Mac16,1) og macOS 15.3.1. Andre Apple Silicon-modeller er endnu ikke afprøvet. Der findes i øjeblikket kun en macOS-arm64-udgave.

1. Åbn **Releases** ovenfor. Vælg betaen, og hent filen med endelsen **.dmg** under **Assets**. Model og runtime følger med.
2. Åbn filen, træk **Juanonymizer** over på **Programmer**, og åbn appen derfra.
3. Prøv den fiktive mail, der allerede står i vinduet. Du behøver hverken en konto, en API-nøgle eller Python.

**Ved første åbning.** Beta 0.2.1 er lokalt signeret og mangler Apples notarbekræftelse. Hvis macOS siger, at udvikleren ikke kan bekræftes, og du har hentet betaen fra dette repo og stoler på den, kan du efter første åbningsforsøg vælge **Systemindstillinger → Anonymitet & sikkerhed → Åbn alligevel**. Hvis macOS melder om skadelig software eller en beskadiget app, skal du afbryde installationen. På en arbejds-Mac kan din it-afdeling styre adgangen. [Apples vejledning](https://support.apple.com/da-dk/102445)

**Om betaens sikkerhed.** Tre medfølgende Python-biblioteker har kendte sikkerhedsadvarsler. Appen bruger en fast model og tager almindelig tekst som input. Betydningen af alle fund for netop denne app er endnu ikke afklaret. [Sikkerhedstjek og filens SHA-256](SECURITY.md)

### Installation med en agent

Du kan give en agent med lokal adgang til din Mac følgende besked:

> Hjælp mig med at installere Juanonymizer fra https://github.com/somejuandk/Juanonymizer. Tjek min chip og macOS-version, og læs README og SECURITY.md. Find den officielle 0.2.1-beta under Releases. Hvis DMG’en er udgivet, så hent den, sammenlign dens SHA-256 med den i SECURITY.md og installér den i Programmer. Lad mig selv godkende en eventuel macOS-advarsel. Slut med at vise mig, hvordan jeg beskytter og gendanner den fiktive eksempelmail.

## Hvorfor DaCy Small?

DaCy Small er en dansk sprogmodel fra Center for Humanities Computing ved Aarhus Universitet. Juanonymizer bruger modellens navnegenkendelse til at foreslå personer, organisationer og steder. Danske mønstre supplerer modellen for bl.a. CPR, mail, telefon, bankoplysninger og koder til nøglebokse. [Modellens beskrivelse og træningsdata](https://huggingface.co/chcaa/da_dacy_small_trf)

Vi sammenlignede DaCy Small med DeTars på **20 fiktive danske hverdagstekster**. Én person vurderede resultaterne blindt efter seks separate kalibreringseksempler. Begge modeller fik samme efterbehandling. Betaens ekstra danske regler kom først bagefter.

| Måling | DaCy Small 0.2.0 | DeTars 3.1 |
|---|---:|---:|
| Entydigt foretrukket, også når rettelser var nødvendige | 6 af 20 | 12 af 20 |
| Godkendt som vist, inklusive delt godkendelse | 6 af 20 | 3 af 20 |
| Modelfiler på disk, uden runtime | 113 MB | 866 MB |
| Første detektion fra processtart | 3,05 s | 2,48 s |
| Median med modellen indlæst | 8,5 ms | 158,2 ms |

DeTars fangede flere følsomme numre. I 12 af de 20 runder krævede begge svar rettelser. Vi valgte DaCy til open source-udgaven, fordi vi kan distribuere den afprøvede motor og model sammen med appen, og fordi modellen fylder mindre. Vi kunne ikke fastslå en tilsvarende distributionsret for DeTars’ afprøvede desktopmotor. Tiderne gælder modelkørsler på tekster på 200–290 tegn. Betaen starter en ny proces ved hver scanning. [Alle eksempler og målinger](docs/model-selection/results.md) · [Licenser og endeligt motorvalg](docs/build/runtime-licences.md)

### Hent modellen separat

Til almindelig brug følger modellen med appen. Til egne forsøg kan du hente præcis den `.whl`-fil, som betaen bruger. Det er en Python-modelpakke på ca. 101 MB. [Hent DaCy Small 0.2.0 fra Hugging Face](https://huggingface.co/chcaa/da_dacy_small_trf/resolve/17a2ed0d197543c3ce82f67daec4dcd43a48cfc0/da_dacy_small_trf-any-py3-none-any.whl) · [Fastlåste Python-versioner](engine/requirements.lock) · [Byg og test lokalt](docs/build/build.md)

## Bidrag og andre platforme

Har du prøvet appen på en anden Mac? Opret gerne et issue med chip, macOS-version og resultatet af den fiktive prøve. Brug også fiktive eksempler, når du foreslår en ny dansk regel. Sikkerhedsproblemer kan rapporteres privat. [Rapportér et sikkerhedsproblem](https://github.com/somejuandk/Juanonymizer/security/advisories/new)

Bidrag til en Windows- eller Linux-version er velkomne. Du kan starte en diskussion i et issue, sende et pull request eller forke projektet til egne behov. Mac-brugerfladen ligger i `app/`, og den danske scanner i `engine/`. Projektets kode er udgivet under Apache 2.0. [Licens](LICENSE) · [Kreditering af model og biblioteker](NOTICE)
