import 'package:design/design.dart';
import 'package:flutter/material.dart';
import 'package:library_ui/library_ui.dart';
import 'package:music_library/music_library.dart';
import 'package:playback/playback.dart';
import 'package:scoped/scoped.dart';

import '../player/mini_player.dart';

Future<void> _createPlaylist(BuildContext context) async {
  final library = Scoped.of<Library>(context);
  final name = await promptPlaylistName(context);
  if (name != null) await library.createPlaylist(name);
}

/// Apre la pagina di una playlist: unico punto, usato dalla griglia e dalla Home.
Future<void> openPlaylist(BuildContext context, Playlist playlist) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PlaylistPage(playlist)));

class PlaylistsPage extends StatelessWidget {
  const PlaylistsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final library = Scoped.of<Library>(context);
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: library,
        builder: (context, _) {
          final playlists = library.playlists;
          return CustomScrollView(slivers: [
            SliverToBoxAdapter(
              child: PageHeader(
                'Playlist',
                subtitle: playlists.isEmpty ? 'Raggruppa i tuoi brani' : '${playlists.length} playlist',
                trailing: CircleIconButton(
                  tooltip: 'Nuova playlist',
                  icon: Icons.add_rounded,
                  onPressed: () => _createPlaylist(context),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(Gap.m),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  mainAxisSpacing: Gap.m,
                  crossAxisSpacing: Gap.m,
                  childAspectRatio: .78,
                ),
                itemCount: playlists.length + 1,
                itemBuilder: (context, i) =>
                    i == 0 ? const _NewPlaylistCard() : PlaylistCard(playlists[i - 1]),
              ),
            ),
            const SliverToBoxAdapter(child: ScrollEnd()),
          ]);
        },
      ),
    );
  }
}

class _NewPlaylistCard extends StatelessWidget {
  const _NewPlaylistCard();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return _PlaylistTile(
      onTap: () => _createPlaylist(context),
      title: 'Nuova playlist',
      subtitle: 'Crea',
      cover: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.tile),
          border: Border.all(color: p.hairline, width: 1.5),
          color: p.surface,
        ),
        child: const Center(child: Icon(Icons.add_rounded, size: 44)),
      ),
    );
  }
}

/// Cella della griglia: la copertina prende lo spazio che resta sopra le due righe
/// di testo, così a larghezza stretta o con testo ingrandito non c'è overflow.
class _PlaylistTile extends StatelessWidget {
  const _PlaylistTile({
    required this.cover,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Widget cover;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.tile),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: cover),
        const SizedBox(height: Gap.s),
        Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        Text(subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: context.palette.textMuted)),
      ]),
    );
  }
}

/// Copertina a mosaico, nome e numero di brani: usata nella griglia delle playlist.
class PlaylistCard extends StatelessWidget {
  const PlaylistCard(this.playlist, {super.key});

  final Playlist playlist;

  @override
  Widget build(BuildContext context) {
    final library = Scoped.of<Library>(context);
    final tracks = library.tracksOf(playlist);
    return _PlaylistTile(
      onTap: () => openPlaylist(context, playlist),
      title: playlist.name,
      subtitle: '${tracks.length} brani',
      cover: PlaylistCover(tracks),
    );
  }
}

class PlaylistPage extends StatelessWidget {
  const PlaylistPage(this.playlist, {super.key});

  final Playlist playlist;

  @override
  Widget build(BuildContext context) {
    final library = Scoped.of<Library>(context);
    final player = Scoped.of<PlayerController>(context);
    final p = context.palette;
    return ListenableBuilder(
      listenable: library,
      builder: (context, _) {
        // Eliminata da questa stessa pagina: niente da mostrare, si torna indietro.
        if (!library.playlists.contains(playlist)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted && Navigator.canPop(context)) Navigator.pop(context);
          });
          return const Scaffold();
        }
        final tracks = library.tracksOf(playlist);
        final total = tracks.fold(Duration.zero, (sum, t) => sum + t.duration);
        return Scaffold(
          extendBody: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            actions: [
              PopupMenuButton<String>(
                tooltip: 'Altre azioni',
                onSelected: (action) async {
                  if (action == 'rename') {
                    final name = await promptPlaylistName(context,
                        initial: playlist.name, title: 'Rinomina playlist');
                    if (name != null) await library.renamePlaylist(playlist, name);
                  } else {
                    await library.deletePlaylist(playlist);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'rename', child: Text('Rinomina')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Elimina playlist', style: TextStyle(color: p.danger)),
                  ),
                ],
              ),
            ],
          ),
          // Il player compare solo quando c'è un brano: senza, nessuna fascia vuota.
          bottomNavigationBar: ListenableBuilder(
            listenable: player,
            builder: (context, _) => player.current == null
                ? const SizedBox.shrink()
                : const FloatingBars(child: MiniPlayer(gap: 0)),
          ),
          body: CustomScrollView(slivers: [
            SliverToBoxAdapter(
              child: Column(children: [
                Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Radii.card),
                    boxShadow: [BoxShadow(color: p.shadow, blurRadius: 30, offset: const Offset(0, 14))],
                  ),
                  child: PlaylistCover(tracks, radius: Radii.card),
                ),
                const SizedBox(height: Gap.m),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Gap.l),
                  child: Text(playlist.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -.5)),
                ),
                Text('${tracks.length} brani · ${total.inMinutes} min',
                    style: TextStyle(color: p.textMuted)),
                if (tracks.isNotEmpty)
                  PlayButtons(
                    onPlay: () => player.playQueue(tracks),
                    onShuffle: () => player.playQueue(tracks, shuffle: true),
                  ),
              ]),
            ),
            if (tracks.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.queue_music_rounded,
                  title: 'Playlist vuota',
                  message: 'Apri il menu ⋮ di un brano e scegli "Aggiungi a playlist".',
                ),
              )
            else
              SliverList.builder(
                itemCount: tracks.length,
                itemBuilder: (context, i) => TrackTile(
                  track: tracks[i],
                  playlist: playlist,
                  onTap: () => player.playQueue(tracks, index: i),
                ),
              ),
            const SliverToBoxAdapter(child: ScrollEnd()),
          ]),
        );
      },
    );
  }
}
