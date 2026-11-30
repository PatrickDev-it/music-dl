---
name: Music DL
description: Lettore musicale offline a barre galleggianti, bianco o nero puro con un solo rosso per ciò che è attivo; il colore lo portano le copertine.
colors:
  bg-light: "#FFFFFF"
  surface-light: "#F3F3F5"
  hairline-light: "#E4E4E8"
  track-light: "#888890"
  ink-light: "#0B0B0D"
  text-muted-light: "#6B6B73"
  chip-light: "#F0F0F3"
  accent-light: "#C9231F"
  danger-light: "#C62828"
  bg-dark: "#000000"
  surface-dark: "#181818"
  surface-high-dark: "#252525"
  pill-glass-dark: "#1C1C1C"
  hairline-dark: "#2E2E2E"
  track-dark: "#6A6A6A"
  ink-dark: "#FAFAFA"
  text-muted-dark: "#AFAFAF"
  chip-dark: "#FFFFFF"
  accent-dark: "#FF5C54"
  chip-accent: "#C9231F"
  danger-dark: "#F87171"
  on-photo: "#FFFFFF"
typography:
  title-page:
    fontFamily: "Inter"
    fontSize: "28px"
    fontWeight: 700
    lineHeight: 1.15
    letterSpacing: "-0.6px"
  title-player:
    fontFamily: "Inter"
    fontSize: "24px"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.5px"
  title-card:
    fontFamily: "Inter"
    fontSize: "22px"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.4px"
  headline-section:
    fontFamily: "Inter"
    fontSize: "19px"
    fontWeight: 700
    letterSpacing: "-0.3px"
  body-strong:
    fontFamily: "Inter"
    fontSize: "15px"
    fontWeight: 600
  body:
    fontFamily: "Inter"
    fontSize: "14px"
    fontWeight: 400
  label:
    fontFamily: "Inter"
    fontSize: "12px"
    fontWeight: 400
  nav-label:
    fontFamily: "Inter"
    fontSize: "11px"
    fontWeight: 500
rounded:
  cover: "14px"
  tile: "20px"
  card: "28px"
  pill: "999px"
spacing:
  s: "8px"
  m: "16px"
  l: "24px"
  xl: "32px"
components:
  button-primary:
    backgroundColor: "{colors.ink-light}"
    textColor: "{colors.bg-light}"
    rounded: "{rounded.pill}"
    height: "52px"
    typography: "{typography.body-strong}"
  button-primary-dark:
    backgroundColor: "{colors.ink-dark}"
    textColor: "{colors.bg-dark}"
    rounded: "{rounded.pill}"
    height: "52px"
  search-pill:
    backgroundColor: "{colors.surface-light}"
    textColor: "{colors.text-muted-light}"
    rounded: "{rounded.pill}"
    height: "52px"
  nav-item-active:
    backgroundColor: "{colors.chip-light}"
    textColor: "{colors.chip-accent}"
    rounded: "{rounded.pill}"
    size: "56px"
  add-disc:
    backgroundColor: "{colors.ink-light}"
    textColor: "{colors.bg-light}"
    rounded: "{rounded.pill}"
    size: "52px"
  add-disc-selected:
    backgroundColor: "{colors.accent-light}"
    textColor: "{colors.bg-light}"
  play-disc:
    backgroundColor: "{colors.chip-light}"
    textColor: "{colors.ink-light}"
    rounded: "{rounded.pill}"
    size: "44px"
  featured-card:
    rounded: "{rounded.card}"
  track-row-cover:
    rounded: "{rounded.cover}"
    size: "56px"
---

# Design System: Music DL

## Overview

**Creative North Star: "Il Palco Galleggiante"**

La libreria locale è un palco: le copertine sono la scena, l'interfaccia è un fondo neutro puro e due pillole di vetro (player e navigazione) che galleggiano sopra il contenuto invece di una barra piena a tutta larghezza. Fondo bianco o nero puro, grigi neutri per campi e superfici, un solo rosso riservato a ciò che è attivo o selezionato. Il colore vero lo portano le copertine dei brani scaricati; l'interfaccia non ne aggiunge.

Il carattere è calmo e molto arrotondato: raggi grandi (14/20/28 e pillole piene), titoli Inter bold con tracking stretto, ombre morbide in chiaro e filetti sottili in scuro. Il riferimento è l'immagine "White Mode / Dark Mode" fornita dall'utente. L'aspetto è identico su iOS e Android. Chiaro e scuro seguono il sistema e sono entrambi di prima classe; un tondo in alto a destra della Home li alterna per la sessione corrente.

**Key Characteristics:**
- Due superfici di vetro in basso: il player sopra la navigazione si compatta al centro tra due controlli laterali; senza brano resta soltanto il comando destro.
- Un solo accento rosso, riservato allo stato attivo; pulsanti principali a inchiostro pieno (nero in chiaro, bianco in scuro).
- Neutri puri (#FFFFFF / #000000) come fondo, mai grigio sporco.
- Copertine a tutto campo; testo su foto sempre bianco con sfumatura scura sotto.
- Raggi molto grandi, nessun angolo vivo.

## Colors

Neutri puri più un solo rosso. Ogni valore sta in `src/client/packages/design/lib/src/theme.dart` (AppPalette chiaro e scuro); nessun hex fuori da lì.

### Primary
- **Rosso Attivo** (chiaro #C9231F, scuro #FF5C54): testo e icone attivi sul fondo (titolo del brano in riproduzione, shuffle e ripetizione attivi, anello di avanzamento del mini player, tab "+" selezionata). Su capsula chiara si usa il rosso scuro `chip-accent` (#C9231F) anche in tema scuro, perché la capsula è bianca.

### Neutral
- **Fondo Puro** (#FFFFFF chiaro, #000000 scuro): sfondo di ogni schermata.
- **Superficie** (#F3F3F5 chiaro, #181818 scuro): campi, pillola di ricerca, segnaposto, tondo del tema.
- **Superficie Alta** (#FFFFFF chiaro, #252525 scuro): sheet, dialoghi, menu.
- **Vetro** (bianco 70% in chiaro, #1C1C1C 62% in scuro; token `floating`): corpo delle pillole galleggianti, con blur sotto.
- **Filetto** (#E4E4E8 chiaro, #2E2E2E scuro): bordo delle pillole, divisori; separa, non comunica.
- **Traccia** (#888890 chiaro, #6A6A6A scuro): parte vuota di barre e puntini; è un segnale, quindi almeno 3:1 sul fondo.
- **Inchiostro** (#0B0B0D chiaro, #FAFAFA scuro): testo, pulsanti pieni, pagina corrente dei puntini, thumb dello slider.
- **Testo Attenuato** (#6B6B73 chiaro, #AFAFAF scuro): artisti, sottotitoli, durate.
- **Capsula** (#F0F0F3 chiaro, #FFFFFF scuro): tab attiva e disco play/pausa; glifo `on-chip` scuro.
- **Pericolo** (#C62828 chiaro, #F87171 scuro): solo "Elimina dal dispositivo" ed errori di campo.
- **Su foto** (#FFFFFF, sfumatura nera 86%): non cambia col tema, perché lo sfondo è l'immagine.

Contrasti dichiarati in theme.dart: testo su fondo 19.7:1 (chiaro) e 20.1:1 (scuro); testo attenuato 5.3:1 chiaro e 9.6:1 scuro; accento su fondo 5.6:1 e 6.9:1; chip-accent su capsula 4.9:1 e 5.6:1; traccia su fondo 3.5:1 e 3.9:1.

### Named Rules
**The One Red Rule.** Il rosso significa "attivo o selezionato", mai decorazione. Compare solo su: icona ed etichetta della tab, tab "+" selezionata, titolo del brano in corso, anello di avanzamento, shuffle/ripetizione attivi, spunta di appartenenza alla playlist.

**The Never-Colour-Alone Rule.** Lo stato attivo non è solo rosso: la tab attiva ha un disco circolare e icona piena, shuffle e ripetizione hanno anche un puntino, il brano in corso mostra l'icona equalizzatore.

**The Pure Ground Rule.** Il fondo è #FFFFFF o #000000; le superfici sono grigi neutri senza tinta. Il colore dell'app sono le copertine.

## Typography

**Display Font:** Inter (src/client/assets/fonts, pesi 400, 500, 600, 700)
**Body Font:** Inter
**Label/Mono Font:** Inter con cifre tabulari per i tempi

**Character:** una sola famiglia sans, titoli bold con tracking negativo stretto, testo corrente sobrio. Nessuna seconda famiglia.

### Hierarchy
- **Titolo pagina** (700, 28px, 1.15, -0.6): intestazione di tab e saluto della Home.
- **Titolo player** (700, 24px, 1.2, -0.5): titolo del brano a schermo intero.
- **Titolo card** (700, 22px, 1.2, -0.4): titolo sulla card in evidenza, bianco su foto.
- **Titolo sezione** (700, 19px, -0.3): "Aggiunti di recente", titoli di sheet.
- **Corpo forte** (600, 15px): titolo nelle righe brano, testo dei pulsanti.
- **Corpo** (400, 14px): sottotitoli, segnaposto di ricerca, artista nel player (15px).
- **Etichetta** (400, 12-13px): durate (cifre tabulari), artisti, azioni di sezione.
- **Etichetta navigazione** (500, 11px; 600 se attiva): sotto le icone della barra, scala del testo limitata a 1.2.

### Named Rules
**The Tight Bold Rule.** Ogni titolo è 700 con tracking negativo; il peso 400 è solo per testo di servizio.

**The Steady Figures Rule.** Tempi e durate usano cifre tabulari, così non ballano mentre scorrono.

## Layout

Contenuto che scorre dietro le superfici di vetro in basso. Le pillole stanno sopra il contenuto (`extendBody`); ogni lista termina con uno spazio di scorrimento (`ScrollEnd`, 24px più area sicura) perché l'ultima riga possa superarle. Margini laterali e inferiori minimi 16px, aumentati se richiesto dalle aree sicure. Scala di spaziatura da 8: 8, 16, 24, 32.

La Home dall'alto: saluto con tondo del tema (44px) a destra, pillola di ricerca alta 52px, carosello a pagine con card centrale larga al 76% (massimo 300px, altezza 1.12 volte la larghezza), vicine all'88% che si intravedono e si piegano all'indietro in prospettiva (rotazione di 0,5 rad attorno all'asse verticale), con un alone colorato dietro la card al centro, indicatore a pillola (28px la pagina corrente, 8px le altre; oltre 8 pagine diventa "3 / 12"), poi scaffale orizzontale di copertine da 132px e righe brano. Le righe brano hanno copertina 56px e padding 8/16.

A 344px di larghezza il mini player nasconde "precedente" (soglia 360px di pillola) e il titolo resta leggibile.

### Named Rules
**The Thumb Floor Rule.** I controlli di riproduzione e navigazione stanno in basso; le aree toccabili sono almeno 44px anche quando il disegno è più piccolo (pillola "Riproduci" 36px disegnata, 44px toccabile).

## Elevation & Depth

Ibrido, dichiarato per tema. In chiaro le pillole hanno ombra morbida (`0 10px 28px` nero 12%); in scuro l'ombra è trasparente e funziona il filetto da 1px. Le pillole sono vetro: blur 8 sigma su ciò che scorre sotto, rifrazione sui bordi con shader quando supportato da Impeller, fallback a blur sugli altri renderer, riempimento traslucido, riflesso superiore tenue e bordo sottile. Il player a schermo intero proietta la copertina con ombra ampia (`0 20px 40px`). Tutto il resto è piatto: le superfici si distinguono per tono, non per ombra. L'unica luce che non è ombra è l'alone del carosello della Home: dietro la card al centro, la sua stessa copertina sfocata (sigma 30), più satura (×1,9), spostata di 24px in basso e larga come la card, con opacità 1 in scuro e 0,85 in chiaro. Si accende quando la card arriva al centro (curva quadratica sulla distanza dal centro) e si spegne quando esce, quindi durante lo scorrimento due aloni si fondono. È il riferimento "aura" dell'immagine di partenza; non sta mai dietro altro.

### Shadow Vocabulary
- **Pillola** (`0 10px 28px` colore `shadow`: nero 12% chiaro, trasparente scuro): mini player e barra di navigazione.
- **Copertina player** (`0 20px 40px`, stesso colore): solo copertina a schermo intero.
- **Tondo su foto** (`0 4px 12px` nero 25%): disco play sulle copertine dello scaffale.

### Named Rules
**The Flat Beneath Rule.** Sotto le pillole il resto è piatto; ombre solo per ciò che galleggia davvero.

**The One Aura Rule.** Un solo alone alla volta, quello della card al centro del carosello, preso dalla sua copertina; mai un colore inventato e mai su altri elementi.

## Shapes

Tutto è molto arrotondato. Copertine nelle righe 14px, copertine di scaffale e card piccole 20px, card in evidenza, player e sheet 28px, pulsanti, campi, pillole e dischi sono pillola piena (999px). Le copertine delle playlist con 4 o più brani sono un mosaico 2x2 con giunture da 2px del colore del fondo; con meno di quattro brani si mostra la singola copertina; vuota, un segnaposto su superficie. I brani senza copertina hanno un gradiente stabile derivato dall'id.

### Named Rules
**The No Square Rule.** Nessun angolo vivo su superfici visibili; ogni nuovo elemento sceglie uno dei quattro raggi.

## Components

### Buttons
- **Shape:** pillola piena (999px), altezza minima 52px.
- **Primary:** inchiostro pieno (#0B0B0D in chiaro, #FAFAFA in scuro), testo invertito, Inter 600 15px.
- **Tonal:** "Casuale" usa la variante tonale accanto a "Riproduci".
- **Su foto:** "Riproduci" bianco (#FFFFFF) con testo #0B0B0D, 36px, uguale in entrambi i temi.
- **Tondo icona:** 44px su superficie (tema, azioni di testata).

### Inputs / Fields
- **Style:** riempimento superficie, pillola piena, nessun bordo a riposo, padding 16/16.
- **Focus:** bordo inchiostro 1.5px. **Errore:** bordo pericolo 1.5px.

### Navigation
Barra a pillola di vetro alta 60px come il player, cinque voci in ordine fisso: Home, Cerca, "+", Libreria, Playlist. La voce attiva ha una capsula orizzontale traslucida alta 46px e larga fino a 76px, a 7px dai bordi verticali e, nelle sezioni agli estremi, dal bordo laterale (testo al 16% in scuro, 8% in chiaro); contiene icona da 27px ed etichetta, entrambe in `accent`. Le voci sono distribuite uniformemente; la capsula scorre tra tutte le tab in 400ms easeInOutCubic, raggiunge il pulsante + e assume il suo colore (movimento disattivato con le animazioni ridotte); le altre sono icone in testo attenuato. Il "+" è un disco da 52px a inchiostro pieno, sporgente di 10px sopra la barra, rosso con glifo `onAccent` quando la tab è attiva.

### Mini player
Pillola di vetro alta 60px sopra la barra, copertina 40px (raggio 12), titolo 14/600, artista 12, disco play con anello di avanzamento rosso 2.5px, "successivo" (e "precedente" sopra i 360px). Durante lo scroll la barra si restringe verso il comando destro e il player scende al centro riducendosi a 52px; il movimento segue il gesto e si inverte immediatamente. Con un brano caricato compare il controllo ambiente a sinistra; senza brano resta solo il comando destro per riaprire la navigazione. Le animazioni ridotte rispettano la preferenza di sistema. Il controllo ambiente segnala che oggi esiste solo Musica.

### Cards / Containers
- **Card in evidenza:** "Mix casuale" mostra una sola foto (l'ultimo brano aggiunto), le playlist la loro copertina; raggio 28, a tutto campo, sfumatura nera dal 42% in giù, titolo bianco 22/700, sottotitolo 13 bianco 80%, "Riproduci" bianco in basso a destra.
- **Card brano da scaffale:** copertina 132px raggio 20, tondino play bianco 36px centrato come segnale, titolo 14/600, artista 12.
- **Riga brano:** copertina 56px raggio 14, titolo 15/600 (rosso se in corso), artista 13, equalizzatore rosso durante la riproduzione, durata, menu azioni.
- **Sheet e dialoghi:** superficie alta, sheet con raggio 28 in alto e maniglia, dialoghi 28, menu 20.

### Stato vuoto
Disco 88px su superficie con icona 40px, titolo 20/700, messaggio attenuato, azione primaria a pillola.

## Do's and Don'ts

### Do:
- **Do** tenere il rosso solo per lo stato attivo o selezionato, sempre affiancato da un secondo segnale (forma, icona, puntino).
- **Do** prendere ogni colore, raggio e spaziatura da `AppPalette`, `Radii` e `Gap` in `src/client/packages/design/lib/src/theme.dart`; chiaro e scuro devono restare coerenti.
- **Do** usare per ogni nuovo elemento flottante `FloatingPill` (vetro, filetto, ombra solo in chiaro).
- **Do** lasciare che le copertine portino il colore e mettere il testo su foto in bianco con sfumatura scura sotto.
- **Do** dare ai segnali non testuali (puntini vuoti, tracce) almeno 3:1 sul fondo.
- **Do** mantenere le aree toccabili da 44px.

### Don't:
- **Don't** usare una tab bar piena a tutta larghezza né una lista di righe come prima cosa visibile della Home.
- **Don't** introdurre un secondo accento, tinte sui grigi o sfondi diversi da #FFFFFF / #000000.
- **Don't** inventare elementi che l'app non ha: campanella, avatar, nome utente, "ascoltati di recente", testi editoriali (vedi PRODUCT.md).
- **Don't** usare il rosso come decorazione o per i pulsanti principali (sono a inchiostro).
- **Don't** aggiungere angoli vivi, ombre dure o bordi spessi.
- **Don't** usare una seconda famiglia di caratteri.

## Limiti noti della build

- La scelta del tema non è salvata: il tondo della Home vale per la sessione corrente.
- iOS e Android non sono mai stati compilati; le schermate sono verificate sul banco Windows a larghezze da telefono (~404x861 e 344x721).
- La prima card del carosello è centrata, quindi si intravede solo a destra.
- Alone e inclinazione 3D sono verificati con screenshot sul banco Windows (scuro, chiaro, a metà scorrimento); non misurati sul telefono, dove il blur costa di più. Per trascinare il carosello col mouse su Windows l'app abilita il mouse come dispositivo di trascinamento (nessun effetto sul telefono).
- Il finish review (disposizione "fix") ha sollevato 8 correzioni materiali, tutte applicate.
