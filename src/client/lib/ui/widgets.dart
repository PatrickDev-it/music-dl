import 'dart:ui' show FontFeature, ImageFilter;

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models.dart';
import 'theme.dart';

/// 3:05 oppure 1:02:03.
String formatDuration(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
}

void toast(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

/// Gradiente stabile derivato da un testo: ogni brano senza cover ha il suo colore.
LinearGradient seedGradient(String seed) {
  final hue = seed.codeUnits.fold<int>(0, (h, c) => (h * 31 + c) & 0x7fffffff) % 360;
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      HSLColor.fromAHSL(1, hue.toDouble(), .55, .42).toColor(),
      HSLColor.fromAHSL(1, (hue + 50) % 360, .6, .2).toColor(),
    ],
  );
}

/// Cifre di larghezza fissa: i tempi non ballano mentre scorrono.
const tabularFigures = [FontFeature.tabularFigures()];

/// Copertina del brano: l'immagine salvata offline o, se manca, un gradiente.
/// Senza [size] riempie lo spazio che il genitore le dà.
class CoverArt extends StatelessWidget {
  const CoverArt(this.track, {super.key, this.size, this.radius = Radii.cover});

  final Track? track;
  final double? size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final file = track == null ? null : AppScope.of(context).library.coverFile(track!);
    final dpr = MediaQuery.devicePixelRatioOf(context);

    Widget placeholder(double side) => DecoratedBox(
          decoration: BoxDecoration(gradient: seedGradient(track?.id ?? 'empty')),
          child: Center(
            child: Icon(Icons.music_note_rounded,
                size: side * .4, color: Colors.white.withValues(alpha: .7)),
          ),
        );

    final art = LayoutBuilder(builder: (context, c) {
      final side = c.biggest.shortestSide.isFinite ? c.biggest.shortestSide : 300.0;
      if (file == null) return placeholder(side);
      return Image.file(
        file,
        fit: BoxFit.cover,
        cacheWidth: (side * dpr).round(),
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => placeholder(side),
      );
    });
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: size == null ? art : SizedBox.square(dimension: size, child: art),
    );
  }
}

/// La copertina ridotta a una macchia di colore sfocata: lo sfondo del player e
/// l'alone dietro la card del carosello. Decodificata a 64 px e riscalata, quindi
/// un blur leggero basta (un sigma enorme su un'immagine grande lascia artefatti).
/// Riempie il genitore; con [tileMode] decal sfuma oltre i bordi invece di tagliarli.
class CoverGlow extends StatelessWidget {
  const CoverGlow(this.track, {super.key, this.sigma = 12, this.tileMode = TileMode.mirror});

  final Track track;
  final double sigma;
  final TileMode tileMode;

  @override
  Widget build(BuildContext context) {
    final file = AppScope.of(context).library.coverFile(track);
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: tileMode),
      child: Stack(fit: StackFit.expand, children: [
        DecoratedBox(decoration: BoxDecoration(gradient: seedGradient(track.id))),
        if (file != null)
          Image.file(
            file,
            fit: BoxFit.cover,
            cacheWidth: 64,
            filterQuality: FilterQuality.high,
            errorBuilder: (_, _, _) => const SizedBox(),
          ),
      ]),
    );
  }
}

/// Copertina di una playlist: mosaico 2x2 con i primi brani, la singola cover
/// se ce ne sono meno di quattro, un segnaposto se è vuota. Riempie il genitore.
class PlaylistCover extends StatelessWidget {
  const PlaylistCover(this.tracks, {super.key, this.radius = Radii.tile});

  final List<Track> tracks;
  final double radius;

  static const _seam = 2.0;

  @override
  Widget build(BuildContext context) {
    if (tracks.length < 4) {
      if (tracks.isNotEmpty) return CoverArt(tracks.first, radius: radius);
      final p = context.palette;
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: DecoratedBox(
          decoration: BoxDecoration(color: p.surface),
          child: Center(child: Icon(Icons.queue_music_rounded, size: 40, color: p.textMuted)),
        ),
      );
    }
    Widget row(int a, int b) => Expanded(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: CoverArt(tracks[a], radius: 0)),
            const SizedBox(width: _seam),
            Expanded(child: CoverArt(tracks[b], radius: 0)),
          ]),
        );
    // Le giunture hanno il colore del fondo: quattro foto, non un rattoppo.
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(
        color: context.palette.bg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [row(0, 1), const SizedBox(height: _seam), row(2, 3)],
        ),
      ),
    );
  }
}

/// Pillola galleggiante in vetro: sfoca ciò che le scorre sotto. Player e barra
/// di navigazione sono fatti della stessa materia, così sembrano una cosa sola.
class FloatingPill extends StatelessWidget {
  const FloatingPill({super.key, required this.child, this.radius = Radii.pill});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: [BoxShadow(color: p.shadow, blurRadius: 28, offset: const Offset(0, 10))],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: p.floating,
              borderRadius: shape,
              border: Border.all(color: p.hairline),
            ),
            // Le onde dei tocchi devono stare sopra il vetro, non sotto.
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ),
      ),
    );
  }
}

/// Sfondo sfumato e margini comuni alle pillole in basso: il contenuto svanisce
/// sotto di loro invece di finire contro un bordo.
class FloatingBars extends StatelessWidget {
  const FloatingBars({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bg = context.palette.bg;
    return Stack(children: [
      Positioned.fill(
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [bg.withValues(alpha: 0), bg.withValues(alpha: .92)],
              ),
            ),
          ),
        ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.m, Gap.l, Gap.m, Gap.s),
          child: child,
        ),
      ),
    ]);
  }
}

/// Tondo piccolo con un'icona (tema, azioni di testata).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        backgroundColor: p.surface,
        foregroundColor: p.text,
        fixedSize: const Size.square(44),
      ),
    );
  }
}

/// La lente della ricerca dentro un tondo pieno, come nel campo della Home.
class SearchGlyph extends StatelessWidget {
  const SearchGlyph({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: p.ink),
      child: Icon(Icons.search_rounded, size: size * .56, color: p.onInk),
    );
  }
}

/// Il tondo che alterna chiaro e scuro per la sessione corrente.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final mode = AppScope.of(context).themeMode;
    return CircleIconButton(
      icon: dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
      tooltip: dark ? 'Tema chiaro' : 'Tema scuro',
      onPressed: () => mode.value = dark ? ThemeMode.light : ThemeMode.dark,
    );
  }
}

/// Disco play/pausa: l'unico gesto sempre uguale, nel mini player e a schermo intero.
class PlayDisc extends StatelessWidget {
  const PlayDisc({super.key, required this.playing, required this.onTap, this.size = 44});

  final bool playing;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: playing ? 'Pausa' : 'Riproduci',
      excludeSemantics: true,
      child: Material(
        color: p.chip,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: size,
            child: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: size * .56,
              color: p.onChip,
            ),
          ),
        ),
      ),
    );
  }
}

/// Spazio in fondo a una lista: le pillole galleggianti stanno sopra il contenuto,
/// quindi l'ultima riga deve poterle superare.
class ScrollEnd extends StatelessWidget {
  const ScrollEnd({super.key});

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: Gap.l + MediaQuery.paddingOf(context).bottom);
}

/// Titolo grande di una tab, con una riga di contesto sotto.
class PageHeader extends StatelessWidget {
  const PageHeader(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(Gap.m, Gap.l, Gap.m, Gap.s),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(
                header: true,
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.w700, height: 1.15, letterSpacing: -.6)),
              ),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(subtitle!,
                      style: TextStyle(fontSize: 14, color: context.palette.textMuted)),
                ),
            ]),
          ),
          ?trailing,
        ]),
      );
}

/// "Riproduci" + "Casuale", i due modi di far partire una lista di brani.
class PlayButtons extends StatelessWidget {
  const PlayButtons({super.key, required this.onPlay, required this.onShuffle});

  final VoidCallback onPlay;
  final VoidCallback onShuffle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: Gap.s),
        child: Row(children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: onPlay,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Riproduci'),
            ),
          ),
          const SizedBox(width: Gap.s + 4),
          Expanded(
            child: FilledButton.tonalIcon(
              onPressed: onShuffle,
              icon: const Icon(Icons.shuffle_rounded),
              label: const Text('Casuale'),
            ),
          ),
        ]),
      );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.m, Gap.l, Gap.s + 4, Gap.s),
      child: Row(children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -.3)),
          ),
        ),
        if (actionLabel != null)
          TextButton.icon(
            onPressed: onAction,
            iconAlignment: IconAlignment.end,
            icon: Icon(Icons.north_east_rounded, size: 14, color: p.textMuted),
            label: Text(actionLabel!, style: TextStyle(color: p.textMuted, fontSize: 13)),
          ),
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Gap.xl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(shape: BoxShape.circle, color: p.surface),
            child: Icon(icon, size: 40, color: p.text),
          ),
          const SizedBox(height: Gap.l),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -.3)),
          const SizedBox(height: Gap.s),
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: p.textMuted)),
          if (actionLabel != null) ...[
            const SizedBox(height: Gap.l),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ]),
      ),
    );
  }
}

/// Riga di un brano. [playlist] va passata quando la riga sta dentro una playlist,
/// per offrire "Rimuovi da questa playlist" nel menu.
class TrackTile extends StatelessWidget {
  const TrackTile({super.key, required this.track, required this.onTap, this.playlist});

  final Track track;
  final VoidCallback onTap;
  final Playlist? playlist;

  @override
  Widget build(BuildContext context) {
    final player = AppScope.of(context).player;
    final p = context.palette;
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final active = player.current?.id == track.id;
        return InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.s, Gap.s),
            child: Row(children: [
              CoverArt(track, size: 56, radius: Radii.cover),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: active ? p.accent : p.text,
                      )),
                  const SizedBox(height: 2),
                  Text(track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: p.textMuted)),
                ]),
              ),
              const SizedBox(width: Gap.s),
              if (active && player.playing)
                Padding(
                  padding: const EdgeInsets.only(right: Gap.s),
                  child: Icon(Icons.graphic_eq_rounded, size: 20, color: p.accent),
                ),
              Text(formatDuration(track.duration),
                  style: TextStyle(fontSize: 12, color: p.textMuted, fontFeatures: tabularFigures)),
              IconButton(
                tooltip: 'Altre azioni',
                icon: Icon(Icons.more_vert_rounded, color: p.textMuted),
                onPressed: () => showTrackMenu(context, track, playlist: playlist),
              ),
            ]),
          ),
        );
      },
    );
  }
}

Future<void> showTrackMenu(BuildContext context, Track track, {Playlist? playlist}) {
  final scope = AppScope.of(context);
  final danger = context.palette.danger;
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: CoverArt(track, size: 48, radius: Radii.cover),
          title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.playlist_add_rounded),
          title: const Text('Aggiungi a playlist'),
          onTap: () {
            Navigator.pop(sheet);
            showAddToPlaylistSheet(context, track);
          },
        ),
        if (playlist != null)
          ListTile(
            leading: const Icon(Icons.remove_circle_outline_rounded),
            title: const Text('Rimuovi da questa playlist'),
            onTap: () {
              Navigator.pop(sheet);
              scope.library.removeFromPlaylist(playlist, track);
            },
          ),
        ListTile(
          leading: Icon(Icons.delete_outline_rounded, color: danger),
          title: Text('Elimina dal dispositivo', style: TextStyle(color: danger)),
          onTap: () async {
            Navigator.pop(sheet);
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Eliminare il brano?'),
                content: Text('"${track.title}" verrà rimosso dal dispositivo e da tutte le playlist.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annulla')),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text('Elimina', style: TextStyle(color: danger)),
                  ),
                ],
              ),
            );
            if (ok != true) return;
            await scope.player.stopIfPlaying(track);
            await scope.library.remove(track);
          },
        ),
      ]),
    ),
  );
}

Future<void> showAddToPlaylistSheet(BuildContext context, Track track) {
  final library = AppScope.of(context).library;
  final p = context.palette;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: ListenableBuilder(
        listenable: library,
        builder: (_, _) => Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(Gap.m, 0, Gap.m, Gap.s),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Aggiungi a playlist',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -.3)),
            ),
          ),
          ListTile(
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(Radii.cover),
              ),
              child: const Icon(Icons.add_rounded),
            ),
            title: const Text('Nuova playlist'),
            onTap: () async {
              final name = await promptPlaylistName(sheet);
              if (name == null) return;
              final playlist = await library.createPlaylist(name);
              await library.addToPlaylist(playlist, track);
              if (sheet.mounted) Navigator.pop(sheet);
              if (context.mounted) toast(context, 'Aggiunto a "$name"');
            },
          ),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final pl in library.playlists)
                ListTile(
                  leading: SizedBox.square(
                    dimension: 48,
                    child: PlaylistCover(library.tracksOf(pl), radius: Radii.cover),
                  ),
                  title: Text(pl.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${pl.trackIds.length} brani'),
                  trailing: pl.trackIds.contains(track.id)
                      ? Icon(Icons.check_circle_rounded, color: p.accent)
                      : null,
                  onTap: () async {
                    await library.addToPlaylist(pl, track);
                    if (sheet.mounted) Navigator.pop(sheet);
                    if (context.mounted) toast(context, 'Aggiunto a "${pl.name}"');
                  },
                ),
            ]),
          ),
        ]),
      ),
    ),
  );
}

/// Chiede il nome di una playlist; null se annullato o lasciato vuoto.
Future<String?> promptPlaylistName(
  BuildContext context, {
  String? initial,
  String title = 'Nuova playlist',
}) async {
  final controller = TextEditingController(text: initial);
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: 'Nome della playlist'),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annulla')),
        TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Salva')),
      ],
    ),
  );
  final trimmed = name?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
