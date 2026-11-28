import 'package:flutter/material.dart';

import 'package:design/design.dart';
import 'package:playback/playback.dart';
import 'package:scoped/scoped.dart';

import 'features/add/add_page.dart';
import 'features/home/home_page.dart';
import 'features/library/library_page.dart';
import 'features/player/mini_player.dart';
import 'features/playlists/playlists_page.dart';
import 'features/search/search_page.dart';

/// Indici delle tab della barra in basso.
abstract final class Tabs {
  static const home = 0;
  static const search = 1;
  static const add = 2;
  static const library = 3;
  static const playlists = 4;
}

/// Scheletro dell'app: le cinque tab e, sopra il contenuto, due pillole
/// galleggianti: il player e la navigazione.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  /// Tab selezionata (vedi [Tabs]).
  final _tab = ValueNotifier(Tabs.home);
  PlayerController? _player;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_player != null) return;
    _player = Scoped.of<PlayerController>(context)..addListener(_showPlayerError);
  }

  @override
  void dispose() {
    _player?.removeListener(_showPlayerError);
    _tab.dispose();
    super.dispose();
  }

  void _open(int tab) => _tab.value = tab;

  void _showPlayerError() {
    final player = _player!;
    final message = player.error;
    if (message == null) return;
    player.error = null;
    toast(context, message);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: _tab,
      builder: (context, index, _) => Scaffold(
        // Il contenuto scorre dietro le pillole; le pagine leggono lo spazio
        // da lasciare in fondo da MediaQuery (vedi ScrollEnd).
        extendBody: true,
        body: IndexedStack(
          index: index,
          children: [
            HomePage(
              onAdd: () => _open(Tabs.add),
              onSearch: () => _open(Tabs.search),
              onLibrary: () => _open(Tabs.library),
            ),
            const SearchPage(),
            const AddPage(),
            LibraryPage(onAdd: () => _open(Tabs.add)),
            const PlaylistsPage(),
          ],
        ),
        bottomNavigationBar: FloatingBars(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const MiniPlayer(),
            _NavBar(index: index, onSelect: _open),
          ]),
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    Widget item(int tab, String label, IconData icon, IconData selectedIcon) => Expanded(
          child: _NavItem(
            label: label,
            icon: index == tab ? selectedIcon : icon,
            selected: index == tab,
            onTap: () => onSelect(tab),
          ),
        );

    return FloatingPill(
      child: SizedBox(
        height: 68,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(children: [
            item(Tabs.home, 'Home', Icons.home_outlined, Icons.home_rounded),
            item(Tabs.search, 'Cerca', Icons.search_rounded, Icons.search_rounded),
            Expanded(
              child: _AddButton(selected: index == Tabs.add, onTap: () => onSelect(Tabs.add)),
            ),
            item(Tabs.library, 'Libreria', Icons.library_music_outlined, Icons.library_music_rounded),
            item(Tabs.playlists, 'Playlist', Icons.queue_music_rounded, Icons.queue_music_rounded),
          ]),
        ),
      ),
    );
  }
}

/// Una voce della barra: la tab attiva sta in una capsula, icona e nome in rosso.
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = selected ? p.chipAccent : p.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: selected ? p.chip : Colors.transparent,
            borderRadius: BorderRadius.circular(Radii.pill),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 24, color: color),
            const SizedBox(height: 2),
            // La barra è alta 68: con testo molto ingrandito le etichette non devono uscire.
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: color,
                  )),
            ),
          ]),
        ),
      ),
    );
  }
}

/// La tab "+": un tondo pieno al centro, perché è l'azione principale dell'app.
/// Rosso solo quando è la tab attiva, come ogni altra voce.
class _AddButton extends StatelessWidget {
  const _AddButton({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Aggiungi musica',
      excludeSemantics: true,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? p.accent : p.ink,
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Icon(Icons.add_rounded, size: 28, color: selected ? p.onAccent : p.onInk),
            ),
          ),
        ),
      ),
    );
  }
}
