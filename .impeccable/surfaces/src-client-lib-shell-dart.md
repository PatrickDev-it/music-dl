---
version: 1
slug: "src-client-lib-shell-dart"
primary_target: "src/client/lib/shell.dart"
related_targets: ["src/client/lib/features/home/home_page.dart","src/client/lib/features/player/mini_player.dart","src/client/lib/features/player/now_playing.dart","src/client/packages/design/lib/src/widgets.dart","src/client/packages/library_ui/lib/src/tracks.dart"]
---

# Surface brief: Music DL, tutte le schermate

Scope: restyle dell'intera interfaccia (Home, Cerca, +, Libreria, Playlist, dettaglio playlist, player a schermo intero, sheet e dialoghi). Mode: Operate. Build: code-led (app nativa Flutter, aspetto identico su iOS e Android, Windows come banco di prova).

Task: ascoltare e gestire la propria libreria offline con una mano, in movimento. Importanti: brano in corso, tab corrente, scaricamento in corso, libreria vuota, tema chiaro e scuro.

Color strategy: Restrained. Neutri puri (bianco / nero) piu un solo rosso, riservato a ciò che è attivo o selezionato. Il colore vero lo portano le copertine.

Scena: in metro, telefono in una mano, sole sulla banchina o carrozza buia: il tema segue il sistema, quindi chiaro e scuro sono entrambi di prima classe.

Non inventare: campanella, avatar, nome utente, "ascoltati di recente", testi editoriali, "mood of the week". I brani in evidenza sono Mix casuale + le playlist reali dell'utente.

Aperto: salvare la scelta del tema (nuovo formato di archiviazione, fuori perimetro); il campo di ricerca della Home porta alla tab Cerca senza dare il focus.

## Direction contract

THESIS: la libreria locale diventa un palco: copertine grandi e due barre galleggianti a pillola (player e navigazione) invece di un cassetto di liste con una barra piena in fondo. Rifiuta la tab bar a tutta larghezza e la lista di righe come prima cosa che si vede.

OWN-WORLD: bianco o nero puro come fondo, grigi neutri per campi e superfici, un solo rosso (accento) per tab attiva, brano in riproduzione, shuffle e ripetizione attivi. Pulsanti principali "invertiti" (inchiostro pieno: nero in chiaro, bianco in scuro). Raggi molto grandi (card 28, pillole piene), ombre morbide in chiaro e filetti sottili in scuro, tipografia Inter, titoli bold con tracking stretto. Riconoscibile anche senza contenuti.

STORY: l'utente capisce subito quanta musica ha, tocca una grande card e parte; il brano in corso resta sempre in una pillola a portata di pollice; cambia tema con un tondo in alto a destra.

FIRST VIEWPORT: in alto saluto (Home) con tondo del tema a destra; sotto pillola di ricerca; poi carosello a pagine con card centrale grande (~76% larghezza, raggio 28), vicine più piccole che si intravedono, copertina a tutto campo, titolo e "Riproduci" bianco a pillola in basso; sotto indicatore a pillola e lo scaffale "Aggiunti di recente" con tondino play sulle copertine. In basso, pillola player sopra pillola di navigazione a 5 voci con "+" centrale.

FORM: lettore musicale mobile a barre galleggianti, riferimento utente (immagine White / Dark Mode). seed: none (pinned) "ora realizza questo stile come vedi" con l'immagine allegata come riferimento vincolante.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
