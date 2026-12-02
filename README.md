# NyFil

NyFil er en liten macOS-app som legger til et **NyFil**-valg i høyreklikkmenyen i Finder.

<p align="center">
  <img src="Bilder/meny.png" alt="NyFil-menyen i Finder" width="520">
</p>

- **Ny fil**: opprett en tom Excel-arbeidsbok (.xlsx), et Word-dokument (.docx), en PowerPoint-presentasjon (.pptx) eller en tekstfil (.txt) i mappen du står i. Du kan også slå på Markdown (.md), CSV (.csv), RTF (.rtf), HTML (.html) og JSON (.json). Excel-filen kan du gi navn med en gang.
- **Endre navn …**: gi nytt navn til en fil eller mappe i en enkel dialog. Navnet er markert, Enter bekrefter og Esc avbryter. Filendelsen beholdes automatisk, så du skriver bare selve navnet.
- **Flytt til**: flytt markerte filer og mapper til en av de sist brukte mappene eller til en mappe du velger.
- **Kopier sti**: kopier den fulle stien til filer, mapper eller mappen du står i.

I NyFil-vinduet krysser du av for hvilke filtyper og handlinger som skal vises i menyen, så du bare har det du trenger.

Eksisterende filer blir aldri overskrevet. Ved flytting får filen et nummer hvis navnet er tatt, og ved navnebytte får du beskjed om å velge et annet navn.

Appen og menyene er på norsk bokmål. Den krever macOS 13 eller nyere.

## Last ned og installer

1. Last ned `NyFil-<versjon>.zip` fra [siste utgivelse](https://github.com/Johnsrud-P/NyFil/releases/latest) og pakk den ut.
2. Flytt `Nyfil.app` til **Programmer**.
3. Åpne appen. Fordi appen ikke er notarisert av Apple, stopper macOS den første gang:
   - Trykk **Ferdig** i advarselen.
   - Gå til **Systeminnstillinger → Personvern og sikkerhet**, bla ned og trykk **Åpne likevel** ved NyFil.
   - Åpne appen igjen og bekreft.
4. Trykk **Åpne innstillinger for Finder-utvidelser** i appen og slå på NyFil.

   <img src="Bilder/app.png" alt="NyFil-vinduet med avkrysninger for filtyper og handlinger" width="400">

5. Høyreklikk i en mappe i Finder og velg **NyFil**.

Appen virker på både Apple Silicon og Intel.

Alternativt kan du fjerne advarselen fra Terminal før du åpner appen:

```sh
xattr -dr com.apple.quarantine /Applications/Nyfil.app
```

## Bygg selv

Du trenger Xcode Command Line Tools og Python 3.

```sh
python3 -m venv .venv
.venv/bin/pip install python-docx openpyxl python-pptx
mkdir -p Bygg
bash Kildekode/build.sh "Bygg/test/Nyfil.app" "$PWD/.venv/bin/python"
```

Flytt `Nyfil.app` til Programmer og åpne den. Slå på utvidelsen under Systeminnstillinger → Generelt → Påloggingsobjekter og utvidelser → Finder.

Appen signeres lokalt (ad hoc) og er ikke notarisert av Apple.

## Tester

Testskriptene i `Testfiler/` sjekker filopprettelse, navnebytte og flytting. Se `NyFil.md` for detaljer om prosjektet.

## Lisens

MIT. Se [LICENSE](LICENSE).
