# NyFil

NyFil er en lokal macOS-app med en Finder Sync-utvidelse. Høyreklikk i Finder og velg **NyFil**. Alle valg ligger samlet der. I en mappe kan du opprette Excel (.xlsx), Word (.docx), PowerPoint (.pptx) og tekst (.txt), som er på som standard, og Markdown (.md), CSV (.csv), RTF (.rtf), HTML (.html) og JSON (.json), som slås på i NyFil-vinduet. Vinduet har avkrysninger for hver filtype og for handlingene. Nederst i samme meny ligger **Endre navn …** (én markert fil eller mappe), **Flytt til** (markerte filer og mapper) og **Kopier sti**. NyFil åpner aldri Finder-vinduer etter opprettelse eller navnebytte. Appen og Finder-menyen bruker norsk bokmål. Visningsnavnet er «NyFil», men filnavn, kjørbare filer og ID-er heter fortsatt `Nyfil`.

## Prosjektfiler

- `Kildekode/FinderExtension.swift` bygger Finder-menyen og viser én felles navnedialog for nye Excel-filer og «Endre navn …». «Velg mappe …» åpner hovedappen med `nyfil://flytt?sti=…`, fordi en sandkasset Finder-utvidelse ikke får vise NSOpenPanel.
- `Kildekode/FileMove.swift` flytter filer og husker de fem sist brukte målmappene i `~/Library/Application Support/NyFil/nylige-mapper.json`, som både appen og utvidelsen bruker. Flytting skal aldri overskrive. Ved navnekollisjon får objektet et nummer.
- `Kildekode/FileCreation.swift` oppretter filer, og `FileRenamer` gir nytt navn til alle filer og mapper og beholder filendelsen. Ved opprettelse får duplikater et nummer. Navnebytte skal bevare filinnholdet og aldri overskrive en eksisterende fil.
- `Kildekode/Settings.swift` lagrer hva som vises i menyen i `~/Library/Application Support/NyFil/innstillinger.json`. Appen skriver og utvidelsen leser filen hver gang menyen bygges.
- `Kildekode/Nyfil.swift` viser status, avkrysninger for filtyper og handlinger, og åpner innstillingene for Finder-utvidelser. Når appen åpnes med en flytte-URL, viser den mappevelgeren, flytter og avslutter uten å vise vinduet.
- `Kildekode/build.sh` bygger appen og utvidelsen. `prepare.py` lager pakkemetadata og Office-maler. `Icon.swift` og `package_icon.py` lager appikonet.
- `Bygg/` brukes bare midlertidig under bygging. Ferdige `.app`-er må ikke bli liggende der: macOS registrerer Finder-utvidelsen i alle kopier den finner, og da vises NyFil flere ganger i menyen. Etter installering: lag ZIP i `Utgivelser/NyFil-<versjon>.zip`, kjør `pluginkit -r` på testbyggets `.appex`, avregistrer appen med `lsregister -u` og kast testbygget. `Utgivelser/` (ikke i git) har ZIP-filene for tilbakeføring. `Bilder/` har skjermbildene som README bruker. `Testfiler/` inneholder testskriptene `Check.swift`, `RenameCheck.swift` og `MoveCheck.swift`, pluss lokale testresultater som ikke ligger i git.

## Nåværende oppførsel

Versjon 1.4 er installert i `/Applications/Nyfil.app`. Brukeren har bekreftet at Excel-dialogen fungerer i Finder. Dialogen åpnes etter opprettelse og markerer navnet. Enter bekrefter navnet. Esc beholder standardnavnet. Word- og tekstfiler opprettes direkte. App-ID-en er `no.nyfil.mac` og utvidelsens ID er `no.nyfil.mac.finder`.

## Bygg og verifisering

Bygget trenger Xcode Command Line Tools og Python med pakkene `python-docx`, `openpyxl` og `python-pptx`. Prosjektet har et eget miljø i `.venv/` (`python3 -m venv .venv && .venv/bin/pip install python-docx openpyxl python-pptx`). Skriptet bygger universelt (arm64 og x86_64) med macOS 13 som minsteversjon. Det signerer utvidelsen og appen lokalt og kontrollerer signaturene.

Fra prosjektroten, bruk en Python-tolk som har begge pakkene. Sett `NYFIL_PYTHON` til full sti hvis `python3` ikke har dem. Bygg i en ny mappe slik at eksisterende bygg kan brukes til sammenligning og tilbakeføring. `build.sh` legger kompilatormellomlageret i `.cache/ModuleCache` mens bygget kjører og sletter det etterpå (rundt 500 MB spart, hvert bygg tar rundt 40 sekunder). Sett `NYFIL_BEHOLD_MELLOMLAGER=1` for å beholde det ved mange bygg på rad. Testskript som kompileres separat, bør bruke samme mappe og slette den etterpå.

```sh
mkdir -p Bygg
nyfil_build_dir="$(mktemp -d "$PWD/Bygg/test.XXXXXX")"
bash Kildekode/build.sh "$nyfil_build_dir/Nyfil.app" "${NYFIL_PYTHON:-$PWD/.venv/bin/python}"
codesign --verify --deep --strict "$nyfil_build_dir/Nyfil.app"
```

Når Finder-menyen eller filopprettelsen endres, sjekk i Finder at filtypene opprettes og at avkrysningene i NyFil-vinduet styrer menyen, at navnebytte og avbrudd fungerer for Excel, og at «Flytt til» og «Kopier sti» fungerer. Finder-utvidelsen kan lastes på nytt ved å slå den av og på i Systeminnstillinger.
