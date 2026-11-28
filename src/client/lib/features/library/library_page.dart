import 'package:design/design.dart';
import 'package:flutter/material.dart';
import 'package:library_ui/library_ui.dart';
import 'package:music_library/music_library.dart';
import 'package:playback/playback.dart';
import 'package:scoped/scoped.dart';

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key, required this.onAdd});

  /// Dove porta "Aggiungi" a libreria vuota: la tab la possiede la shell.
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final library = Scoped.of<Library>(context);
    final player = Scoped.of<PlayerController>(context);
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: library,
        builder: (context, _) {
          final tracks = [...library.tracks]
            ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
          return CustomScrollView(slivers: [
            SliverToBoxAdapter(child: PageHeader('Libreria', subtitle: '${tracks.length} brani offline')),
            if (tracks.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.library_music_rounded,
                  title: 'Ancora niente qui',
                  message: 'I brani che scarichi compaiono in ordine alfabetico.',
                  actionLabel: 'Scarica un brano',
                  onAction: onAdd,
                ),
              )
            else ...[
              SliverToBoxAdapter(
                child: PlayButtons(
                  onPlay: () => player.playQueue(tracks),
                  onShuffle: () => player.playQueue(tracks, shuffle: true),
                ),
              ),
              SliverList.builder(
                itemCount: tracks.length,
                itemBuilder: (context, i) => TrackTile(
                  track: tracks[i],
                  onTap: () => player.playQueue(tracks, index: i),
                ),
              ),
            ],
            const SliverToBoxAdapter(child: ScrollEnd()),
          ]);
        },
      ),
    );
  }
}
