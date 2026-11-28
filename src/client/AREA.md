# Area client — l'app Flutter

App per ascoltare offline musica scaricata da YouTube: libreria, playlist, player. Gira su
Windows (banco di prova), Android e iPhone. Tutto si lancia da questa cartella.

## Cosa possiede
- `lib/`, `packages/`, `test/`: il codice e i test dell'app (struttura sotto).
- `android/`, `ios/`, `windows/`: progetti delle piattaforme. Template di Flutter, nostri solo
  `AndroidManifest.xml` e `ios/Runner/Info.plist` (permessi, audio in background).
- `assets/fonts/`: Inter, **di terzi** (licenza OFL in `assets/fonts/OFL.txt`), usato com'è.
- `pubspec.yaml` / `pubspec.lock`: le dipendenze, uniche per tutta l'area.

## Struttura: foglie, slice, shell
`test/architecture_test.dart` controlla queste regole sugli import veri, con controprove.
- **Foglie** (`packages/<nome>/`, pacchetti del workspace pub, superficie in `lib/<nome>.dart`,
  il resto in `lib/src/`). Non importano mai l'app; tra loro solo ciò che dichiarano nel pubspec.
  - `scoped`: un valore per tipo a disposizione di un sottoalbero (`Scoped<T>`), come la shell
    fornisce i servizi alle schermate.
  - `design`: tema chiaro e scuro, misure, widget visivi senza dati. → `scoped` (il tondo del tema).
  - `music_library`: brani, playlist, file su disco, il contratto `AudioDownloader` e
    `DownloadManager` (l'arrivo dei download nella libreria).
  - `playback`: la coda di riproduzione. → `music_library`.
  - `library_ui`: copertine, righe dei brani, menu e fogli sulla libreria.
    → `scoped`, `design`, `music_library`, `playback`.
  - `downloaders`: yt-dlp sul PC, il server dei download, il parser dei link, la scelta per
    piattaforma. → `music_library`.
- **Slice** (`lib/features/<nome>/`): `home`, `search`, `add`, `library`, `playlists`, `player`.
  Usano le foglie; un'altra slice solo con l'arco dichiarato nel test (`home → playlists`,
  `playlists → player`); mai la shell.
- **Shell** (`lib/main.dart`, `lib/shell.dart`): crea i servizi, li fornisce con `Scoped`,
  possiede le tab e passa alle slice dove portano le loro scorciatoie.

**Foglie senza test (debito):** `scoped`, `design`, `playback`, `library_ui`. Oggi le copre solo
l'uso nell'app.

## Superficie pubblica
Nessun codice esportato: l'area produce l'app (`flutter build windows|apk|ios`). La CI iOS
(`.github/workflows/ios.yml`) la costruisce da qui e pubblica `Music-iOS-unsigned`.

## Dipendenze e perché
- `just_audio` (+ `_background`, `_windows`): riproduzione e controlli di sistema.
- `path_provider`: dove sta la libreria sul dispositivo.
- Il **server dei download** (area `server`, repository privato) solo a runtime, via HTTP, con
  il contratto di rfc/002: nessun import, nessun percorso. Nei test c'è un finto
  (`packages/downloaders/test/remote_downloader_test.dart`).
- Su Windows `yt-dlp` installato sul PC, cercato nel PATH.

## Controlli
```check
flutter pub get --enforce-lockfile
flutter analyze
flutter test
cd packages/music_library && flutter test
cd packages/downloaders && flutter test
```
