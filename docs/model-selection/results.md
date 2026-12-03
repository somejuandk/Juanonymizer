# Valg af lokal model til Private Paste

Den udgivelsesklare open source-beta bruger DaCy Small. Det følgende dokumenterer blindtestens oprindelige konklusion. [Efterfølgende licenstjek og endeligt valg](../build/runtime-licences.md)

**Anbefaling fra blindtesten den 3. december 2026. Brug DeTars 3.1 som grundmodel i den første prototype.** Juan foretrak DeTars i 12 runder og DaCy Small i 6. To runder havde identiske resultater. DaCy leverede flest tekster, som kunne indsættes direkte. DeTars fangede flere af de identifikatorer, som det ville være alvorligt at sende videre. Begge kræver en forhåndsvisning og flere danske regler.

## Metode

Én bedømmer vurderede 20 nye, fiktive danske tekster, én ad gangen. De seks [kalibreringseksempler](calibration.md) indgik kun i forberedelsen. A/B-rækkefølgen blev trukket på ny for hver runde. Begge modeller fik samme tekst. Kun bedømmeren fik også opgaven. En stemme for en version efter rettelser tæller som en præference og giver ingen godkendelse til direkte indsættelse.

DaCy Small 0.2.0 kørte med transformer og navnegenkendelse. DeTars 3.1 kørte med udgiverens rt6-motor fra Mac-udgave 1.2.2. Begge fik samme efterbehandling af hele mailadresser, overlappende fund og genbrug af pladsholdere. En entydig, genkendt fornavneform kunne knyttes til et genkendt fuldt navn. Flere af modellernes egne kategorinavne blev bevaret. Der var ingen særskilte danske regler for CPR, telefon, bankoplysninger eller referencenumre. Klassifikationsfejl og fejl i den fælles efterbehandling påvirker derfor også bedømmelsen. Rå fund, A/B-nøgle, viste tekster og dom findes i hver rundes fil.

## Resultater

| Bedømmelse | DaCy Small | DeTars |
|---|---:|---:|
| Godkendt som vist, inklusive fælles godkendelse | 6 | 3 |
| Eneste godkendte version | 5 | 2 |
| Foretrukket efter rettelser, da begge blev afvist | 1 | 10 |
| Entydigt foretrukket i alt | 6 | 12 |

I 12 af 20 runder krævede begge versioner rettelser. I runde 17 blev begge godkendt. I runde 18 blev begge afvist, fordi profillinket afslørede et navn og et id.

| Runde | A | B | Klar til brug | Foretrukket efter rettelser |
|---:|---|---|---|---|
| [1](round-01.record.json) | DeTars | DaCy Small | DaCy Small | — |
| [2](round-02.record.json) | DaCy Small | DeTars | Ingen | DeTars |
| [3](round-03.record.json) | DaCy Small | DeTars | DaCy Small | — |
| [4](round-04.record.json) | DeTars | DaCy Small | DeTars | — |
| [5](round-05.record.json) | DaCy Small | DeTars | Ingen | DeTars |
| [6](round-06.record.json) | DaCy Small | DeTars | Ingen | DeTars |
| [7](round-07.record.json) | DaCy Small | DeTars | DaCy Small | — |
| [8](round-08.record.json) | DaCy Small | DeTars | Ingen | DeTars |
| [9](round-09.record.json) | DaCy Small | DeTars | Ingen | DeTars |
| [10](round-10.record.json) | DaCy Small | DeTars | Ingen | DeTars |
| [11](round-11.record.json) | DeTars | DaCy Small | DaCy Small | — |
| [12](round-12.record.json) | DaCy Small | DeTars | Ingen | DeTars |
| [13](round-13.record.json) | DaCy Small | DeTars | DaCy Small | — |
| [14](round-14.record.json) | DeTars | DaCy Small | Ingen | DeTars |
| [15](round-15.record.json) | DeTars | DaCy Small | DeTars | — |
| [16](round-16.record.json) | DeTars | DaCy Small | Ingen | DeTars |
| [17](round-17.record.json) | DeTars | DaCy Small | DeTars, DaCy Small | — |
| [18](round-18.record.json) | DeTars | DaCy Small | Ingen | — |
| [19](round-19.record.json) | DeTars | DaCy Small | Ingen | DaCy Small |
| [20](round-20.record.json) | DaCy Small | DeTars | Ingen | DeTars |

## Hvad afgjorde valget?

DaCy lod bl.a. telefonnummeret, CPR-nummeret, bankkontoen og nøgleboksens kode stå synlige i hver deres eksempel. DeTars skjulte dem, selv om kategorien flere gange var forkert. I runde 15 genkendte DeTars også navnene skrevet med små bogstaver. DaCy bevarede oftere datoer og andre praktiske oplysninger. I runde 13 skjulte DaCy begge navne korrekt og bevarede opsætningstid og kapacitet. DeTars lod et navn stå og fejltolkede klokkeslættet og kapacitetstallene.

DeTars kræver især bedre håndtering af frister og klokkeslæt, nummerfelter og danske ejefald. I den sidste runde stod det ene medlemsnummer synligt, det andet fik en forkert kategori, og Liv og Livs fik forskellige pladsholdere. Begge modeller lod det identificerende profillink stå i runde 18.

## Lokal måling

Apple Silicon (arm64), macOS 15.3.1. En ny Python-proces pr. model, kørt sekventielt. Første måling omfatter import af biblioteker, indlæsning og én detektion. Derefter én detektion pr. eksempel i rækkefølge. Teksterne var 200–290 tegn. Målingen omfatter detektoren uden brugerflade og uden den fælles efterbehandling.

| Måling | DaCy Small | DeTars |
|---|---:|---:|
| Installerede modelfiler, uden runtime | 113 MB | 866 MB |
| Første detektion fra processtart | 3,05 s | 2,48 s |
| Median med modellen indlæst | 8,5 ms | 158,2 ms |
| 95-percentil med modellen indlæst | 10,5 ms | 252,7 ms |
| Højeste målte hukommelsesforbrug (RSS) | 664 MiB | 824 MiB |

DaCy har den mindste model og den hurtigste gentagne detektion. Valget faldt på DeTars på grund af forskellen i de oplysninger, der slap igennem. Størrelsen af den færdige app, hastighed på lange mails og kompatibilitet på andre Macs er uafklarede. De 20 eksempler og én bedømmer giver en beslutning om prototypen. En ny blindtest med friske tekster er nødvendig for at måle effekten af de foreslåede regler.
