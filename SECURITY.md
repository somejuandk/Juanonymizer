# Sikkerhed i beta 0.2.1

Rapportér en mulig sårbarhed privat via GitHubs **Report a vulnerability**. Brug fiktive data, hvis du vil vise et eksempel. [Privat rapportering](https://github.com/somejuandk/Juanonymizer/security/advisories/new)

## Kontrollér din download

Den officielle udgivelseskanal er [somejuandk/Juanonymizer på GitHub Releases](https://github.com/somejuandk/Juanonymizer/releases). Den kontrollerede fil hedder `Juanonymizer-0.2.1-arm64-local.dmg`. Dens SHA-256 er:

```text
0ce4ecdd8967ec37df1dfc9d570ccc54ba986407237e859c15eba9e53841d4ef
```

Du kan beregne værdien med `shasum -a 256` efterfulgt af filens sti. En matchende værdi viser, at filens indhold svarer til det kontrollerede diskbillede. Appen er ad hoc-signeret og mangler både Developer ID og Apples notarbekræftelse.

## Hvad blev kontrolleret?

- Det skrivebeskyttede diskbillede bestod integritetskontrol. Appen bestod streng kontrol af den indlejrede signatur med `codesign --verify --deep --strict`.
- Fra diskbilledet bestod appen sin prøve for lokal scanning og gendannelse, 20 sammenligninger med tidligere modelresultater og syv prøver af danske felter.
- En kontrol af de 46 fastlåste Python-pakker med `pip-audit` den 3. december 2026 fandt **66 forskellige rådgivnings-id’er** fordelt på `torch 2.5.1` (20), `transformers 4.30.2` (29) og `filelock 4.1.0` (17). Flere fund vedrører indlæsning af fremmede modeller eller filhåndtering. Det er stadig uafklaret, om alle fund er uden betydning for appens brug. Kontrollen dækker de registrerede Python-pakker. Den certificerer hverken appen, selve Python-fortolkeren eller dens øvrige native biblioteker.

## Hvilke data behandler appen?

Mac-appen giver scanneren almindelig tekst via et lokalt procesrør. Motoren indlæser den medfølgende model fra en fast sti og kører med offlineindstillinger og en privat midlertidig cache. Brugerfladen understøtter hverken modelimport, modeltræning eller hentning af modeller fra et link i teksten.

Originalerne og koblingen til markørerne lever i appens hukommelse indtil **Ny samtale** eller afslutning. Det, du vælger at kopiere, kommer på Mac’ens udklipsholder. Tjek derfor hele forhåndsvisningen, også oplysninger som i kombination kan identificere nogen.
