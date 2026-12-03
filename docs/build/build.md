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

Bygningen foretager en lokal scanning før komprimering. Udgivelsesforløbet indsender DMG’en til Apple, hæfter notariseringsbilletten på og validerer billetten. Udgivelsesforløbet skal afprøves med udgiverens identitet. Vedhæft den færdige DMG til den tilsvarende version i GitHub Releases. Markér ad hoc-signerede prøveudgaver som **Pre-release**. Til almindelige udgivelser bruger projektet Developer ID og notarbekræftelse med fortsat download direkte fra GitHub. [Apple om distribution med Developer ID](https://developer.apple.com/developer-id/)

## Kontrol

Appens installationskontrol bruger samme lokale proces og model som knappen **Scan tekst**. Efter montering af diskbilledet kan udviklere køre:

```sh
app="/Volumes/Juanonymizer/Juanonymizer.app"
"$app/Contents/MacOS/Juanonymizer" --check-installation
HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 "$app/Contents/Resources/Runtime/bin/python3.10" -I -B scripts/verify-scans.py
```

Den sidste kontrol sammenholder de rå DaCy-markeringer med de 20 gemte kørsler og tester de syv feltkontroller separat. Det måler reproducerbarhed af den testede motor. Nye tekster og hele brugerrejsen kræver særskilt evaluering.
