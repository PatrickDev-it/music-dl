import 'package:design/design.dart';
import 'package:flutter/material.dart';
import 'package:library_ui/library_ui.dart';
import 'package:music_library/music_library.dart';
import 'package:playback/playback.dart';
import 'package:scoped/scoped.dart';

/// Cerca tra i brani già scaricati: tutto locale, funziona senza rete.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final library = Scoped.of<Library>(context);
    final player = Scoped.of<PlayerController>(context);
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: Listenable.merge([library, _controller]),
        builder: (context, _) {
          final query = _controller.text.trim().toLowerCase();
          final List<Track> results = query.isEmpty
              ? const []
              : library.tracks
                  .where((t) =>
                      t.title.toLowerCase().contains(query) || t.artist.toLowerCase().contains(query) ||
                      t.tags.any((tag) => tag.toLowerCase().contains(query)))
                  .toList();
          return CustomScrollView(slivers: [
            const SliverToBoxAdapter(child: PageHeader('Cerca')),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: Gap.s),
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Brani, artisti o tag',
                    prefixIcon: const Padding(padding: EdgeInsets.all(Gap.s), child: SearchGlyph()),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Cancella',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: _controller.clear,
                          ),
                  ),
                ),
              ),
            ),
            if (results.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: query.isEmpty ? Icons.search_rounded : Icons.search_off_rounded,
                  title: query.isEmpty ? 'Cerca nella tua musica' : 'Nessun risultato',
                  message: query.isEmpty
                      ? 'Scrivi un titolo, un artista o un tag.'
                      : 'Niente corrisponde a "${_controller.text.trim()}".',
                ),
              )
            else
              SliverList.builder(
                itemCount: results.length,
                itemBuilder: (context, i) => TrackTile(
                  track: results[i],
                  onTap: () => player.playQueue(results, index: i),
                ),
              ),
            const SliverToBoxAdapter(child: ScrollEnd()),
          ]);
        },
      ),
    );
  }
}
