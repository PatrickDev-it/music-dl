import 'dart:ui' show ImageFilter;

import 'package:design/design.dart';
import 'package:flutter/material.dart';
import 'package:music_library/music_library.dart';
import 'package:scoped/scoped.dart';

/// Copertina del brano: l'immagine salvata offline o, se manca, un gradiente.
/// Senza [size] riempie lo spazio che il genitore le dà.
class CoverArt extends StatelessWidget {
  const CoverArt(this.track, {super.key, this.size, this.radius = Radii.cover});

  final Track? track;
  final double? size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final file = track == null ? null : Scoped.of<Library>(context).coverFile(track!);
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
    final file = Scoped.of<Library>(context).coverFile(track);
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
