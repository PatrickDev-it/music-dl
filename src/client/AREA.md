# Area client — l'app Flutter

App per ascoltare offline musica scaricata da YouTube: libreria, playlist, player. Gira su
Windows (banco di prova), Android e iPhone. Tutto si lancia da questa cartella.

## Cosa possiede
- `lib/`, `test/`: il codice e i test dell'app (struttura sotto).
- `android/`, `ios/`, `windows/`: progetti delle piattaforme. Template di Flutter, nostri solo
  `AndroidManifest.xml` e `ios/Runner/Info.plist` (permessi, audio in background).
- `assets/fonts/`: Inter, **di terzi** (licenza OFL in `assets/fonts/OFL.txt`), usato com'è.
- `pubspec.yaml` / `pubspec.lock`: le dipendenze, uniche per tutta l'area.

## Superficie pubblica
Nessun codice esportato: l'area produce l'app (`flutter build windows|apk|ios`). La CI iOS
(`.github/workflows/ios.yml`) la costruisce da qui e pubblica `Music-iOS-unsigned`.

## Dipendenze e perché
- `just_audio` (+ `_background`, `_windows`): riproduzione e controlli di sistema.
- `path_provider`: dove sta la libreria sul dispositivo.
- Il **server dei download** (area `server`, repository privato) solo a runtime, via HTTP, con
  il contratto di rfc/002: nessun import, nessun percorso. Nei test c'è un finto
  (`test/remote_downloader_test.dart`).
- Su Windows `yt-dlp` installato sul PC, cercato nel PATH.

## Controlli
```check
flutter pub get --enforce-lockfile
flutter analyze
flutter test
```
