# Tredjepartskode i Juanonymizer 0.2.2 og 0.2.3

Juanonymizers egen kode og dokumentation udgives under Apache 2.0. Modellen, Python og de medfølgende biblioteker beholder hver deres licenser. Brug denne oversigt sammen med de originale licensfiler, hvis du vil distribuere appen videre. [Projektets licens](../../LICENSE) · [NOTICE](../../NOTICE)

## Den danske model

- **DaCy Small 0.2.0** af Kenneth Enevoldsen og DaCy-projektet. Modelpakken er udgivet under Apache 2.0. Juanonymizer bruger den oprindelige transformer og navnegenkendelse med uændrede vægte. Appens feltregler, markører og gendannelse ligger i projektets egen kode. [DaCy](https://github.com/centre-for-humanities-computing/DaCy) · [Den medfølgende modelrevision](https://huggingface.co/chcaa/da_dacy_small_trf/tree/17a2ed0d197543c3ce82f67daec4dcd43a48cfc0)
- **Nordic ELECTRA-Small** af Jón Friðrik Daðason er grundmodellen til DaCy Small. Den har licensen CC BY 4.0. [Grundmodellens modelkort](https://huggingface.co/jonfd/electra-small-nordic) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
- DaCys modelkort krediterer også UD Danish DDT, DaNE, DaCoref og DaNED. De er angivet som træningskilder under CC BY-SA 4.0 i pakkens metadata. Betaen medtager det originale modelkort og metadata. Projektets egne eksempler er fiktive. [Modelkortets kildeliste](https://huggingface.co/chcaa/da_dacy_small_trf/blob/17a2ed0d197543c3ce82f67daec4dcd43a48cfc0/README.md)

## Kilder til den pakkede software

I Finder kan du højreklikke på **Juanonymizer**, vælge **Vis indhold af pakke** og åbne `Contents/Resources`. Her ligger projektets `LICENSE` og `NOTICE`, CPythons licenser under `Licenses/Python/` og Python-pakkernes egne licensfiler og metadata under `Runtime/lib/python3.11/site-packages/`. macOS-binærerne er signeret som led i pakningen.

| Indhold | Kilde og licensmateriale |
|---|---|
| CPython 3.11.18 og biblioteker fra python-build-standalone | [CPython-kilde](https://github.com/python/cpython/tree/v3.11.18) · [Den præcise runtime-udgivelse](https://github.com/astral-sh/python-build-standalone/releases/tag/20261201) · [Byggeopskrifter og afhængigheder](https://github.com/astral-sh/python-build-standalone/tree/20261201) |
| De 46 versionsfastlåste Python-pakker | [Versionsliste](../../engine/requirements.lock). På PyPI findes udgiverens kilde, projektlinks og distributionsfiler under den pågældende version. Eksempler med medfølgende kildekode er [certifi](https://pypi.org/project/certifi/2026.11.20/#files) og [tqdm](https://pypi.org/project/tqdm/4.70.1/#files). |
| Hugging Face Tokenizers 0.13.3 | [Versionsbestemt kilde og Apache 2.0-licens](https://github.com/huggingface/tokenizers/tree/v0.13.3). En kopi af Apache 2.0 følger med appen. |
| PyTorch 2.15.0 | [Versionsbestemt kilde](https://github.com/pytorch/pytorch/tree/v2.15.0). I appen findes licenserne under `torch-2.15.0.dist-info/licenses/`, inklusive undermappen `third_party/`. |
| NumPy 1.26.4 og OpenBLAS | [NumPy-kilde](https://github.com/numpy/numpy/tree/v1.26.4) · [NumPys fastlåste OpenBLAS-byg](https://github.com/numpy/numpy/blob/v1.26.4/tools/openblas_support.py) · [OpenBLAS-kilde](https://github.com/OpenMathLib/OpenBLAS/tree/c2f4bdbb). Filen `numpy-1.26.4.dist-info/LICENSE.txt` indeholder også licenser for indlejrede biblioteker. |
| GNU-runtime i NumPys arm64-pakke | libgcc, libgfortran og libquadmath ligger som separate dynamiske biblioteker i `numpy/.dylibs/`. [GCC-kildetræ](https://github.com/isuruf/gcc/tree/gcc-11.3.0-2) · [Hent kildearkivet](https://github.com/isuruf/gcc/archive/refs/tags/gcc-11.3.0-2.tar.gz) · [Mac-værktøjskæden](https://github.com/isuruf/gcc/releases/tag/gcc-11.3.0-2) · [Byggeopskriften til arm64](https://github.com/MacPython/gfortran-install/blob/47bb0df1e6f766503f81e4fd3d5d2acadd887393/gfortran_utils.sh). Bibliotekernes licenser og undtagelser fremgår af NumPys licensfil og af kildearkivet. |

For at bygge Juanonymizer med andre versioner kan du forke projektet, tilpasse versionslisten og køre det lokale byggescript. Scriptet pakker og signerer din egen kopi. [Byg fra kilde](build.md)
