# Byg Juanonymizer fra kilde

På en Apple Silicon-Mac med Command Line Tools, macOS 15+ og uv køres:

```sh
./scripts/build.sh
```

Bygningen henter de fastlåste afhængigheder, verificerer SHA-256 for model og CPython-arkiv, bygger Swift-appen, signerer de indlejrede binære filer og scanner en fiktiv dansk tekst via appens normale motor. Resultatet ligger i `dist/`. Bygningen bruger et nyt mellemområde i `.build/` pr. forsøg. Slutbrugeren behøver kun diskbilledet. Pythonpakkerne er versionsfastlåst i `engine/requirements.lock`. Under udgivelse bør versioner og understøttelsesperioder gennemgås igen, særligt den ældre CPython/spaCy-kombination til den valgte model.

Et distributionsbyg køres med en gyldig Developer ID Application-identitet i nøgleringen og en konfigureret notarytool-profil:

```sh
DEVELOPER_ID_APPLICATION='Developer ID Application: …' NOTARY_PROFILE='…' ./scripts/build.sh
```

Bygningen foretager en lokal scanning før komprimering. Udgivelsesforløbet indsender DMG’en til Apple, hæfter notariseringsbilletten på og validerer billetten. Udgivelsesforløbet skal afprøves med udgiverens identitet. Vedhæft den færdige DMG til den tilsvarende version i GitHub Releases. Vælg **Latest** for den godkendte 0.3.0-udgivelse. Angiv, hvilken signering det faktiske diskbillede har. [Apple om distribution med Developer ID](https://developer.apple.com/developer-id/)

## Kontrol

Appens installationskontrol bruger samme lokale proces og model som knappen **Scan tekst**. Kontrollér det færdige diskbillede med `hdiutil verify` efterfulgt af filens sti. Montér det skrivebeskyttet, og kør kontrollerne på appen derfra:

```sh
app="/Volumes/Juanonymizer/Juanonymizer.app"
codesign --verify --deep --strict "$app"
"$app/Contents/MacOS/Juanonymizer" --check-installation
"$app/Contents/MacOS/Juanonymizer" --check-scans
"$app/Contents/MacOS/Juanonymizer" --check-cli
python3 scripts/verify-privacy.py "$app"
```

Scanningskontrollen sammenholder DaCys rå fund med 20 referenceeksempler og kontrollerer de danske regler og den præcise forhåndsvisning. Kommandolinjeprøven bruger sin egen fiktive samtale. Privatlivsprøven kontrollerer signaturrettighederne og søger efter prøvetekst på disken efter normal afslutning.

For at prøve **Skjul og husk** kan du scanne det indbyggede supportnotat og vælge *den eneste nattevagt* i forhåndsvisningen. Klik på **Skjul og husk**, og brug `[SKJULT_1]` i et svar under **Gendan svar**. Klik på **Gendan oplysninger** for at sætte den oprindelige formulering tilbage.
