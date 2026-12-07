# Valg af lokal model til Juanonymizer

Flere lokale modeller blev afprøvet. Valget faldt på DaCy Small, fordi den er lille og hurtig, og fordi både model og kode kan deles under åbne licenser. Juanonymizer bruger modellens oprindelige vægte og supplerer navnegenkendelsen med danske feltregler. [Modelkort](https://huggingface.co/chcaa/da_dacy_small_trf) · [Licenser](../build/tredjepart.md)

## Lokal måling af DaCy Small

På en Apple Silicon-Mac med macOS 15.3.1 fyldte modelfilerne 113 MB uden Python og biblioteker. Fra en ny Python-proces tog import, modelindlæsning og første scanning tilsammen 3,05 sekunder. For tekster på 200–290 tegn var medianen 8,5 ms med modellen indlæst, og 95-percentilen var 10,5 ms. Målingen omfattede kun detektoren. Det højeste målte hukommelsesforbrug for processen var 664 MiB.

## Sådan kontrolleres modellen

De seks kalibreringseksempler viser, hvad der bør skjules eller bevares i forskellige opgaver. Den separate referencefil indeholder 20 fiktive tekster og DaCys forventede rå fund med start, slut, kategori og tekst. Appens `--check-scans` sammenholder disse fund før anvendelsen af de danske regler. Særskilte prøver kontrollerer derefter feltregler og forhåndsvisning. [Kalibrering](calibration.md) · [DaCy-reference](dacy-reference.json)
