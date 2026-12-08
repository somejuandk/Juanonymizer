# Sikkerhed i Juanonymizer 0.3.1

Rapportér en mulig sårbarhed privat via GitHubs **Report a vulnerability**. Brug fiktive data, hvis du vil vise et eksempel. [Privat rapportering](https://github.com/somejuandk/Juanonymizer/security/advisories/new)

## Kontrollér din download

| DMG til Apple Silicon | Værdi |
|---|---|
| Filnavn | `Juanonymizer-0.3.1-arm64-local.dmg` |
| Filstørrelse i bytes | 387884199 |
| SHA-256 | `4e76eb76f0610333a66c504658e16d2a6f5f7b51e464744a6b4b62dbf1634d91` |

Hent appen fra projektets GitHub Releases. Du kan beregne filens SHA-256 med `shasum -a 256` efterfulgt af filens sti. Diskbilledet er kontrolleret med `hdiutil verify`, og appen i det bestod signaturkontrollen samt installations-, scannings-, CLI- og privatlivsprøven. [Officielle udgivelser](https://github.com/somejuandk/Juanonymizer/releases)

## Hvad er afprøvet?

På Apple Silicon bestod `--check-installation`, `--check-scans`, `--check-cli` og `scripts/verify-privacy.py` i den signerede app før den afsluttende dokumentations- og eksempelopdatering. En manuel CLI-rundtur fra beskyttelse til gendannelse bestod også. Prøverne skal gentages fra den endelige DMG. [Kommandoer til kontrol](docs/build/build.md#kontrol)

**Lokal scanning og netværk.** Appen sender teksten til den medfølgende Python-proces gennem et lokalt rør. Motoren indlæser den faste DaCy-model med offlineindstillinger og en privat midlertidig cache. Signaturkontrollen bekræftede App Sandbox uden rettigheder til indgående eller udgående netværk for appen, CLI-hjælperen og Python. Et forbindelsesforsøg til TCP-loopback fra scanneren blev afvist med en rettighedsfejl. Referenceprøven sammenholder DaCys egne fund på 20 fiktive tekster. Feltprøver kontrollerer bl.a. hele adresser, CPR-numre og bevarelse af frister og beløb.

**Kommandolinje.** Hjælperen arver klientens sandkasse og arbejdsmappe. Før den opretter låsefil og Unix-socket, kontrollerer den mappens ejer og rettigheder. Mappen har rettighederne 0700. Klient og server kontrollerer modpartens effektive bruger-id med `getpeereid`. Processer under samme brugerkonto kan bruge CLI-samtalen. Appvinduet har sin egen samtale. CLI’en modtager tekst via stdin og har ingen rettighed til brugervalgte filer.

CLI-prøverne kontrollerede omdirigeret stdin, fejl og exitkoder, deling og nulstilling af pladsholdere, ukendte pladsholdere og gendannelse af navneformer. De kontrollerede også socketrettighederne og afvisning af en arbejdsmappe med gruppeadgang. Modellen frigives efter to minutter uden scanning, mens koblingerne bevares i op til 60 minutter uden brug. Med korte prøvefrister blev modellen frigivet, et svar gendannet og modellen indlæst igen med de samme koblinger. Både `stop` og samtalens udløb efterlod kun en tom låsefil i prøvemappen. Adgangsforsøg fra en anden macOS-brugerkonto er ikke afprøvet.

**Udklipsholder.** I en separat lokal udklipsholder blev både beskyttet tekst og gendannet svar kontrolleret. Appens kopiknapper anvender `org.nspasteboard.ConcealedType` og `currentHostOnly`. Udklipsmanagere vælger selv, om de respekterer fortrolighedsmærket. En CLI-bruger, som sender tekst til `pbcopy`, får ikke dette mærke. [Apple om currentHostOnly](https://developer.apple.com/documentation/appkit/nspasteboard/contentsoptions/currenthostonly) · [Konventionen for fortrolige udklip](https://nspasteboard.org/)

**Disk og logfiler.** Koblingerne findes i proceshukommelsen. Appen lukker motoren og rydder dens cache ved normal afslutning. Efter prøverne søgte en separat proces efter appens og CLI’ens fiktive prøveadresser i nyligt ændrede, læsbare filer i containeren, brugerens logmapper og Application Support. Ingen af adresserne blev fundet. macOS begrænsede adgangen til dele af Application Support. Brugerens egne omdirigeringer og shellhistorik ligger uden for appens kontrol.

## Kendte begrænsninger

- Ydelsen på en Mac med 8 GB hukommelse er ikke afprøvet. Målingerne på lange tekster blev kørt på en M4 med 16 GB.
- Universal Clipboard mellem to enheder er ikke afprøvet.
- Disktesten dækker normal afslutning. Nedbrud, tvungent processtop og swap er ikke afprøvet.

## Afhængigheder

De fastlåste pakker omfatter PyTorch 2.15.0, filelock 4.3.2 og `transformers==4.30.2`. Den dokumenterede gennemgang af disse versioner fandt 29 forskellige varsler for Transformers. Gennemgangen fandt ingen vej fra brugerens tekst til de berørte funktioner med appens faste model og tokenizer. Nye varsler eller ændringer i modellen, indlæsningen eller afhængighederne kræver en ny vurdering. [Versionsliste](engine/requirements.lock) · [Tredjepartskode](docs/build/tredjepart.md)
