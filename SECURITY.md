# Sikkerhed i Mac-betaen

Rapportér en mulig sårbarhed privat via GitHubs **Report a vulnerability**. Brug fiktive data, hvis du vil vise et eksempel. [Privat rapportering](https://github.com/somejuandk/Juanonymizer/security/advisories/new)

## Beta 0.2.3

Den testede fil hedder `Juanonymizer-0.2.3-arm64-local.dmg`. Dens SHA-256 er

```text
8d0f73b4d98149f8b466e9ca13a08bc7471f52d9c619317934b3d19721cefe98
```

Diskbilledet bestod integritetskontrol og appen bestod streng signaturkontrol. Fra diskbilledet testede vi lokal scanning og gendannelse med netværket blokeret. Alle 20 modelprøver, syv feltprøver og ni prøver af den præcise forhåndsvisning bestod. Vi prøvede også **Skjul og husk** i appen og gendannede den manuelt skjulte tekst i et omskrevet svar.

Betaen bruger samme model og fastlåste Python-pakker som 0.2.2. Vurderingen af afhængighederne nedenfor stammer fra gennemgangen af 0.2.2. Appen er ad hoc-signeret og mangler Apples notarbekræftelse.

## Beta 0.2.2

De 66 varsler fra 0.2.1 er gennemgået mod appens tekstfelt og den pakkede model. DaCy kaldte faktisk `torch.load` ved hver modelstart. 0.2.1 brugte almindelig pickle til de indbyggede vægte. Vi fandt ingen vej fra den indsatte tekst til valg af model, filsti eller checkpoint. 0.2.2 bruger PyTorch 2.15.0, og et kaldspor fra DMG’en bekræftede, at den begrænsede vægtindlæser behandler det samme checkpoint. Filelock er opdateret til 4.3.2 og Python til 3.11.18.

Et nyt opslag for de fastlåste Python-pakker gav 29 forskellige varsler, alle for `transformers 4.30.2`. Vi fandt ingen vej fra brugerens tekst til de berørte funktioner. Den pakkede DaCy-model bruger ELECTRA på CPU med en fast tokenizer. AutoConfig læser en lokal konfiguration, som mangler feltet `configuration_files`. Appen understøtter hverken træning, billeder, valg af andre modeller eller eksport af tokenizere. Vurderingen skal gentages, hvis de funktioner eller den medfølgende model ændres.

Fra det skrivebeskyttede diskbillede bestod kandidaten signaturkontrol, kontrol af pakkeversioner og de samme scanninger, gendannelser, 20 modelprøver og syv feltprøver med netværket blokeret. Den oprindelige 0.2.1-fil ligger fortsat i kladde. Den distribuerede 0.2.2-DMG er ad hoc-signeret og har SHA-256 `57c9ba1226efc686e171c33381e0daaa859c24f730bd8f7917134e58cddb9b05`.

## Den oprindelige kladde 0.2.1

Den officielle udgivelseskanal er [somejuandk/Juanonymizer på GitHub Releases](https://github.com/somejuandk/Juanonymizer/releases). Den kontrollerede fil hedder `Juanonymizer-0.2.1-arm64-local.dmg`. Dens SHA-256 er:

```text
0ce4ecdd8967ec37df1dfc9d570ccc54ba986407237e859c15eba9e53841d4ef
```

Du kan beregne værdien med `shasum -a 256` efterfulgt af filens sti. En matchende værdi viser, at filens indhold svarer til det kontrollerede diskbillede. Appen er ad hoc-signeret og mangler både Developer ID og Apples notarbekræftelse.

## Hvad blev kontrolleret?

- Det skrivebeskyttede diskbillede bestod integritetskontrol. Appen bestod streng kontrol af den indlejrede signatur med `codesign --verify --deep --strict`.
- Fra diskbilledet bestod appen sin prøve for lokal scanning og gendannelse, 20 sammenligninger med tidligere modelresultater og syv prøver af danske felter.
- En kontrol af de 46 fastlåste Python-pakker med `pip-audit` den 3. december 2026 fandt **66 forskellige rådgivnings-id’er** fordelt på `torch 2.5.1` (20), `transformers 4.30.2` (29) og `filelock 4.1.0` (17). Kontrollen dækker de registrerede Python-pakker. Den efterfølgende gennemgang af deres betydning for tekstfeltet er beskrevet ovenfor.

## Hvilke data behandler appen?

Mac-appen giver scanneren almindelig tekst via et lokalt procesrør. Motoren indlæser den medfølgende model fra en fast sti og kører med offlineindstillinger og en privat midlertidig cache. Brugerfladen understøtter hverken modelimport, modeltræning eller hentning af modeller fra et link i teksten.

Originalerne og koblingen til markørerne lever i appens hukommelse indtil **Ny samtale** eller afslutning. Det, du vælger at kopiere, kommer på Mac’ens udklipsholder. Tjek derfor hele forhåndsvisningen, også oplysninger som i kombination kan identificere nogen.
