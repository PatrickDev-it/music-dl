import 'package:flutter/material.dart';

import '../app_scope.dart';
import 'widgets.dart';

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: scope.library,
        builder: (context, _) {
          final tracks = [...scope.library.tracks]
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
                  onAction: () => scope.tab.value = Tabs.add,
                ),
              )
            else ...[
              SliverToBoxAdapter(
                child: PlayButtons(
                  onPlay: () => scope.player.playQueue(tracks),
                  onShuffle: () => scope.player.playQueue(tracks, shuffle: true),
                ),
              ),
              SliverList.builder(
                itemCount: tracks.length,
                itemBuilder: (context, i) => TrackTile(
                  track: tracks[i],
                  onTap: () => scope.player.playQueue(tracks, index: i),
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
