import 'dart:math';

import 'package:design/design.dart';
import 'package:flutter/material.dart';
import 'package:library_ui/library_ui.dart';
import 'package:music_library/music_library.dart';
import 'package:playback/playback.dart';
import 'package:scoped/scoped.dart';

import '../playlists/playlists_page.dart';

String _greeting() {
  final h = DateTime.now().hour;
  if (h < 5) return 'Buonanotte';
  if (h < 12) return 'Buongiorno';
  if (h < 18) return 'Buon pomeriggio';
  return 'Buonasera';
}

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.onAdd, required this.onSearch, required this.onLibrary});

  /// Dove portano le scorciatoie della Home: le tab le possiede la shell.
  final VoidCallback onAdd;
  final VoidCallback onSearch;
  final VoidCallback onLibrary;

  @override
  Widget build(BuildContext context) {
    final library = Scoped.of<Library>(context);
    final player = Scoped.of<PlayerController>(context);
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: library,
        builder: (context, _) {
          final tracks = library.tracks;
          if (tracks.isEmpty) {
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: PageHeader(_greeting(),
                    subtitle: 'La tua musica, offline', trailing: const ThemeToggleButton()),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.library_music_rounded,
                  title: 'La libreria è vuota',
                  message: 'Incolla un link di YouTube e il brano resta sul dispositivo, anche senza connessione.',
                  actionLabel: 'Aggiungi il primo brano',
                  onAction: onAdd,
                ),
              ),
              const SliverToBoxAdapter(child: ScrollEnd()),
            ]);
          }
          return CustomScrollView(slivers: [
            SliverToBoxAdapter(
              child: PageHeader(_greeting(),
                  subtitle: '${tracks.length} brani offline', trailing: const ThemeToggleButton()),
            ),
            SliverToBoxAdapter(child: _SearchPill(onTap: onSearch)),
            SliverToBoxAdapter(
              child: Padding(
                // Spazio sopra: l'alone della card al centro scende e si allarga, non deve toccare la ricerca.
                padding: const EdgeInsets.only(top: Gap.m),
                child: _FeaturedCarousel(cards: [
                  _FeaturedCard(
                    // Una sola foto, l'ultimo brano aggiunto: la card è l'ingresso alla riproduzione.
                    art: PlaylistCover(tracks.take(1).toList(), radius: 0),
                    auraTrack: tracks.first,
                    title: 'Mix casuale',
                    subtitle: '${tracks.length} brani',
                    onTap: () => player.playQueue(tracks, shuffle: true),
                    onPlay: () => player.playQueue(tracks, shuffle: true),
                  ),
                  for (final playlist in library.playlists)
                    _playlistCard(context, player, playlist, library.tracksOf(playlist)),
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: SectionHeader('Aggiunti di recente',
                  actionLabel: 'Vedi tutti', onAction: onLibrary),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 196,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: Gap.m),
                  itemCount: tracks.length.clamp(0, 12),
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, i) => _TrackCard(
                    track: tracks[i],
                    onTap: () => player.playQueue(tracks, index: i),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SectionHeader('Tutti i brani',
                  actionLabel: 'Vedi tutti', onAction: onLibrary),
            ),
            SliverList.builder(
              itemCount: tracks.length.clamp(0, 8),
              itemBuilder: (context, i) => TrackTile(
                track: tracks[i],
                onTap: () => player.playQueue(tracks, index: i),
              ),
            ),
            const SliverToBoxAdapter(child: ScrollEnd()),
          ]);
        },
      ),
    );
  }

  _FeaturedCard _playlistCard(
          BuildContext context, PlayerController player, Playlist playlist, List<Track> tracks) =>
      _FeaturedCard(
        art: PlaylistCover(tracks, radius: 0),
        auraTrack: tracks.isEmpty ? null : tracks.first,
        title: playlist.name,
        subtitle: tracks.isEmpty ? 'Vuota' : '${tracks.length} brani',
        onTap: () => openPlaylist(context, playlist),
        onPlay: tracks.isEmpty ? null : () => player.playQueue(tracks),
      );
}

/// La ricerca della Home: porta alla tab Cerca, dove si scrive.
class _SearchPill extends StatelessWidget {
  const _SearchPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: Gap.s),
      child: Semantics(
        button: true,
        label: 'Cerca brani o artisti',
        excludeSemantics: true,
        child: Material(
          color: p.surface,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 52,
              child: Row(children: [
                const SizedBox(width: 10),
                const SearchGlyph(),
                const SizedBox(width: 12),
                Text('Cerca brani o artisti', style: TextStyle(fontSize: 14, color: p.textMuted)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Le card in evidenza: il Mix casuale e le playlist dell'utente, a pagine, con
/// le vicine che si intravedono ai lati.
class _FeaturedCarousel extends StatelessWidget {
  const _FeaturedCarousel({required this.cards});

  final List<_FeaturedCard> cards;

  /// Larghezza massima della card: su schermi larghi non deve diventare un poster.
  static const _maxCard = 300.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final card = min(c.maxWidth * .76, _maxCard);
        final fraction = card / c.maxWidth;
        // Un'altra larghezza (finestra, rotazione) è un altro PageController.
        return _FeaturedPager(
          key: ValueKey(fraction.toStringAsFixed(3)),
          fraction: fraction,
          height: card * 1.12,
          cards: cards,
        );
      });
}

class _FeaturedPager extends StatefulWidget {
  const _FeaturedPager({super.key, required this.fraction, required this.height, required this.cards});

  final double fraction;
  final double height;
  final List<_FeaturedCard> cards;

  @override
  State<_FeaturedPager> createState() => _FeaturedPagerState();
}

class _FeaturedPagerState extends State<_FeaturedPager> {
  late final PageController _controller = PageController(viewportFraction: widget.fraction);

  /// Quanto le vicine si girano (rad) e quanta prospettiva ricevono.
  static const _tilt = .5;
  static const _perspective = .0012;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _page => _controller.hasClients && _controller.position.haveDimensions
      ? _controller.page ?? 0
      : 0;

  @override
  Widget build(BuildContext context) {
    final count = widget.cards.length;
    return Column(children: [
      SizedBox(
        height: widget.height,
        child: PageView.builder(
          controller: _controller,
          itemCount: count,
          // L'alone esce dalla pagina.
          clipBehavior: Clip.none,
          itemBuilder: (context, i) => AnimatedBuilder(
            animation: _controller,
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: widget.cards[i]),
            builder: (context, card) {
              // Da -1 (una pagina a destra del centro) a 1 (a sinistra), 0 al centro.
              final away = (_page - i).clamp(-1.0, 1.0);
              final near = 1 - away.abs();
              final aura = widget.cards[i].auraTrack;
              return Stack(fit: StackFit.expand, clipBehavior: Clip.none, children: [
                if (aura != null && near > .02) _Aura(aura, strength: near * near),
                // Le vicine si piegano all'indietro come su un cilindro, con la
                // prospettiva, e sono un po' più piccole.
                Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, _perspective)
                    ..rotateY(away * _tilt)
                    ..scaleByDouble(.88 + .12 * near, .88 + .12 * near, 1, 1),
                  child: card,
                ),
              ]);
            },
          ),
        ),
      ),
      if (count > 1)
        Padding(
          padding: const EdgeInsets.only(top: Gap.m),
          child: ExcludeSemantics(child: _PageDots(controller: _controller, count: count)),
        ),
    ]);
  }
}

/// L'alone dietro la card al centro: la sua copertina sfocata, spostata verso il
/// basso, che si accende mentre la card arriva al centro e si spegne quando esce.
class _Aura extends StatelessWidget {
  const _Aura(this.track, {required this.strength});

  final Track track;
  final double strength; // 0..1

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Positioned(
      left: 4,
      right: 4,
      top: 24,
      bottom: -40,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: RepaintBoundary(
            child: Opacity(
              opacity: strength * (dark ? 1 : .85),
              // Più saturo della copertina: sfocato perderebbe il colore e sembrerebbe fumo.
              child: ColorFiltered(
                colorFilter: const ColorFilter.matrix(_saturate),
                child: CoverGlow(track, sigma: 30, tileMode: TileMode.decal),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Saturazione ×1,9 sulle luminanze Rec. 709.
  static const _saturate = <double>[
    1.7087, -0.6437, -0.0650, 0, 0, //
    -0.1913, 1.2563, -0.0650, 0, 0,
    -0.1913, -0.6437, 1.8350, 0, 0,
    0, 0, 0, 1, 0,
  ];
}

/// Indicatore a pillola: quella lunga è la pagina corrente.
class _PageDots extends StatelessWidget {
  const _PageDots({required this.controller, required this.count});

  final PageController controller;
  final int count;

  /// Oltre questo numero i puntini non stanno più in riga: basta "3 / 12".
  static const _maxDots = 8;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final page = controller.hasClients && controller.position.haveDimensions
            ? (controller.page ?? 0).round()
            : 0;
        if (count > _maxDots) {
          return Text('${page + 1} / $count', style: TextStyle(fontSize: 12, color: p.textMuted));
        }
        return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == page ? 28 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == page ? p.ink : p.track,
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
            ),
        ]);
      },
    );
  }
}

/// Una card in evidenza: copertina a tutto campo, titolo e "Riproduci" in basso.
/// Testo bianco su una sfumatura scura, uguale in chiaro e in scuro.
class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({
    required this.art,
    required this.auraTrack,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.onPlay,
  });

  final Widget art;
  final Track? auraTrack; // la copertina che colora l'alone dietro la card
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: '$title, $subtitle',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Radii.card),
          child: Stack(fit: StackFit.expand, children: [
            ExcludeSemantics(child: art),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, .42, 1],
                  colors: [OnPhoto.clear, OnPhoto.clear, OnPhoto.scrim],
                ),
              ),
            ),
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(onTap: onTap),
              ),
            ),
            Positioned(
              left: 18,
              right: 14,
              bottom: 14,
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                IgnorePointer(
                  child: ExcludeSemantics(
                    child: Text(title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            letterSpacing: -.4,
                            color: OnPhoto.text)),
                  ),
                ),
                const SizedBox(height: 2),
                Row(children: [
                  Expanded(
                    child: IgnorePointer(
                      child: ExcludeSemantics(
                        child: Text(subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, color: OnPhoto.textMuted)),
                      ),
                    ),
                  ),
                  if (onPlay != null) _PlayPill(onPlay!),
                ]),
              ]),
            ),
          ]),
        ),
      );
}

/// "Riproduci" bianco a pillola: sta su una foto, quindi non cambia col tema.
class _PlayPill extends StatelessWidget {
  const _PlayPill(this.onPlay);

  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Riproduci',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPlay,
          // L'area che risponde al tocco è alta 44, la pillola disegnata 36.
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: OnPhoto.control,
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
              child: const Text('Riproduci',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: OnPhoto.onControl)),
            ),
          ),
        ),
      );
}

class _TrackCard extends StatelessWidget {
  const _TrackCard({required this.track, required this.onTap});

  final Track track;
  final VoidCallback onTap;

  static const _size = 132.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      width: _size,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.tile),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(alignment: Alignment.center, children: [
            CoverArt(track, size: _size, radius: Radii.tile),
            // Solo un segnale: il tocco è di tutta la card.
            ExcludeSemantics(
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: OnPhoto.control, boxShadow: [
                  BoxShadow(color: OnPhoto.controlShadow, blurRadius: 12, offset: Offset(0, 4)),
                ]),
                child: const Icon(Icons.play_arrow_rounded, size: 22, color: OnPhoto.onControl),
              ),
            ),
          ]),
          const SizedBox(height: Gap.s),
          Text(track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          Text(track.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: p.textMuted)),
        ]),
      ),
    );
  }
}
