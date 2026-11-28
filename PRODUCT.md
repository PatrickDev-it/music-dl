# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

La skill chiede un solo valore: qui "adaptive" indica un'app per iOS e Android che gira anche su Windows. Per decisione dell'utente l'aspetto è **identico** su iOS e Android; si adattano per sistema solo i comportamenti nativi (aree sicure, gesto indietro, tema di sistema).

## Stack

Flutter 3.47 / Dart 3.13, app nativa già esistente (nessun web). iOS e Android generati ma mai compilati qui; Windows è il banco di prova (hot reload con `flutter run -d windows`).

## Users

Ipotesi da confermare: una persona sola che tiene sul proprio telefono (iOS o Android) e sul PC la musica che ha scaricato da link YouTube, per ascoltarla offline (in metro, in aereo). Uso personale, nessun account, nessun altro pubblico.

## Product Purpose

Scaricare l'audio di un link YouTube e ascoltarlo offline in una libreria ordinata: brani, playlist, ricerca, player con shuffle e ripetizione. Successo: incollare un link, trovare il brano in libreria dopo pochi secondi e farlo partire senza rete.

## Positioning

Un lettore musicale locale e senza account il cui "negozio" è un link incollato: la libreria è fatta solo di ciò che l'utente ha scaricato, quindi non ci sono catalogo, cronologia d'ascolto, consigli né profilo.

## Operating Context

- Download sul telefono attraverso il server dei download (yt-dlp via Tor su una VPS, m4a); su Windows con yt-dlp locale (mp3), dietro un'unica interfaccia.
- File e `library.json` in Application Support; i file sono salvati per nome, non per percorso.
- Interfaccia in italiano.

## Capabilities and Constraints

- Cinque tab, ordine fisso: Home, Cerca, **+** (Aggiungi/scarica), Libreria, Playlist. La tab + è un requisito della prima richiesta e resta.
- Funzioni esistenti da mantenere: download con progresso e titolo, libreria A–Z, ricerca, playlist (crea/rinomina/elimina/aggiungi/rimuovi), elimina dal dispositivo, mini-player, player a schermo intero con barra di avanzamento, shuffle, ripetizione, "Mix casuale".
- Non esistono e non vanno inventati: campanella/notifiche, avatar o profilo, nome utente, cronologia "ascoltati di recente" (esiste solo "aggiunti di recente"), brani "in evidenza" scelti da una redazione, descrizioni editoriali.
- Tema chiaro/scuro: segue il sistema; un pulsante tondo in alto a destra della Home lo cambia per la sessione corrente (non salvato; il salvataggio è fuori perimetro).
- Aperto: nessuna schermata di impostazioni; salvare la scelta del tema richiederebbe un nuovo formato di archiviazione e va deciso a parte.

## Brand Commitments

- Il riferimento visivo è l'immagine che l'utente ha allegato (non è nel repository): un'app musicale in "White Mode" e "Dark Mode". L'utente ha chiesto di realizzare quello stile; è vincolante come aspetto, non come elenco di schermate.
- Verde di accento e sfondo nero puro scelti prima in questa sessione sono superati da questo riferimento.

## Evidence on Hand

- Libreria reale di prova su Windows in `%APPDATA%\dev.music\music_dl\music`: 5 brani con copertina (miniature YouTube, alcune con bande nere incise) e una playlist ("Serata chill").
- Mancano fotografie d'autore, immagini di "mood", avatar e testi editoriali: non vanno fabbricati. Le immagini dell'app sono solo le copertine dei brani scaricati.

## Product Principles

1. Il contenuto è la copertina: l'immagine del brano guida ogni schermata, la cromia dell'interfaccia le fa da sfondo.
2. Dire solo ciò che è vero: nessuna funzione, statistica o testo inventato per assomigliare al riferimento.
3. Un gesto per ascoltare: da qualunque schermata, un tocco su un brano lo fa partire e i controlli restano a portata di pollice.
4. Offline per costruzione: nessuna schermata dipende dalla rete tranne "Aggiungi".
5. Un solo posto per ogni scelta (colori, forme, ombre in un unico sistema di token), così chiaro e scuro restano coerenti.
